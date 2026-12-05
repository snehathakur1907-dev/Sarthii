const AppError = require('../utils/app-error');
function fail(message) { throw new AppError(422, message, 'VALIDATION_ERROR'); }
function validateLocation(request, _response, next) {
  try {
    const body = request.body;
    if (!body || typeof body !== 'object' || Array.isArray(body) ||
        Object.keys(body).some((key) => !['latitude', 'longitude', 'accuracyMetres', 'observedAt'].includes(key))) fail('Location fields are invalid');
    const { latitude, longitude, accuracyMetres, observedAt } = body;
    if (typeof latitude !== 'number' || !Number.isFinite(latitude) || latitude < -90 || latitude > 90 ||
        typeof longitude !== 'number' || !Number.isFinite(longitude) || longitude < -180 || longitude > 180 ||
        typeof accuracyMetres !== 'number' || !Number.isFinite(accuracyMetres) || accuracyMetres < 0 || accuracyMetres > 99999.99 ||
        typeof observedAt !== 'string' || !Number.isFinite(Date.parse(observedAt))) fail('Location fields are invalid');
    request.validatedBody = Object.freeze({ latitude, longitude, accuracyMetres, observedAt });
    next();
  } catch (error) { next(error); }
}
module.exports = { validateLocation };
