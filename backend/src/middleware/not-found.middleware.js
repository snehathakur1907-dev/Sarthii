const AppError = require('../utils/app-error');

function notFound(_request, _response, next) {
  next(new AppError(404, 'Endpoint not found', 'NOT_FOUND'));
}

module.exports = notFound;
