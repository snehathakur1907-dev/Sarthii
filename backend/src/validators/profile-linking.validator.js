const AppError = require('../utils/app-error');

function validationError(message = 'Request fields are invalid') {
  return new AppError(422, message, 'VALIDATION_ERROR');
}

function assertBody(body, allowedFields) {
  if (!body || typeof body !== 'object' || Array.isArray(body)) {
    throw validationError('JSON request body is required');
  }
  if (Object.keys(body).some((key) => !allowedFields.includes(key))) {
    throw validationError('Request contains unsupported fields');
  }
}

function normalizeDisplayName(value) {
  if (typeof value !== 'string') throw validationError('Display name is required');
  const displayName = value.trim();
  if (
    Array.from(displayName).length < 1 ||
    Array.from(displayName).length > 100 ||
    /[\u0000-\u001f\u007f]/.test(displayName)
  ) {
    throw validationError('Display name is invalid');
  }
  return displayName;
}

function validateProfileUpdate(body) {
  assertBody(body, ['displayName']);
  if (Object.keys(body).length !== 1) {
    throw validationError('Display name is required');
  }
  return { displayName: normalizeDisplayName(body.displayName) };
}

function validatePreferencesUpdate(body) {
  const fields = [
    'locale',
    'largeTextEnabled',
    'audioGuidanceEnabled',
    'smsUpdatesEnabled',
  ];
  assertBody(body, fields);
  if (Object.keys(body).length === 0) {
    throw validationError('At least one preference is required');
  }
  if (body.locale !== undefined && !['en', 'ne'].includes(body.locale)) {
    throw validationError('Locale must be en or ne');
  }
  for (const field of fields.slice(1)) {
    if (body[field] !== undefined && typeof body[field] !== 'boolean') {
      throw validationError(`${field} must be true or false`);
    }
  }
  return {
    locale: body.locale,
    largeTextEnabled: body.largeTextEnabled,
    audioGuidanceEnabled: body.audioGuidanceEnabled,
    smsUpdatesEnabled: body.smsUpdatesEnabled,
  };
}

function validateLinkRequest(body) {
  assertBody(body, ['code']);
  if (Object.keys(body).length !== 1 || typeof body.code !== 'string') {
    throw validationError('Link code is required');
  }
  return { code: body.code };
}

function validatePositiveId(value, label) {
  if (typeof value !== 'string' || !/^[1-9]\d*$/.test(value)) {
    throw validationError(`${label} is invalid`);
  }
  return value;
}

function validateRequestId(request, _response, next) {
  try {
    request.validatedParams = Object.freeze({
      requestId: validatePositiveId(request.params.requestId, 'Request ID'),
    });
    next();
  } catch (error) {
    next(error);
  }
}

function validateLinkId(request, _response, next) {
  try {
    request.validatedParams = Object.freeze({
      linkId: validatePositiveId(request.params.linkId, 'Link ID'),
    });
    next();
  } catch (error) {
    next(error);
  }
}

function validateOtherId(request, _response, next) {
  try {
    request.validatedParams = Object.freeze({
      otherId: validatePositiveId(request.params.otherId, 'Account ID'),
    });
    next();
  } catch (error) {
    next(error);
  }
}

function validatePagination(request, _response, next) {
  try {
    const allowed = ['limit', 'afterId'];
    if (Object.keys(request.query).some((key) => !allowed.includes(key))) {
      throw validationError('Query contains unsupported fields');
    }
    const rawLimit = request.query.limit ?? '20';
    if (typeof rawLimit !== 'string' || !/^\d+$/.test(rawLimit)) {
      throw validationError('Limit is invalid');
    }
    const limit = Number(rawLimit);
    if (!Number.isInteger(limit) || limit < 1 || limit > 50) {
      throw validationError('Limit must be between 1 and 50');
    }
    const afterId = request.query.afterId === undefined
      ? '0'
      : validatePositiveId(request.query.afterId, 'afterId');
    request.validatedQuery = Object.freeze({ limit, afterId });
    next();
  } catch (error) {
    next(error);
  }
}

function validationMiddleware(validator) {
  return (request, _response, next) => {
    try {
      request.validatedBody = Object.freeze(validator(request.body));
      next();
    } catch (error) {
      next(error);
    }
  };
}

module.exports = {
  validateLinkId,
  validateLinkRequest: validationMiddleware(validateLinkRequest),
  validateOtherId,
  validatePagination,
  validatePreferencesUpdate: validationMiddleware(validatePreferencesUpdate),
  validateProfileUpdate: validationMiddleware(validateProfileUpdate),
  validateRequestId,
};
