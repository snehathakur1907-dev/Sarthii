const AppError = require('../utils/app-error');

function invalid(message) {
  return new AppError(422, message, 'VALIDATION_ERROR');
}

function body(value, allowed) {
  if (!value || typeof value !== 'object' || Array.isArray(value)) {
    throw invalid('JSON request body is required');
  }
  if (Object.keys(value).some((key) => !allowed.includes(key))) {
    throw invalid('Request contains unsupported fields');
  }
}

function id(value, label, optional = false) {
  if (optional && value === undefined) return undefined;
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

function middleware(validator, target = 'validatedBody') {
  return (request, _response, next) => {
    try {
      request[target] = Object.freeze(validator(request));
      next();
    } catch (error) {
      next(error);
    }
  };
}

const validateStart = middleware((request) => {
  body(request.body, ['routeId', 'shareProgress', 'idempotencyKey', 'navigationMode']);
  if (typeof request.body.shareProgress !== 'boolean') {
    throw invalid('shareProgress must be true or false');
  }
  return {
    routeId: id(request.body.routeId, 'Route ID'),
    shareProgress: request.body.shareProgress,
    idempotencyKey: uuid(request.body.idempotencyKey),
    navigationMode: request.body.navigationMode === 'simulation' ? 'simulation' : 'real_gps',
  };
});

const validateEvent = middleware((request) => {
  body(request.body, ['eventType', 'stepIndex', 'idempotencyKey']);
  const eventType = request.body.eventType;
  if (!['step_completed', 'paused', 'resumed', 'delay_reported', 'arrived', 'ended'].includes(eventType)) {
    throw invalid('Journey event type is invalid');
  }
  let stepIndex;
  if (eventType === 'step_completed') {
    stepIndex = request.body.stepIndex;
    if (!Number.isInteger(stepIndex) || stepIndex < 0 || stepIndex > 999) {
      throw invalid('Step index is invalid');
    }
  } else if (request.body.stepIndex !== undefined) {
    throw invalid('Step index is only valid for step completion');
  }
  return { eventType, stepIndex, idempotencyKey: uuid(request.body.idempotencyKey) };
});

const validateSharing = middleware((request) => {
  body(request.body, ['enabled']);
  if (typeof request.body.enabled !== 'boolean') {
    throw invalid('enabled must be true or false');
  }
  return { enabled: request.body.enabled };
});

const validateJourneyId = middleware(
  (request) => ({ journeyId: id(request.params.journeyId, 'Journey ID') }),
  'validatedParams',
);

const validateScope = middleware((request) => {
  if (Object.keys(request.query).some((key) => !['travellerId', 'journeyId'].includes(key))) {
    throw invalid('Query contains unsupported fields');
  }
  return {
    travellerId: id(request.query.travellerId, 'Traveller ID', true),
    journeyId: id(request.query.journeyId, 'Journey ID', true),
  };
}, 'validatedQuery');

const validateHistory = middleware((request) => {
  if (Object.keys(request.query).some((key) => !['travellerId', 'afterId', 'limit'].includes(key))) {
    throw invalid('Query contains unsupported fields');
  }
  const rawLimit = request.query.limit ?? '20';
  if (typeof rawLimit !== 'string' || !/^\d+$/.test(rawLimit)) throw invalid('Limit is invalid');
  const limit = Number(rawLimit);
  if (limit < 1 || limit > 50) throw invalid('Limit must be between 1 and 50');
  return {
    travellerId: id(request.query.travellerId, 'Traveller ID', true),
    afterId: request.query.afterId === undefined ? '0' : id(request.query.afterId, 'After ID'),
    limit,
  };
}, 'validatedQuery');

module.exports = {
  validateEvent,
  validateHistory,
  validateJourneyId,
  validateScope,
  validateSharing,
  validateStart,
};
