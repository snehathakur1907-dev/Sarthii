const service = require('../services/destination-route.service');
const { notifyDestinationsChanged } = require('../realtime/location.gateway');
const { sendSuccess } = require('../utils/api-response');

async function createDestination(request, response) {
  const destination = await service.createDestination(
    request.auth,
    request.validatedBody,
  );
  await notifyDestinationsChanged(destination.travellerId).catch(() => {});
  return sendSuccess(response, 201, 'Destination created', { destination });
}

async function listDestinations(request, response) {
  const result = await service.listDestinations(request.auth, request.validatedQuery);
  return sendSuccess(response, 200, 'Destinations retrieved', result);
}

async function searchDestinations(request, response) {
  const result = await service.searchDestinations(
    request.auth,
    request.validatedQuery,
  );
  return sendSuccess(response, 200, 'Destination search completed', result);
}

async function updateDestination(request, response) {
  const destination = await service.updateDestination(
    request.auth,
    request.validatedParams.destinationId,
    request.validatedBody,
  );
  await notifyDestinationsChanged(destination.travellerId).catch(() => {});
  return sendSuccess(response, 200, 'Destination updated', { destination });
}

async function removeDestination(request, response) {
  const destination = await service.removeDestination(
    request.auth,
    request.validatedParams.destinationId,
  );
  await notifyDestinationsChanged(destination.travellerId).catch(() => {});
  return sendSuccess(response, 200, 'Destination removed', { destination });
}

async function createPlaceRequest(request, response) {
  const placeRequest = await service.createPlaceRequest(
    request.auth.userId,
    request.validatedBody,
  );
  return sendSuccess(response, 201, 'Place request created', { placeRequest });
}

async function listPlaceRequests(request, response) {
  const result = await service.listPlaceRequests(
    request.auth,
    request.validatedQuery,
  );
  return sendSuccess(response, 200, 'Place requests retrieved', result);
}

async function cancelPlaceRequest(request, response) {
  const placeRequest = await service.cancelPlaceRequest(
    request.validatedParams.placeRequestId,
    request.auth.userId,
  );
  return sendSuccess(response, 200, 'Place request cancelled', { placeRequest });
}

async function fulfilPlaceRequest(request, response) {
  const result = await service.fulfilPlaceRequest(
    request.validatedParams.placeRequestId,
    request.auth.userId,
    request.validatedBody,
  );
  await notifyDestinationsChanged(result.destination.travellerId).catch(() => {});
  return sendSuccess(response, 200, 'Place request fulfilled', result);
}

async function listRouteOptions(request, response) {
  const result = await service.listRouteOptions(request.auth, request.validatedQuery);
  return sendSuccess(response, 200, 'Route options retrieved', result);
}

async function getRouteDetails(request, response) {
  const route = await service.getRouteDetails(
    request.auth,
    request.validatedParams.routeId,
  );
  return sendSuccess(response, 200, 'Route details retrieved', { route });
}

async function previewRoute(request, response) {
  const preview = await service.previewRoute(request.auth, request.validatedBody);
  return sendSuccess(response, 200, 'Route preview generated', { preview });
}

async function resolveCurrentOrigin(request, response) {
  const route = await service.resolveCurrentOrigin(
    request.auth,
    request.validatedParams.routeId,
    request.validatedBody,
  );
  return sendSuccess(response, 201, 'Current-location route generated', { route });
}

module.exports = {
  cancelPlaceRequest,
  createDestination,
  createPlaceRequest,
  fulfilPlaceRequest,
  getRouteDetails,
  listDestinations,
  listPlaceRequests,
  listRouteOptions,
  previewRoute,
  resolveCurrentOrigin,
  removeDestination,
  searchDestinations,
  updateDestination,
};
