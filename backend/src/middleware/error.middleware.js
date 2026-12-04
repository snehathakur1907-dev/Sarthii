const AppError = require('../utils/app-error');
const { sendError } = require('../utils/api-response');

function errorHandler(error, _request, response, next) {
  if (response.headersSent) return next(error);

  if (error.type === 'entity.parse.failed') {
    return sendError(response, 400, 'Invalid JSON request body', 'INVALID_JSON');
  }
  if (error.type === 'entity.too.large') {
    return sendError(response, 413, 'Request body is too large', 'PAYLOAD_TOO_LARGE');
  }
  if (error instanceof AppError && error.isOperational) {
    if (Number.isInteger(error.retryAfter) && error.retryAfter > 0) {
      response.set('Retry-After', String(error.retryAfter));
    }
    return sendError(response, error.statusCode, error.message, error.code);
  }

  // Do not log the exception or request: either may contain private input.
  console.error('Unexpected API error (INTERNAL_SERVER_ERROR)');
  return sendError(response, 500, 'Internal server error', 'INTERNAL_SERVER_ERROR');
}

module.exports = errorHandler;
