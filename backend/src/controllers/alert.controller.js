const service = require('../services/alert.service');
const { deliverAlert } = require('../realtime/location.gateway');
const { sendSuccess } = require('../utils/api-response');

async function create(request, response) {
  const result = await service.create(request.auth.userId, request.validatedBody);
  if (!result.duplicate) deliverAlert(result.alert).catch(() => {});
  return sendSuccess(
    response,
    result.duplicate ? 200 : 201,
    result.duplicate ? 'Existing assistance alert returned' : 'Assistance alert created',
    result,
  );
}

async function list(request, response) {
  const result = await service.list(request.auth, request.validatedQuery);
  return sendSuccess(response, 200, 'Alerts retrieved', result);
}

async function acknowledge(request, response) {
  const result = await service.acknowledge(
    request.auth,
    request.validatedParams.alertId,
  );
  return sendSuccess(response, 200, 'Alert acknowledgement recorded', result);
}

async function contact(request, response) {
  const result = await service.contact(
    request.auth,
    request.validatedParams.alertId,
  );
  return sendSuccess(response, 200, 'Alert contact retrieved', { contact: result });
}

module.exports = { acknowledge, contact, create, list };
