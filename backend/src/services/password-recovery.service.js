const crypto = require('node:crypto');
const { loadEmailConfig } = require('../config/email');
const { loadPasswordRecoveryConfig } = require('../config/password-recovery');
const { withTransaction } = require('../database');
const repository = require('../repositories/password-recovery.repository');
const AppError = require('../utils/app-error');
const { toMysqlDateTime } = require('../utils/date-time');
const { sendPasswordResetOtp } = require('./email.service');
const { hashPassword } = require('./password.service');

function hmac(value, secret) {
  return crypto.createHmac('sha256', secret).update(value).digest();
}

function tokenHash(value) {
  return crypto.createHash('sha256').update(value).digest();
}

function safeEqual(left, right) {
  return Buffer.isBuffer(left) && Buffer.isBuffer(right) &&
    left.length === right.length && crypto.timingSafeEqual(left, right);
}

function resetError(status, message, code, retryAfter) {
  const error = new AppError(status, message, code);
  if (retryAfter) error.retryAfter = retryAfter;
  return error;
}

function requestAccepted(config) {
  return {
    cooldownSeconds: config.resendCooldownSeconds,
    expiresInSeconds: config.otpLifetimeSeconds,
  };
}

async function requestOtp(input) {
  const config = loadPasswordRecoveryConfig();
  // Validate global delivery configuration before looking up the account so a
  // deployment mistake produces the same response for every email address.
  try {
    loadEmailConfig();
  } catch {
    throw resetError(
      503,
      'Password reset is temporarily unavailable',
      'PASSWORD_RESET_UNAVAILABLE',
    );
  }
  const identifierHash = hmac(
    `email:${input.role}:${input.email}`,
    config.hmacSecret,
  );
  const ipHash = hmac(`ip:${input.ipAddress}`, config.hmacSecret);
  const otp = String(crypto.randomInt(0, 1000000)).padStart(6, '0');
  const otpHash = hmac(`otp:${input.role}:${input.email}:${otp}`, config.hmacSecret);
  const now = Date.now();

  const prepared = await withTransaction(async (connection) => {
    const recent = await repository.lockRecentRequests(identifierHash, ipHash, connection);
    const oneHourAgo = now - 60 * 60 * 1000;
    const identifierCount = recent.filter(
      (row) => safeEqual(row.identifier_hash, identifierHash) &&
        new Date(row.created_at).getTime() >= oneHourAgo,
    ).length;
    const ipCount = recent.filter(
      (row) => safeEqual(row.ip_hash, ipHash) &&
        new Date(row.created_at).getTime() >= oneHourAgo,
    ).length;
    const latest = recent
      .filter((row) => safeEqual(row.identifier_hash, identifierHash))
      .at(-1);
    if (latest) {
      const elapsedSeconds = Math.floor(
        (now - new Date(latest.created_at).getTime()) / 1000,
      );
      // A timestamp in the future indicates a legacy row written before DB
      // sessions were forced to UTC. It must not create an hours-long lockout.
      const remaining = elapsedSeconds < 0
        ? 0
        : config.resendCooldownSeconds - elapsedSeconds;
      if (remaining > 0) {
        throw resetError(429, 'Please wait before requesting another code', 'PASSWORD_RESET_COOLDOWN', remaining);
      }
    }
    if (identifierCount >= config.accountHourlyLimit || ipCount >= config.ipHourlyLimit) {
      throw resetError(429, 'Too many password reset requests', 'PASSWORD_RESET_RATE_LIMITED', 3600);
    }
    const user = await repository.findActiveUserByEmail(input.role, input.email, connection);
    if (user) {
      const daily = await repository.lockDailyEmailRequests(connection);
      if (daily.length >= config.dailyEmailLimit) {
        throw resetError(503, 'Password reset is temporarily unavailable', 'PASSWORD_RESET_DAILY_LIMIT');
      }
    }
    await repository.invalidateOpenRequests(identifierHash, connection);
    const id = await repository.createRequest({
      userId: user?.id ?? null,
      role: input.role,
      identifierHash,
      ipHash,
      otpHash: user ? otpHash : null,
      otpExpiresAt: user
        ? toMysqlDateTime(new Date(now + config.otpLifetimeSeconds * 1000))
        : null,
      emailStatus: user ? 'pending' : 'not_applicable',
    }, connection);
    return { id, user };
  });

  if (!prepared.user) return requestAccepted(config);
  try {
    const sent = await sendPasswordResetOtp({
      toEmail: prepared.user.email,
      toName: prepared.user.display_name,
      locale: input.locale,
      otp,
    });
    await repository.markEmailOutcome(prepared.id, 'accepted', sent.providerId);
  } catch {
    await repository.markEmailOutcome(prepared.id, 'failed', null);
    // The public response remains conditional and identical to an unknown
    // account. It does not claim that Brevo accepted or delivered an email.
  }
  return requestAccepted(config);
}

async function verifyOtp(input) {
  const config = loadPasswordRecoveryConfig();
  const identifierHash = hmac(
    `email:${input.role}:${input.email}`,
    config.hmacSecret,
  );
  const suppliedHash = hmac(
    `otp:${input.role}:${input.email}:${input.otp}`,
    config.hmacSecret,
  );
  const outcome = await withTransaction(async (connection) => {
    const request = await repository.findLatestForVerification(
      identifierHash,
      input.role,
      connection,
    );
    if (!request || request.invalidated_at || request.consumed_at ||
        request.email_status !== 'accepted' || !request.otp_hash) {
      throw resetError(422, 'The code is invalid or expired', 'PASSWORD_RESET_CODE_INVALID');
    }
    if (new Date(request.otp_expires_at).getTime() <= Date.now()) {
      await repository.incrementAttempts(request.id, true, connection);
      return { error: resetError(422, 'The code has expired', 'PASSWORD_RESET_CODE_EXPIRED') };
    }
    const nextAttempt = Number(request.verification_attempts) + 1;
    if (!safeEqual(request.otp_hash, suppliedHash)) {
      const exhausted = nextAttempt >= config.maxVerificationAttempts;
      await repository.incrementAttempts(request.id, exhausted, connection);
      return {
        error: resetError(
          exhausted ? 429 : 422,
          exhausted ? 'Too many incorrect code attempts' : 'The code is invalid or expired',
          exhausted ? 'PASSWORD_RESET_ATTEMPTS_EXCEEDED' : 'PASSWORD_RESET_CODE_INVALID',
        ),
      };
    }
    const resetAuthorization = crypto.randomBytes(32).toString('base64url');
    await repository.authorizeReset(
      request.id,
      tokenHash(resetAuthorization),
      toMysqlDateTime(new Date(Date.now() + config.resetAuthorizationLifetimeSeconds * 1000)),
      connection,
    );
    return {
      resetAuthorization,
      expiresInSeconds: config.resetAuthorizationLifetimeSeconds,
    };
  });
  if (outcome.error) throw outcome.error;
  return outcome;
}

async function completeReset(input) {
  loadPasswordRecoveryConfig();
  const passwordHash = await hashPassword(input.newPassword);
  return withTransaction(async (connection) => {
    const request = await repository.findByResetTokenForUpdate(
      tokenHash(input.resetAuthorization),
      connection,
    );
    if (!request || request.invalidated_at || request.consumed_at ||
        request.account_status !== 'active' || !request.verified_at ||
        new Date(request.reset_token_expires_at).getTime() <= Date.now()) {
      throw resetError(401, 'Reset authorization is invalid or expired', 'PASSWORD_RESET_AUTHORIZATION_INVALID');
    }
    await repository.updatePassword(request.user_id, passwordHash, connection);
    await repository.revokeAllUserSessions(request.user_id, connection);
    await repository.consumeRequest(request.id, connection);
    await repository.invalidateUserRequests(request.user_id, request.id, connection);
    return {};
  });
}

module.exports = { completeReset, requestOtp, verifyOtp };
