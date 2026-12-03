const authRepository = require('../repositories/auth.repository');
const AppError = require('../utils/app-error');
const { verifyAccessToken } = require('../services/token.service');

function authenticationRequired() {
  return new AppError(401, 'Authentication required', 'ACCESS_TOKEN_INVALID');
}

async function authenticate(request, _response, next) {
  try {
    const authorization = request.get('Authorization');
    const match = typeof authorization === 'string'
      ? authorization.match(/^Bearer ([A-Za-z0-9._-]+)$/)
      : null;
    if (!match) throw authenticationRequired();

    const payload = verifyAccessToken(match[1]);
    const session = await authRepository.findActiveSessionUser(
      payload.sid,
      payload.sub,
    );
    if (!session || session.role !== payload.role) {
      throw authenticationRequired();
    }

    request.auth = Object.freeze({
      userId: String(session.user_id),
      role: session.role,
      sessionId: String(session.session_id),
    });
    return next();
  } catch (error) {
    return next(error);
  }
}

function requireRole(...allowedRoles) {
  return (request, _response, next) => {
    if (!request.auth) return next(authenticationRequired());
    if (!allowedRoles.includes(request.auth.role)) {
      return next(new AppError(403, 'Operation is not permitted', 'ROLE_FORBIDDEN'));
    }
    return next();
  };
}

module.exports = { authenticate, requireRole };
