const service = require('../services/journey.service');
const { notifyJourneyChanged } = require('../realtime/location.gateway');
const { sendSuccess } = require('../utils/api-response');

async function start(request, response) {
  const result = await service.start(request.auth.userId, request.validatedBody);
  await notifyJourneyChanged(result.journey).catch(() => {});
  return sendSuccess(response, result.duplicate ? 200 : 201, 'Journey started', result);
}
async function current(request, response) {
  const journey = await service.current(request.auth, request.validatedQuery);
  return sendSuccess(response, 200, 'Current journey retrieved', { journey });
}
async function event(request, response) {
  const result = await service.event(
    request.auth.userId, request.validatedParams.journeyId, request.validatedBody,
  );
  await notifyJourneyChanged(result.journey).catch(() => {});
  return sendSuccess(response, 200, 'Journey updated', result);
}
async function sharing(request, response) {
  const journey = await service.sharing(
    request.auth.userId, request.validatedParams.journeyId, request.validatedBody.enabled,
  );
  await notifyJourneyChanged(journey).catch(() => {});
  return sendSuccess(response, 200, 'Journey sharing updated', { journey });
}
async function history(request, response) {
  const result = await service.history(request.auth, request.validatedQuery);
  return sendSuccess(response, 200, 'Journey history retrieved', result);
}
module.exports = { current, event, history, sharing, start };
