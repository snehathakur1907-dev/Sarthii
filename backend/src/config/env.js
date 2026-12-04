require('./load-env');

const nodeEnv = process.env.NODE_ENV ?? 'development';
if (!['development', 'test', 'production'].includes(nodeEnv)) {
  throw new Error('Invalid NODE_ENV: use development, test, or production.');
}

if (nodeEnv === 'production' && (!process.env.HOST || !process.env.PORT)) {
  throw new Error('Production requires explicit HOST and PORT.');
}

const host = process.env.HOST ?? '127.0.0.1';
if (!host || /\s|\//.test(host)) {
  throw new Error('Invalid HOST.');
}
if (nodeEnv !== 'production' && !['127.0.0.1', 'localhost', '::1'].includes(host)) {
  throw new Error('Local development HOST must be a loopback address.');
}

const rawPort = process.env.PORT ?? '3000';
const port = Number(rawPort);
if (!/^\d+$/.test(rawPort) || !Number.isInteger(port) || port < 1 || port > 65535) {
  throw new Error('Invalid PORT: use an integer from 1 to 65535.');
}

const rawAllowUnverifiedRegistration = process.env.ALLOW_UNVERIFIED_REGISTRATION ?? 'false';
if (!['true', 'false'].includes(rawAllowUnverifiedRegistration)) {
  throw new Error('Invalid ALLOW_UNVERIFIED_REGISTRATION: use exactly "true" or "false".');
}
const allowUnverifiedRegistration = rawAllowUnverifiedRegistration === 'true';

const rawOrigins = process.env.CORS_ORIGINS ?? '';
const corsOrigins = rawOrigins === '' ? [] : rawOrigins.split(',').map((value) => value.trim());
for (const origin of corsOrigins) {
  let parsed;
  try {
    parsed = new URL(origin);
  } catch {
    throw new Error('Invalid CORS_ORIGINS: use comma-separated browser origins.');
  }
  if (parsed.origin !== origin || !['http:', 'https:'].includes(parsed.protocol) ||
      (nodeEnv === 'production' && parsed.protocol !== 'https:')) {
    throw new Error('Invalid CORS_ORIGINS: use exact HTTPS origins in production.');
  }
}

module.exports = Object.freeze({
  nodeEnv,
  host,
  port,
  corsOrigins: Object.freeze([...new Set(corsOrigins)]),
  allowUnverifiedRegistration,
});
