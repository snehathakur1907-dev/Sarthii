const AppError = require('../utils/app-error');

function invalid(message) {
  return new AppError(422, message, 'VALIDATION_ERROR');
}

function id(value, label) {
  if (typeof value !== 'string' || !/^[1-9]\d*$/.test(value)) {
    throw invalid(`${label} is invalid`);
  }
  return value;
}

function uuid(value) {
  if (typeof value !== 'string' ||
      !/^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(value)) {
    throw invalid('Idempotency key must be a version 4 UUID');
  }
  return value.toLowerCase();
}

function validateCreate(request, _response, next) {
  try {
    const value = request.body;
    if (!value || typeof value !== 'object' || Array.isArray(value) ||
        Object.keys(value).some(
          (key) => ![
            'alertType',
            'includeCurrentStep',
            'shareContact',
            'idempotencyKey',
          ].includes(key),
        )) {
      throw invalid('Request contains unsupported fields');
    }
    if (![
      'help_request',
      'lost',
      'missed_stop',
      'delay',
      'cannot_find_destination',
    ].includes(value.alertType)) {
      throw invalid('Alert type is invalid');
    }
    if (typeof value.includeCurrentStep !== 'boolean') {
      throw invalid('includeCurrentStep must be true or false');
    }
    if (typeof value.shareContact !== 'boolean') {
      throw invalid('shareContact must be true or false');
    }
    request.validatedBody = Object.freeze({
      alertType: value.alertType,
      includeCurrentStep: value.includeCurrentStep,
      shareContact: value.shareContact,
      idempotencyKey: uuid(value.idempotencyKey),
    });
    next();
  } catch (error) {
    next(error);
  }
}

function validateList(request, _response, next) {
  try {
    if (Object.keys(request.query).some(
      (key) => !['travellerId', 'beforeId', 'limit'].includes(key),
    )) {
      throw invalid('Query contains unsupported fields');
    }
    const rawLimit = request.query.limit ?? '50';
    if (typeof rawLimit !== 'string' || !/^\d+$/.test(rawLimit)) {
      throw invalid('Limit is invalid');
    }
    const limit = Number(rawLimit);
    if (limit < 1 || limit > 50) throw invalid('Limit must be between 1 and 50');
    request.validatedQuery = Object.freeze({
      travellerId: id(request.query.travellerId, 'Traveller ID'),
      beforeId: request.query.beforeId === undefined
        ? null
        : id(request.query.beforeId, 'Before ID'),
      limit,
    });
    next();
  } catch (error) {
    next(error);
  }
}

function validateAlertId(request, _response, next) {
  try {
    request.validatedParams = Object.freeze({
      alertId: id(request.params.alertId, 'Alert ID'),
    });
    next();
  } catch (error) {
    next(error);
  }
}

module.exports = { validateAlertId, validateCreate, validateList };
