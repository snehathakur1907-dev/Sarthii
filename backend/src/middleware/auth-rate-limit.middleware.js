const crypto = require('node:crypto');
const AppError = require('../utils/app-error');

const WINDOW_MS = 15 * 60 * 1000;
const IDENTIFIER_FAILURE_LIMIT = 5;
const IDENTIFIER_IP_ATTEMPT_LIMIT = 10;
const IP_ATTEMPT_LIMIT = 50;

const identifierFailures = new Map();
const identifierIpAttempts = new Map();
const ipAttempts = new Map();

function hashKey(value) {
  return crypto.createHash('sha256').update(value).digest('hex');
}

function activeTimestamps(store, key, now) {
  const cutoff = now - WINDOW_MS;
  const active = (store.get(key) ?? []).filter((value) => value > cutoff);
  if (active.length === 0) store.delete(key);
  else store.set(key, active);
  return active;
}

function retryAfterSeconds(timestamps, now) {
  return Math.max(1, Math.ceil((timestamps[0] + WINDOW_MS - now) / 1000));
}

function rateLimitError(response, retryAfter) {
  response.set('Retry-After', String(retryAfter));
  return new AppError(
    429,
    'Too many login attempts. Try again later',
    'LOGIN_RATE_LIMITED',
  );
}

function loginRateLimit(request, response, next) {
  const now = Date.now();
  const rawIdentifier =
    typeof request.body?.identifier === 'string'
      ? request.body.identifier.trim().toLocaleLowerCase('en-US')
      : '<missing>';
  const identifierKey = hashKey(rawIdentifier);
  const ipKey = hashKey(request.ip || request.socket?.remoteAddress || '<unknown>');
  const pairKey = `${identifierKey}:${ipKey}`;

  const failures = activeTimestamps(identifierFailures, identifierKey, now);
  if (failures.length >= IDENTIFIER_FAILURE_LIMIT) {
    return next(rateLimitError(response, retryAfterSeconds(failures, now)));
  }

  const pairAttempts = activeTimestamps(identifierIpAttempts, pairKey, now);
  if (pairAttempts.length >= IDENTIFIER_IP_ATTEMPT_LIMIT) {
    return next(rateLimitError(response, retryAfterSeconds(pairAttempts, now)));
  }

  const allIpAttempts = activeTimestamps(ipAttempts, ipKey, now);
  if (allIpAttempts.length >= IP_ATTEMPT_LIMIT) {
    return next(rateLimitError(response, retryAfterSeconds(allIpAttempts, now)));
  }

  pairAttempts.push(now);
  allIpAttempts.push(now);
  identifierIpAttempts.set(pairKey, pairAttempts);
  ipAttempts.set(ipKey, allIpAttempts);
  request.loginRateContext = Object.freeze({ identifierKey });
  return next();
}

function recordLoginFailure(context) {
  if (!context?.identifierKey) return;
  const now = Date.now();
  const failures = activeTimestamps(
    identifierFailures,
    context.identifierKey,
    now,
  );
  failures.push(now);
  identifierFailures.set(context.identifierKey, failures);
}

module.exports = {
  IDENTIFIER_FAILURE_LIMIT,
  IDENTIFIER_IP_ATTEMPT_LIMIT,
  IP_ATTEMPT_LIMIT,
  WINDOW_MS,
  loginRateLimit,
  recordLoginFailure,
};
