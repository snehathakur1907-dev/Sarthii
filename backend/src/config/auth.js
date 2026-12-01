require('./load-env');

const ACCESS_TOKEN_LIFETIME_SECONDS = 15 * 60;
const REFRESH_SESSION_LIFETIME_DAYS = 30;
const BCRYPT_COST = 12;
const JWT_ALGORITHM = 'HS256';
const JWT_ISSUER = 'sarthi-api';
const JWT_AUDIENCE = 'sarthi-mobile';

function loadAuthConfig(environment = process.env) {
  const secret = environment.JWT_ACCESS_SECRET;
  if (
    typeof secret !== 'string' ||
    secret.startsWith('REPLACE_') ||
    !/^[A-Za-z0-9_-]+$/.test(secret) ||
    Buffer.from(secret, 'base64url').length < 32
  ) {
    throw new Error(
      'JWT_ACCESS_SECRET must be a base64url-encoded secret of at least 32 bytes.',
    );
  }

  return Object.freeze({
    accessTokenSecret: secret,
    accessTokenLifetimeSeconds: ACCESS_TOKEN_LIFETIME_SECONDS,
    refreshSessionLifetimeDays: REFRESH_SESSION_LIFETIME_DAYS,
    bcryptCost: BCRYPT_COST,
    algorithm: JWT_ALGORITHM,
    issuer: JWT_ISSUER,
    audience: JWT_AUDIENCE,
  });
}

module.exports = {
  ACCESS_TOKEN_LIFETIME_SECONDS,
  BCRYPT_COST,
  JWT_ALGORITHM,
  JWT_AUDIENCE,
  JWT_ISSUER,
  REFRESH_SESSION_LIFETIME_DAYS,
  loadAuthConfig,
};
