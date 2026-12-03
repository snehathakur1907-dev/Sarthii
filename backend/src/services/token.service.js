const crypto = require('node:crypto');
const jwt = require('jsonwebtoken');
const { loadAuthConfig } = require('../config/auth');
const AppError = require('../utils/app-error');

function generateRefreshToken() {
  return crypto.randomBytes(32).toString('base64url');
}

function generateTokenFamilyId() {
  return crypto.randomBytes(16);
}

function hashRefreshToken(token) {
  return crypto.createHash('sha256').update(token, 'utf8').digest();
}

function validateRefreshTokenFormat(token) {
  if (typeof token !== 'string' || !/^[A-Za-z0-9_-]{43}$/.test(token)) {
    throw new AppError(401, 'Refresh token is invalid', 'REFRESH_TOKEN_INVALID');
  }
  return token;
}

function signAccessToken({ userId, role, sessionId }) {
  const config = loadAuthConfig();
  return jwt.sign(
    { role, sid: String(sessionId) },
    config.accessTokenSecret,
    {
      algorithm: config.algorithm,
      audience: config.audience,
      expiresIn: config.accessTokenLifetimeSeconds,
      issuer: config.issuer,
      jwtid: crypto.randomUUID(),
      subject: String(userId),
    },
  );
}

function verifyAccessToken(token) {
  const config = loadAuthConfig();
  try {
    const payload = jwt.verify(token, config.accessTokenSecret, {
      algorithms: [config.algorithm],
      audience: config.audience,
      issuer: config.issuer,
    });
    if (
      typeof payload !== 'object' ||
      !/^\d+$/.test(payload.sub ?? '') ||
      !/^\d+$/.test(payload.sid ?? '') ||
      !['traveller', 'caretaker'].includes(payload.role)
    ) {
      throw new Error('Invalid access-token claims.');
    }
    return payload;
  } catch {
    throw new AppError(401, 'Authentication required', 'ACCESS_TOKEN_INVALID');
  }
}

module.exports = {
  generateRefreshToken,
  generateTokenFamilyId,
  hashRefreshToken,
  signAccessToken,
  validateRefreshTokenFormat,
  verifyAccessToken,
};
