const crypto = require('node:crypto');
const AppError = require('../utils/app-error');

const GENERATION_WINDOW_MS = 60 * 60 * 1000;
const GENERATION_LIMIT = 5;
const SUBMISSION_WINDOW_MS = 15 * 60 * 1000;
const CARETAKER_FAILURE_LIMIT = 5;
const IP_ATTEMPT_LIMIT = 20;

const generationAttempts = new Map();
const caretakerFailures = new Map();
const ipAttempts = new Map();

function hashKey(value) {
  return crypto.createHash('sha256').update(String(value)).digest('hex');
}

function activeTimestamps(store, key, now, windowMs) {
  const cutoff = now - windowMs;
  const active = (store.get(key) ?? []).filter((value) => value > cutoff);
  if (active.length === 0) store.delete(key);
  else store.set(key, active);
  return active;
}

function retryAfterSeconds(timestamps, now, windowMs) {
  return Math.max(1, Math.ceil((timestamps[0] + windowMs - now) / 1000));
}

function limited(response, retryAfter, code) {
  response.set('Retry-After', String(retryAfter));
  return new AppError(429, 'Too many link-code attempts. Try again later', code);
}

function linkCodeGenerationRateLimit(request, response, next) {
  const now = Date.now();
  const key = hashKey(request.auth?.userId ?? '<missing>');
  const attempts = activeTimestamps(
    generationAttempts,
    key,
    now,
    GENERATION_WINDOW_MS,
  );
  if (attempts.length >= GENERATION_LIMIT) {
    return next(
      limited(
        response,
        retryAfterSeconds(attempts, now, GENERATION_WINDOW_MS),
        'LINK_CODE_GENERATION_RATE_LIMITED',
      ),
    );
  }
  attempts.push(now);
  generationAttempts.set(key, attempts);
  return next();
}

function linkCodeSubmissionRateLimit(request, response, next) {
  const now = Date.now();
  const caretakerKey = hashKey(request.auth?.userId ?? '<missing>');
  const ipKey = hashKey(request.ip || request.socket?.remoteAddress || '<unknown>');
  const failures = activeTimestamps(
    caretakerFailures,
    caretakerKey,
    now,
    SUBMISSION_WINDOW_MS,
  );
  if (failures.length >= CARETAKER_FAILURE_LIMIT) {
    return next(
      limited(
        response,
        retryAfterSeconds(failures, now, SUBMISSION_WINDOW_MS),
        'LINK_CODE_SUBMISSION_RATE_LIMITED',
      ),
    );
  }

  const attempts = activeTimestamps(
    ipAttempts,
    ipKey,
    now,
    SUBMISSION_WINDOW_MS,
  );
  if (attempts.length >= IP_ATTEMPT_LIMIT) {
    return next(
      limited(
        response,
        retryAfterSeconds(attempts, now, SUBMISSION_WINDOW_MS),
        'LINK_CODE_SUBMISSION_RATE_LIMITED',
      ),
    );
  }
  attempts.push(now);
  ipAttempts.set(ipKey, attempts);
  request.linkRateContext = Object.freeze({ caretakerKey });
  return next();
}

function recordInvalidLinkCode(context) {
  if (!context?.caretakerKey) return;
  const now = Date.now();
  const failures = activeTimestamps(
    caretakerFailures,
    context.caretakerKey,
    now,
    SUBMISSION_WINDOW_MS,
  );
  failures.push(now);
  caretakerFailures.set(context.caretakerKey, failures);
}

module.exports = {
  CARETAKER_FAILURE_LIMIT,
  GENERATION_LIMIT,
  GENERATION_WINDOW_MS,
  IP_ATTEMPT_LIMIT,
  SUBMISSION_WINDOW_MS,
  linkCodeGenerationRateLimit,
  linkCodeSubmissionRateLimit,
  recordInvalidLinkCode,
};
