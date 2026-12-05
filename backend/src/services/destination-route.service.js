const { withTransaction } = require('../database');
const repository = require('../repositories/destination-route.repository');
const AppError = require('../utils/app-error');
const pedestrianRouting = require('./pedestrian-routing.service');

function dateToIso(value) {
  if (!value) return null;
  if (value instanceof Date) return value.toISOString();
  return `${String(value).replace(' ', 'T').slice(0, 23)}Z`;
}

function destinationResponse(row) {
  return {
    id: String(row.id),
    travellerId: String(row.traveller_id),
    name: row.name,
    placeKind: row.place_kind ?? 'custom',
    address: row.address,
    latitude: row.latitude == null ? null : Number(row.latitude),
    longitude: row.longitude == null ? null : Number(row.longitude),
    originMode: row.origin_mode ?? 'saved_place',
    originPlaceId: row.origin_place_id == null ? null : String(row.origin_place_id),
    originLatitude: row.origin_latitude == null ? null : Number(row.origin_latitude),
    originLongitude: row.origin_longitude == null ? null : Number(row.origin_longitude),
    routeType: row.configured_route_type,
    boardingLatitude: row.boarding_latitude == null ? null : Number(row.boarding_latitude),
    boardingLongitude: row.boarding_longitude == null ? null : Number(row.boarding_longitude),
    exitLatitude: row.exit_latitude == null ? null : Number(row.exit_latitude),
    exitLongitude: row.exit_longitude == null ? null : Number(row.exit_longitude),
    developmentDemo: Boolean(row.development_demo),
    createdAt: dateToIso(row.created_at),
    updatedAt: dateToIso(row.updated_at),
  };
}

async function routingInput(auth, input) {
  const travellerId = requestedTravellerId(auth, input.travellerId);
  if (input.originMode === 'map_point') {
    await withReadAccess(auth, travellerId, async () => undefined);
    return {
      routeType: input.routeType,
      destinationName: input.name,
      origin: input.originPoint,
      destination: { latitude: input.latitude, longitude: input.longitude },
      boarding: input.boardingPoint,
      exit: input.exitPoint,
    };
  }
  if (!input.originPlaceId) {
    throw new AppError(422, 'A saved preview origin is required', 'VALIDATION_ERROR');
  }
  const origin = await withReadAccess(auth, travellerId, (connection) =>
    repository.findOwnedActivePlace(input.originPlaceId, travellerId, connection));
  if (!origin || origin.latitude == null || origin.longitude == null) {
    throw new AppError(422, 'The starting place needs map coordinates', 'ORIGIN_COORDINATES_REQUIRED');
  }
  return {
    routeType: input.routeType,
    destinationName: input.name,
    origin: { latitude: Number(origin.latitude), longitude: Number(origin.longitude) },
    destination: { latitude: input.latitude, longitude: input.longitude },
    boarding: input.boardingPoint,
    exit: input.exitPoint,
  };
}

async function previewRoute(auth, input) {
  if (input.originMode === 'traveller_current') {
    const travellerId = requestedTravellerId(auth, input.travellerId);
    await withReadAccess(auth, travellerId, async () => undefined);
    return {
      routeType: input.routeType,
      originMode: input.originMode,
      geometry: [{ latitude: input.latitude, longitude: input.longitude }],
      distanceMetres: 0,
      estimatedMinutes: 1,
      steps: [{
        sequence: 1,
        stepType: 'arrive',
        instructionEn: 'Walking directions will be prepared from the Traveller’s GPS when navigation starts.',
        instructionNe: 'यात्रा सुरु हुँदा यात्रुको GPS स्थानबाट हिँड्ने निर्देशन तयार हुनेछ।',
        latitude: input.latitude,
        longitude: input.longitude,
      }],
    };
  }
  const generated = await pedestrianRouting.generate(await routingInput(auth, input));
  return { ...generated, routeType: input.routeType, originMode: input.originMode };
}

async function prepareStoredOrigin(travellerId, actorId, input, connection) {
  if (!input.routeType || input.originMode === 'saved_place') return input;
  const point = input.originMode === 'map_point'
    ? input.originPoint
    : { latitude: input.latitude, longitude: input.longitude };
  const originPlaceId = await repository.createNavigationOrigin(
    travellerId, actorId, point, connection,
  );
  return { ...input, originPlaceId: String(originPlaceId) };
}

function routeResponse(row) {
  return {
    id: String(row.id),
    travellerId: String(row.traveller_id),
    origin: {
      id: String(row.origin_place_id),
      name: row.origin_name,
      currentLocation: Boolean(row.current_location_origin),
      ...(row.origin_address !== undefined ? { address: row.origin_address } : {}),
    },
    destination: {
      id: String(row.destination_place_id),
      name: row.destination_name,
      ...(row.destination_address !== undefined
        ? { address: row.destination_address }
        : {}),
    },
    routeType: row.route_type,
    displayName: row.display_name,
    estimatedMinutes: row.estimated_minutes,
    transportSummary: row.transport_summary,
    geometry: row.geometry_json == null
      ? []
      : (typeof row.geometry_json === 'string' ? JSON.parse(row.geometry_json) : row.geometry_json),
    distanceMetres: row.distance_metres == null ? null : Number(row.distance_metres),
    version: Number(row.version),
    verificationStatus: 'verified',
    verificationSource: row.verification_source,
    verifiedAt: dateToIso(row.verified_at),
  };
}

function placeRequestResponse(row) {
  return {
    id: String(row.id),
    travellerId: String(row.traveller_id),
    travellerCaretakerLinkId: String(row.traveller_caretaker_link_id),
    requestText: row.request_text,
    status: row.status,
    fulfilledDestinationId: row.fulfilled_place_id === null
      ? null
      : String(row.fulfilled_place_id),
    cancellationReason: row.cancellation_reason,
    createdAt: dateToIso(row.created_at),
    fulfilledAt: dateToIso(row.fulfilled_at),
    cancelledAt: dateToIso(row.cancelled_at),
    traveller: {
      id: String(row.traveller_id),
      displayName: row.traveller_name,
      role: 'traveller',
    },
    targetedCaretaker: {
      id: String(row.caretaker_id),
      displayName: row.caretaker_name,
      role: 'caretaker',
    },
  };
}

function paginated(rows, limit, mapper) {
  const hasMore = rows.length > limit;
  const visibleRows = hasMore ? rows.slice(0, limit) : rows;
  return {
    items: visibleRows.map(mapper),
    nextAfterId: hasMore ? String(visibleRows.at(-1).id) : null,
  };
}

function requestedTravellerId(auth, suppliedTravellerId) {
  if (auth.role === 'traveller') {
    if (
      suppliedTravellerId !== undefined &&
      String(suppliedTravellerId) !== String(auth.userId)
    ) {
      throw new AppError(403, 'Operation is not permitted', 'OWNERSHIP_FORBIDDEN');
    }
    return auth.userId;
  }
  if (suppliedTravellerId === undefined) {
    throw new AppError(422, 'Traveller ID is required', 'VALIDATION_ERROR');
  }
  return suppliedTravellerId;
}

async function requireMutationAccess(auth, travellerId, connection) {
  if (auth.role === 'traveller') return;
  const link = await repository.lockActiveLink(
    travellerId,
    auth.userId,
    connection,
  );
  if (!link) {
    throw new AppError(404, 'Traveller scope not found', 'TRAVELLER_SCOPE_NOT_FOUND');
  }
}

async function withReadAccess(auth, travellerId, operation) {
  if (auth.role === 'traveller') return operation(undefined);
  return withTransaction(async (connection) => {
    const link = await repository.lockActiveLink(
      travellerId,
      auth.userId,
      connection,
    );
    if (!link) {
      throw new AppError(
        404,
        'Traveller scope not found',
        'TRAVELLER_SCOPE_NOT_FOUND',
      );
    }
    return operation(connection);
  });
}

async function createDestination(auth, input) {
  const travellerId = requestedTravellerId(auth, input.travellerId);
  const generated = input.routeType ? await previewRoute(auth, input) : null;
  return withTransaction(async (connection) => {
    await requireMutationAccess(auth, travellerId, connection);
    const existing = await repository.lockDestinationByNameKind(
      travellerId,
      input.name,
      input.placeKind,
      connection,
    );
    if (existing) {
      const samePoint = input.latitude !== undefined &&
        existing.latitude !== null && existing.longitude !== null &&
        Math.abs(Number(existing.latitude) - input.latitude) < 0.00001 &&
        Math.abs(Number(existing.longitude) - input.longitude) < 0.00001;
      if (!generated || !samePoint) {
        throw new AppError(
          409,
          'A destination with this short name already exists',
          'DESTINATION_NAME_TAKEN',
        );
      }
      const storedInput = await prepareStoredOrigin(
        travellerId, auth.userId, input, connection,
      );
      await repository.updateDestination(
        existing.id, auth.userId, storedInput, connection,
      );
      await repository.replaceGeneratedRoute(
        travellerId,
        existing.id,
        auth.userId,
        storedInput,
        generated,
        connection,
        true,
      );
      return destinationResponse(
        await repository.findDestination(existing.id, connection),
      );
    }
    const storedInput = await prepareStoredOrigin(
      travellerId, auth.userId, input, connection,
    );
    const destinationId = await repository.createDestination(
      travellerId,
      auth.userId,
      storedInput,
      connection,
    );
    const destination = await repository.findDestination(destinationId, connection);
    if (generated) {
      await repository.replaceGeneratedRoute(
        travellerId, destinationId, auth.userId, storedInput, generated, connection,
      );
    }
    return destinationResponse(destination);
  });
}

async function listDestinations(auth, pagination) {
  const travellerId = requestedTravellerId(auth, pagination.travellerId);
  return withReadAccess(auth, travellerId, async (connection) => {
    const rows = await repository.listDestinations(
      travellerId,
      pagination.afterId,
      pagination.limit + 1,
      connection,
    );
    return paginated(rows, pagination.limit, destinationResponse);
  });
}

async function searchDestinations(auth, search) {
  const travellerId = requestedTravellerId(auth, search.travellerId);
  return withReadAccess(auth, travellerId, async (connection) => {
    const rows = await repository.searchDestinations(
      travellerId,
      search.query,
      search.afterId,
      search.limit + 1,
      connection,
    );
    return paginated(rows, search.limit, destinationResponse);
  });
}

async function updateDestination(auth, destinationId, input) {
  const before = await repository.findDestination(destinationId);
  const completeInput = before ? {
    ...input,
    travellerId: String(before.traveller_id),
    name: input.name ?? before.name,
    latitude: input.latitude ?? Number(before.latitude),
    longitude: input.longitude ?? Number(before.longitude),
  } : input;
  const generated = input.routeType && before
    ? await previewRoute(auth, completeInput)
    : null;
  return withTransaction(async (connection) => {
    const destination = await repository.lockDestination(destinationId, connection);
    if (!destination || !Boolean(destination.active)) {
      throw new AppError(404, 'Destination not found', 'DESTINATION_NOT_FOUND');
    }
    if (
      auth.role === 'traveller' &&
      String(destination.traveller_id) !== String(auth.userId)
    ) {
      throw new AppError(404, 'Destination not found', 'DESTINATION_NOT_FOUND');
    }
    await requireMutationAccess(auth, destination.traveller_id, connection);
    const storedInput = await prepareStoredOrigin(
      destination.traveller_id, auth.userId, completeInput, connection,
    );
    await repository.updateDestination(destinationId, auth.userId, storedInput, connection);
    const updated = await repository.findDestination(destinationId, connection);
    if (generated) {
      await repository.replaceGeneratedRoute(
        destination.traveller_id, destinationId, auth.userId,
        storedInput, generated, connection,
      );
    }
    return destinationResponse(updated);
  });
}

async function removeDestination(auth, destinationId) {
  return withTransaction(async (connection) => {
    const destination = await repository.lockDestination(destinationId, connection);
    if (!destination) {
      throw new AppError(404, 'Destination not found', 'DESTINATION_NOT_FOUND');
    }
    if (!Boolean(destination.active)) {
      throw new AppError(409, 'Destination is already removed', 'DESTINATION_NOT_ACTIVE');
    }
    if (
      auth.role === 'traveller' &&
      String(destination.traveller_id) !== String(auth.userId)
    ) {
      throw new AppError(404, 'Destination not found', 'DESTINATION_NOT_FOUND');
    }
    await requireMutationAccess(auth, destination.traveller_id, connection);
    await repository.removeDestination(destinationId, auth.userId, connection);
    const routes = await repository.deactivateRoutesForDestination(
      destinationId,
      destination.traveller_id,
      connection,
    );
    return {
      id: String(destinationId),
      travellerId: String(destination.traveller_id),
      status: 'removed',
      retiredOrDeactivatedRouteCount: routes.affectedRows,
    };
  });
}

async function createPlaceRequest(travellerId, input) {
  return withTransaction(async (connection) => {
    const link = await repository.lockActiveLinkForTravellerById(
      input.travellerCaretakerLinkId,
      travellerId,
      connection,
    );
    if (!link) {
      throw new AppError(404, 'Linked caretaker not found', 'LINK_NOT_FOUND');
    }
    const requestId = await repository.createPlaceRequest(
      travellerId,
      link.id,
      input.requestText,
      connection,
    );
    const request = await repository.findPlaceRequest(requestId, connection);
    return placeRequestResponse(request);
  });
}

async function listPlaceRequests(auth, pagination) {
  const rows = await repository.listPlaceRequests(
    auth.userId,
    auth.role,
    pagination.status,
    pagination.afterId,
    pagination.limit + 1,
  );
  return paginated(rows, pagination.limit, placeRequestResponse);
}

async function cancelPlaceRequest(placeRequestId, travellerId) {
  return withTransaction(async (connection) => {
    const request = await repository.lockPlaceRequestForTraveller(
      placeRequestId,
      travellerId,
      connection,
    );
    if (!request) {
      throw new AppError(404, 'Place request not found', 'PLACE_REQUEST_NOT_FOUND');
    }
    if (request.status !== 'pending') {
      throw new AppError(409, 'Place request is no longer pending', 'PLACE_REQUEST_NOT_PENDING');
    }
    const result = await repository.cancelPlaceRequest(
      placeRequestId,
      travellerId,
      connection,
    );
    if (result.affectedRows !== 1) {
      throw new AppError(409, 'Place request changed', 'PLACE_REQUEST_CONFLICT');
    }
    const cancelled = await repository.findPlaceRequest(placeRequestId, connection);
    return placeRequestResponse(cancelled);
  });
}

async function fulfilPlaceRequest(placeRequestId, caretakerId, input) {
  return withTransaction(async (connection) => {
    const target = await repository.findPlaceRequestTarget(
      placeRequestId,
      caretakerId,
      connection,
    );
    if (!target) {
      throw new AppError(404, 'Place request not found', 'PLACE_REQUEST_NOT_FOUND');
    }
    const link = await repository.lockActiveLinkById(
      target.traveller_caretaker_link_id,
      target.traveller_id,
      caretakerId,
      connection,
    );
    if (!link) {
      throw new AppError(404, 'Place request not found', 'PLACE_REQUEST_NOT_FOUND');
    }
    const request = await repository.lockPlaceRequestForCaretaker(
      placeRequestId,
      caretakerId,
      connection,
    );
    if (!request) {
      throw new AppError(404, 'Place request not found', 'PLACE_REQUEST_NOT_FOUND');
    }
    if (request.status !== 'pending') {
      throw new AppError(409, 'Place request is no longer pending', 'PLACE_REQUEST_NOT_PENDING');
    }

    const destinationId = await repository.createDestination(
      request.traveller_id,
      caretakerId,
      input,
      connection,
    );
    const fulfilled = await repository.fulfilPlaceRequest(
      placeRequestId,
      caretakerId,
      destinationId,
      connection,
    );
    if (fulfilled.affectedRows !== 1) {
      throw new AppError(409, 'Place request changed', 'PLACE_REQUEST_CONFLICT');
    }
    const placeRequest = await repository.findPlaceRequest(
      placeRequestId,
      connection,
    );
    const destination = await repository.findDestination(
      destinationId,
      connection,
    );
    return {
      placeRequest: placeRequestResponse(placeRequest),
      destination: destinationResponse(destination),
    };
  });
}

async function listRouteOptions(auth, pagination) {
  const travellerId = requestedTravellerId(auth, pagination.travellerId);
  return withReadAccess(auth, travellerId, async (connection) => {
    const rows = await repository.listVerifiedRoutes(
      travellerId,
      pagination.originPlaceId,
      pagination.destinationPlaceId,
      pagination.afterId,
      pagination.limit + 1,
      connection,
    );
    return paginated(rows, pagination.limit, routeResponse);
  });
}

async function getRouteDetails(auth, routeId) {
  return withTransaction(async (connection) => {
    const route = await repository.findVerifiedRoute(routeId, connection);
    if (!route) {
      throw new AppError(404, 'Route not available', 'ROUTE_NOT_AVAILABLE');
    }
    if (auth.role === 'traveller') {
      if (String(route.traveller_id) !== String(auth.userId)) {
        throw new AppError(404, 'Route not available', 'ROUTE_NOT_AVAILABLE');
      }
    } else {
      const link = await repository.lockActiveLink(
        route.traveller_id,
        auth.userId,
        connection,
      );
      if (!link) {
        throw new AppError(404, 'Route not available', 'ROUTE_NOT_AVAILABLE');
      }
    }
    const steps = await repository.listRouteSteps(routeId, connection);
    if (steps.length === 0) {
      throw new AppError(404, 'Route not available', 'ROUTE_NOT_AVAILABLE');
    }
    return {
      ...routeResponse(route),
      steps: steps.map((step) => ({
        id: String(step.id),
        sequence: Number(step.sequence_no),
        stepType: step.step_type,
        instructionEn: step.instruction_en,
        instructionNe: step.instruction_ne,
        landmarkName: step.landmark_name,
        latitude: step.latitude == null ? null : Number(step.latitude),
        longitude: step.longitude == null ? null : Number(step.longitude),
      })),
    };
  });
}

async function resolveCurrentOrigin(auth, routeId, point) {
  if (auth.role !== 'traveller') {
    throw new AppError(403, 'Operation is not permitted', 'ROLE_FORBIDDEN');
  }
  const template = await repository.findCurrentOriginTemplate(routeId, auth.userId);
  if (!template || template.destination_latitude == null || template.destination_longitude == null) {
    throw new AppError(404, 'Current-location route is not available', 'ROUTE_NOT_AVAILABLE');
  }
  const routing = {
    routeType: template.route_type,
    destinationName: template.destination_name,
    origin: point,
    destination: {
      latitude: Number(template.destination_latitude),
      longitude: Number(template.destination_longitude),
    },
    boarding: template.boarding_latitude == null ? undefined : {
      latitude: Number(template.boarding_latitude),
      longitude: Number(template.boarding_longitude),
    },
    exit: template.exit_latitude == null ? undefined : {
      latitude: Number(template.exit_latitude),
      longitude: Number(template.exit_longitude),
    },
  };
  const generated = await pedestrianRouting.generate(routing);
  const resolvedId = await withTransaction(async (connection) => {
    const originId = await repository.createNavigationOrigin(
      auth.userId, auth.userId, point, connection,
    );
    return repository.createResolvedRoute(
      auth.userId, originId, auth.userId, template, generated, connection,
    );
  });
  return getRouteDetails(auth, String(resolvedId));
}

async function authorizeSubscription(auth, travellerId) {
  if (auth.role === 'traveller') return String(auth.userId) === String(travellerId);
  if (auth.role !== 'caretaker') return false;
  return Boolean(await repository.findActiveLink(travellerId, auth.userId));
}

module.exports = {
  authorizeSubscription,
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
