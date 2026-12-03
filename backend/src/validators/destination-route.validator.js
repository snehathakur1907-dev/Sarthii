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

function positiveId(value, label, optional = false) {
  if (optional && value === undefined) return undefined;
  if (typeof value !== 'string' || !/^[1-9]\d*$/.test(value)) {
    throw validationError(`${label} is invalid`);
  }
  return value;
}

function text(value, label, maximum, optional = false, nullable = false) {
  if (optional && value === undefined) return undefined;
  if (nullable && value === null) return null;
  if (typeof value !== 'string') throw validationError(`${label} is invalid`);
  const normalized = value.trim();
  if (
    Array.from(normalized).length < 1 ||
    Array.from(normalized).length > maximum ||
    /[\u0000-\u001f\u007f]/.test(normalized)
  ) {
    throw validationError(`${label} is invalid`);
  }
  return normalized;
}

function pagination(query, additionalFields = []) {
  const allowed = ['limit', 'afterId', ...additionalFields];
  if (Object.keys(query).some((key) => !allowed.includes(key))) {
    throw validationError('Query contains unsupported fields');
  }
  const rawLimit = query.limit ?? '20';
  if (typeof rawLimit !== 'string' || !/^\d+$/.test(rawLimit)) {
    throw validationError('Limit is invalid');
  }
  const limit = Number(rawLimit);
  if (!Number.isInteger(limit) || limit < 1 || limit > 50) {
    throw validationError('Limit must be between 1 and 50');
  }
  return {
    limit,
    afterId: query.afterId === undefined
      ? '0'
      : positiveId(query.afterId, 'afterId'),
  };
}

function destinationFields(body, requireName) {
  assertBody(body, ['travellerId', 'name', 'address']);
  const supplied = ['name', 'address'].filter((field) => body[field] !== undefined);
  if ((requireName && body.name === undefined) || (!requireName && supplied.length === 0)) {
    throw validationError(requireName ? 'Destination name is required' : 'No update fields supplied');
  }
  return {
    travellerId: positiveId(body.travellerId, 'Traveller ID', true),
    name: text(body.name, 'Destination name', 100, !requireName),
    address: text(body.address, 'Address', 255, true, true),
  };
}

function validateDestinationCreate(body) {
  return destinationFields(body, true);
}

function validateDestinationUpdate(body) {
  const result = destinationFields(body, false);
  if (result.travellerId !== undefined) {
    throw validationError('Traveller ID cannot be changed');
  }
  return { name: result.name, address: result.address };
}

function validatePlaceRequestCreate(body) {
  assertBody(body, ['travellerCaretakerLinkId', 'requestText']);
  if (Object.keys(body).length !== 2) {
    throw validationError('Target relationship and request text are required');
  }
  return {
    travellerCaretakerLinkId: positiveId(
      body.travellerCaretakerLinkId,
      'Traveller-caretaker link ID',
    ),
    requestText: text(body.requestText, 'Request text', 255),
  };
}

function validateFulfilment(body) {
  const result = destinationFields(body, true);
  if (result.travellerId !== undefined) {
    throw validationError('Traveller ID is determined by the request');
  }
  return { name: result.name, address: result.address };
}

function bodyMiddleware(validator) {
  return (request, _response, next) => {
    try {
      request.validatedBody = Object.freeze(validator(request.body));
      next();
    } catch (error) {
      next(error);
    }
  };
}

function idParam(name, label) {
  return (request, _response, next) => {
    try {
      request.validatedParams = Object.freeze({
        [name]: positiveId(request.params[name], label),
      });
      next();
    } catch (error) {
      next(error);
    }
  };
}

function validateDestinationList(request, _response, next) {
  try {
    request.validatedQuery = Object.freeze({
      ...pagination(request.query, ['travellerId']),
      travellerId: positiveId(request.query.travellerId, 'Traveller ID', true),
    });
    next();
  } catch (error) {
    next(error);
  }
}

function validateDestinationSearch(request, _response, next) {
  try {
    request.validatedQuery = Object.freeze({
      ...pagination(request.query, ['travellerId', 'q']),
      travellerId: positiveId(request.query.travellerId, 'Traveller ID', true),
      query: text(request.query.q, 'Search text', 100),
    });
    next();
  } catch (error) {
    next(error);
  }
}

function validatePlaceRequestList(request, _response, next) {
  try {
    const result = pagination(request.query, ['status']);
    const status = request.query.status ?? 'pending';
    if (typeof status !== 'string' || !['pending', 'fulfilled', 'cancelled'].includes(status)) {
      throw validationError('Status is invalid');
    }
    request.validatedQuery = Object.freeze({ ...result, status });
    next();
  } catch (error) {
    next(error);
  }
}

function validateRouteList(request, _response, next) {
  try {
    request.validatedQuery = Object.freeze({
      ...pagination(request.query, [
        'travellerId',
        'originPlaceId',
        'destinationPlaceId',
      ]),
      travellerId: positiveId(request.query.travellerId, 'Traveller ID', true),
      originPlaceId: positiveId(request.query.originPlaceId, 'Origin place ID'),
      destinationPlaceId: positiveId(
        request.query.destinationPlaceId,
        'Destination place ID',
      ),
    });
    next();
  } catch (error) {
    next(error);
  }
}

module.exports = {
  validateDestinationCreate: bodyMiddleware(validateDestinationCreate),
  validateDestinationId: idParam('destinationId', 'Destination ID'),
  validateDestinationList,
  validateDestinationSearch,
  validateDestinationUpdate: bodyMiddleware(validateDestinationUpdate),
  validateFulfilment: bodyMiddleware(validateFulfilment),
  validatePlaceRequestCreate: bodyMiddleware(validatePlaceRequestCreate),
  validatePlaceRequestId: idParam('placeRequestId', 'Place request ID'),
  validatePlaceRequestList,
  validateRouteId: idParam('routeId', 'Route ID'),
  validateRouteList,
};
