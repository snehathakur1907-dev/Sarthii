require('./load-env');

function positiveInteger(environment, name, fallback, minimum, maximum) {
  const raw = environment[name];
  if (raw === undefined || raw === '') return fallback;
  if (!/^\d+$/.test(raw)) throw new Error(`${name} must be an integer.`);
  const value = Number(raw);
  if (!Number.isSafeInteger(value) || value < minimum || value > maximum) {
    throw new Error(`${name} is outside the allowed range.`);
  }
  return value;
}

function secretBytes(value) {
  if (typeof value !== 'string' || value.startsWith('REPLACE_')) return 0;
  if (!/^[A-Za-z0-9_-]+$/.test(value)) return 0;
  return Buffer.from(value, 'base64url').length;
}

function loadPasswordRecoveryConfig(environment = process.env) {
  const hmacSecret = environment.PASSWORD_RESET_HMAC_SECRET;
  if (secretBytes(hmacSecret) < 32) {
    throw new Error(
      'PASSWORD_RESET_HMAC_SECRET must be a dedicated base64url secret of at least 32 bytes.',
    );
  }
  return Object.freeze({
    hmacSecret,
    otpLifetimeSeconds: 5 * 60,
    resendCooldownSeconds: 60,
    maxVerificationAttempts: 5,
    resetAuthorizationLifetimeSeconds: 10 * 60,
    accountHourlyLimit: positiveInteger(
      environment,
      'PASSWORD_RESET_ACCOUNT_HOURLY_LIMIT',
      5,
      1,
      100,
    ),
    ipHourlyLimit: positiveInteger(
      environment,
      'PASSWORD_RESET_IP_HOURLY_LIMIT',
      20,
      1,
      1000,
    ),
    dailyEmailLimit: positiveInteger(
      environment,
      'PASSWORD_RESET_DAILY_EMAIL_LIMIT',
      100,
      1,
      100000,
    ),
  });
}

module.exports = { loadPasswordRecoveryConfig };
