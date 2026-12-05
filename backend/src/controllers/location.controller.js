const service = require('../services/location.service');
const { sendSuccess } = require('../utils/api-response');
async function submit(request, response) {
  const location = await service.submit(request.auth, request.validatedParams.journeyId, request.validatedBody);
  return sendSuccess(response, 200, 'Location updated', { location });
}
async function current(request, response) {
  const result = await service.current(request.auth, request.validatedQuery.travellerId);
  return sendSuccess(response, 200, 'Live location retrieved', result);
}
module.exports = { current, submit };
