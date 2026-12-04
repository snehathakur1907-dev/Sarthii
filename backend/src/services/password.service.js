const crypto = require('node:crypto');
const fs = require('node:fs');
const path = require('node:path');
const bcrypt = require('bcrypt');
const { BCRYPT_COST } = require('../config/auth');
const AppError = require('../utils/app-error');

const BLOCKLIST_PATH = path.resolve(
  __dirname,
  '../../resources/compromised-password-sha256.txt',
);
const compromisedHashes = new Set(
  fs
    .readFileSync(BLOCKLIST_PATH, 'utf8')
    .split(/\r?\n/)
    .map((value) => value.trim())
    .filter(Boolean),
);

// Kept simple for the app's users (DECISIONS.md); the common-password
// block-list and the bcrypt byte limit still apply.
const MINIMUM_PASSWORD_LENGTH = 8;

function passwordFingerprint(password) {
  return crypto
    .createHash('sha256')
    .update(password.normalize('NFKC').toLocaleLowerCase('en-US'), 'utf8')
    .digest('hex');
}

function validateNewPassword(password) {
  if (typeof password !== 'string') {
    throw new AppError(422, 'Password is required', 'VALIDATION_ERROR');
  }
  if (Array.from(password).length < MINIMUM_PASSWORD_LENGTH) {
    throw new AppError(
      422,
      `Password must contain at least ${MINIMUM_PASSWORD_LENGTH} characters`,
      'PASSWORD_TOO_SHORT',
    );
  }
  if (Buffer.byteLength(password, 'utf8') > 72) {
    throw new AppError(
      422,
      'Password must not exceed 72 UTF-8 bytes',
      'PASSWORD_TOO_LONG',
    );
  }
  if (compromisedHashes.has(passwordFingerprint(password))) {
    throw new AppError(
      422,
      'Choose a password that is not commonly compromised',
      'PASSWORD_COMPROMISED',
    );
  }
  return password;
}

async function hashPassword(password) {
  return bcrypt.hash(validateNewPassword(password), BCRYPT_COST);
}

async function comparePassword(password, passwordHash) {
  const compatibleHash = passwordHash.startsWith('$2y$')
    ? `$2b$${passwordHash.slice(4)}`
    : passwordHash;
  return bcrypt.compare(password, compatibleHash);
}

module.exports = { comparePassword, hashPassword, validateNewPassword };
