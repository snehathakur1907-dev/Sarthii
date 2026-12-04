const { loadAuthConfig } = require('../config/auth');
const { nodeEnv, allowUnverifiedRegistration } = require('../config/env');
const { DatabaseAccessError, withTransaction } = require('../database');
const authRepository = require('../repositories/auth.repository');
const AppError = require('../utils/app-error');
const { toMysqlDateTime } = require('../utils/date-time');
const { comparePassword, hashPassword } = require('./password.service');
const {
  generateRefreshToken,
  generateTokenFamilyId,
  hashRefreshToken,
  signAccessToken,
  validateRefreshTokenFormat,
} = require('./token.service');

const DUMMY_PASSWORD_HASH =
  '$2b$12$jNqMj89j5NALhzIwrtSGNewOwy7I7iEHr29E3nsUfA7DicqIRD9sy';
const MAX_ACTIVE_SESSIONS = 5;

function authenticationFailed() {
  return new AppError(
    401,
    'Email/mobile number or password is incorrect',
    'AUTHENTICATION_FAILED',
  );
}

function refreshTokenInvalid() {
  return new AppError(401, 'Refresh token is invalid', 'REFRESH_TOKEN_INVALID');
}

function dateToIso(value) {
  if (!value) return null;
  if (value instanceof Date) return value.toISOString();
  return `${String(value).replace(' ', 'T').slice(0, 23)}Z`;
}

function publicUser(row) {
  return {
    // Refresh joins expose both the session row id and the owning user id.
    // Other auth queries expose the user id directly as `id`.
    id: String(row.user_id ?? row.id),
    role: row.role,
    displayName: row.display_name,
    email: row.email,
    mobile: row.phone_e164,
    accountStatus: row.account_status,
    activatedAt: dateToIso(row.activated_at),
    contactVerified: row.verified_at !== null,
    verifiedAt: dateToIso(row.verified_at),
  };
}

async function revokeOverflowSessions(userId, connection) {
  const activeSessions = await authRepository.listActiveSessionsForUpdate(
    userId,
    connection,
  );
  const revokeCount = Math.max(0, activeSessions.length - MAX_ACTIVE_SESSIONS + 1);
  for (const session of activeSessions.slice(0, revokeCount)) {
    await authRepository.revokeTokenFamily(session.token_family_id, connection);
  }
}

async function createSession(userId, deviceLabel, connection) {
  const config = loadAuthConfig();
  await revokeOverflowSessions(userId, connection);

  const refreshToken = generateRefreshToken();
  const tokenFamilyId = generateTokenFamilyId();
  const expiresAtDate = new Date(
    Date.now() + config.refreshSessionLifetimeDays * 24 * 60 * 60 * 1000,
  );
  const sessionId = await authRepository.createRefreshSession(
    {
      userId,
      tokenFamilyId,
      tokenHash: hashRefreshToken(refreshToken),
      deviceLabel,
      expiresAt: toMysqlDateTime(expiresAtDate),
    },
    connection,
  );
  return { sessionId, refreshToken, expiresAt: expiresAtDate.toISOString() };
}

function tokenResponse(user, session) {
  const config = loadAuthConfig();
  return {
    tokenType: 'Bearer',
    accessToken: signAccessToken({
      userId: user.id,
      role: user.role,
      sessionId: session.sessionId,
    }),
    accessTokenExpiresIn: config.accessTokenLifetimeSeconds,
    refreshToken: session.refreshToken,
    refreshTokenExpiresAt: session.expiresAt,
    user: publicUser(user),
  };
}

async function register(input) {
  loadAuthConfig();
  if (nodeEnv === 'production' && !allowUnverifiedRegistration) {
    throw new AppError(
      503,
      'Registration is unavailable until contact verification is configured',
      'REGISTRATION_VERIFICATION_REQUIRED',
    );
  }

  const passwordHash = await hashPassword(input.password);
  try {
    const result = await withTransaction(async (connection) => {
      const conflicts = await authRepository.findIdentifierConflicts(
        input.email,
        input.mobile,
        connection,
      );
      if (conflicts.length > 0) {
        throw new AppError(
          409,
          'An account already uses the supplied email or mobile number',
          'ACCOUNT_IDENTIFIER_EXISTS',
        );
      }

      const userId = await authRepository.createUser(input, passwordHash, connection);
      await authRepository.createDefaultPreferences(userId, connection);
      const user = await authRepository.lockActiveUser(userId, connection);
      const session = await createSession(userId, input.deviceLabel, connection);
      return { user, session };
    });
    return tokenResponse(result.user, result.session);
  } catch (error) {
    if (error instanceof DatabaseAccessError && error.code === 'DATABASE_CONFLICT') {
      throw new AppError(
        409,
        'An account already uses the supplied email or mobile number',
        'ACCOUNT_IDENTIFIER_EXISTS',
      );
    }
    throw error;
  }
}

async function login(input) {
  loadAuthConfig();
  const user = await authRepository.findUserByLogin(
    input.identifierType,
    input.identifier,
  );
  const passwordMatches = await comparePassword(
    input.password,
    user?.password_hash ?? DUMMY_PASSWORD_HASH,
  );
  if (!user || !passwordMatches || user.account_status !== 'active') {
    throw authenticationFailed();
  }

  const result = await withTransaction(async (connection) => {
    const lockedUser = await authRepository.lockActiveUser(user.id, connection);
    if (!lockedUser || lockedUser.account_status !== 'active') {
      throw authenticationFailed();
    }
    const session = await createSession(user.id, input.deviceLabel, connection);
    return { user: lockedUser, session };
  });
  return tokenResponse(result.user, result.session);
}

async function refresh(rawRefreshToken) {
  loadAuthConfig();
  const refreshToken = validateRefreshTokenFormat(rawRefreshToken);
  const nextToken = generateRefreshToken();

  const outcome = await withTransaction(async (connection) => {
    const session = await authRepository.findRefreshSessionForUpdate(
      hashRefreshToken(refreshToken),
      connection,
    );
    if (!session) return { invalid: true };

    if (
      session.revoked_at !== null ||
      Number(session.expired) === 1 ||
      session.account_status !== 'active'
    ) {
      await authRepository.revokeTokenFamily(
        session.token_family_id,
        connection,
      );
      return { invalid: true };
    }

    await authRepository.markSessionRotated(session.id, connection);
    const sessionId = await authRepository.createRefreshSession(
      {
        userId: session.user_id,
        tokenFamilyId: session.token_family_id,
        tokenHash: hashRefreshToken(nextToken),
        deviceLabel: session.device_label,
        expiresAt: session.expires_at,
      },
      connection,
    );
    return {
      user: session,
      session: {
        sessionId,
        refreshToken: nextToken,
        expiresAt: dateToIso(session.expires_at),
      },
    };
  });

  if (outcome.invalid) throw refreshTokenInvalid();
  return tokenResponse(outcome.user, outcome.session);
}

async function logoutCurrent(auth) {
  await withTransaction(async (connection) => {
    const session = await authRepository.findSessionFamilyForUpdate(
      auth.sessionId,
      auth.userId,
      connection,
    );
    if (session) {
      await authRepository.revokeTokenFamily(session.token_family_id, connection);
    }
  });
}

async function logoutAll(auth) {
  await withTransaction((connection) =>
    authRepository.revokeAllUserSessions(auth.userId, connection),
  );
}

async function getAuthenticatedUser(auth) {
  const user = await authRepository.findPublicUser(auth.userId);
  if (!user || user.account_status !== 'active') {
    throw new AppError(401, 'Authentication required', 'ACCESS_TOKEN_INVALID');
  }
  return publicUser(user);
}

module.exports = {
  getAuthenticatedUser,
  login,
  logoutAll,
  logoutCurrent,
  refresh,
  register,
};
