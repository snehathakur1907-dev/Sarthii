const { withTransaction } = require('../database');
const repository = require('../repositories/destination-route.repository');
const AppError = require('../utils/app-error');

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
    address: row.address,
    createdAt: dateToIso(row.created_at),
    updatedAt: dateToIso(row.updated_at),
  };
}

function routeResponse(row) {
  return {
    id: String(row.id),
    travellerId: String(row.traveller_id),
    origin: {
      id: String(row.origin_place_id),
      name: row.origin_name,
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
  return withTransaction(async (connection) => {
    await requireMutationAccess(auth, travellerId, connection);
    const destinationId = await repository.createDestination(
      travellerId,
      auth.userId,
      input,
      connection,
    );
    const destination = await repository.findDestination(destinationId, connection);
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
    await repository.updateDestination(destinationId, auth.userId, input, connection);
    const updated = await repository.findDestination(destinationId, connection);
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
      })),
    };
  });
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
  removeDestination,
  searchDestinations,
  updateDestination,
};
