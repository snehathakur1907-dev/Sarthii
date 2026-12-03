const { sendSuccess } = require('../utils/api-response');
const authService = require('../services/auth.service');
const { recordLoginFailure } = require('../middleware/auth-rate-limit.middleware');

async function register(request, response) {
  const result = await authService.register(request.validatedBody);
  return sendSuccess(response, 201, 'Account created', result);
}

async function login(request, response) {
  try {
    const result = await authService.login(request.validatedBody);
    return sendSuccess(response, 200, 'Login successful', result);
  } catch (error) {
    if (error?.code === 'AUTHENTICATION_FAILED') {
      recordLoginFailure(request.loginRateContext);
    }
    throw error;
  }
}

async function refresh(request, response) {
  const result = await authService.refresh(request.validatedBody.refreshToken);
  return sendSuccess(response, 200, 'Session refreshed', result);
}

async function logoutCurrent(request, response) {
  await authService.logoutCurrent(request.auth);
  return sendSuccess(response, 200, 'Current session logged out');
}

async function logoutAll(request, response) {
  await authService.logoutAll(request.auth);
  return sendSuccess(response, 200, 'All sessions logged out');
}

async function getMe(request, response) {
  const user = await authService.getAuthenticatedUser(request.auth);
  return sendSuccess(response, 200, 'Authenticated user', { user });
}

module.exports = {
  getMe,
  login,
  logoutAll,
  logoutCurrent,
  refresh,
  register,
};
