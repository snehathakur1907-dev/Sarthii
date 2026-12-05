const { withTransaction } = require('../database');
const repository = require('../repositories/journey.repository');
const locationRepository = require('../repositories/location.repository');
const AppError = require('../utils/app-error');

function iso(value) {
  if (!value) return null;
  if (value instanceof Date) return value.toISOString();
  return `${String(value).replace(' ', 'T').slice(0, 23)}Z`;
}

function stepResponse(row) {
  return {
    id: String(row.id),
    index: Number(row.sequence_no) - 1,
    type: row.step_type,
    instruction: { en: row.instruction_en, ne: row.instruction_ne },
    landmarkName: row.landmark_name,
    imageRef: row.image_ref,
    audioRef: row.audio_ref,
    latitude: row.latitude == null ? null : Number(row.latitude),
    longitude: row.longitude == null ? null : Number(row.longitude),
  };
}

async function response(row, connection) {
  const steps = await repository.listSteps(row.route_id, connection);
  return {
    id: String(row.id),
    travellerId: String(row.traveller_id),
    routeId: String(row.route_id),
    status: row.status === 'active' && row.latest_event_type === 'delay_reported'
      ? 'delayed'
      : row.status,
    currentStepIndex: Number(row.current_sequence_no) - 1,
    sharingEnabled: Boolean(row.sharing_enabled),
    navigationMode: row.navigation_mode,
    startedAt: iso(row.started_at),
    pausedAt: iso(row.paused_at),
    endedAt: iso(row.ended_at),
    lastProgressAt: iso(row.last_progress_at),
    route: {
      displayName: row.display_name,
      routeType: row.route_type,
      estimatedMinutes: row.estimated_minutes,
      transportSummary: row.transport_summary,
      originName: row.origin_name,
      destinationName: row.destination_name,
      geometry: row.geometry_json == null ? [] :
        (typeof row.geometry_json === 'string' ? JSON.parse(row.geometry_json) : row.geometry_json),
    },
    steps: steps.map(stepResponse),
  };
}

function scope(auth, suppliedTravellerId) {
  if (auth.role === 'traveller') {
    if (suppliedTravellerId !== undefined && String(suppliedTravellerId) !== auth.userId) {
      throw new AppError(403, 'Operation is not permitted', 'OWNERSHIP_FORBIDDEN');
    }
    return auth.userId;
  }
  if (suppliedTravellerId === undefined) {
    throw new AppError(422, 'Traveller ID is required', 'VALIDATION_ERROR');
  }
  return suppliedTravellerId;
}

async function start(travellerId, input) {
  return withTransaction(async (connection) => {
    await repository.lockTraveller(travellerId, connection);
    const duplicate = await repository.findEventByKey(input.idempotencyKey, connection);
    if (duplicate) {
      if (duplicate.event_type !== 'started') {
        throw new AppError(409, 'Idempotency key was used for another event', 'IDEMPOTENCY_CONFLICT');
      }
      const existing = await repository.findJourney(duplicate.journey_id, connection);
      if (String(existing.traveller_id) !== String(travellerId)) {
        throw new AppError(409, 'Idempotency key was used for another journey', 'IDEMPOTENCY_CONFLICT');
      }
      return { journey: await response(existing, connection), duplicate: true };
    }
    const active = await repository.findCurrentForTraveller(travellerId, connection);
    if (active) {
      throw new AppError(409, 'A journey is already in progress', 'JOURNEY_ALREADY_ACTIVE');
    }
    const route = await repository.findVerifiedRoute(input.routeId, travellerId, connection, true);
    if (!route) throw new AppError(404, 'Verified route not found', 'VERIFIED_ROUTE_NOT_FOUND');
    const steps = await repository.listSteps(input.routeId, connection);
    if (steps.length === 0) throw new AppError(409, 'Verified route has no journey steps', 'ROUTE_STEPS_MISSING');
    const journeyId = await repository.createJourney(
      travellerId, input.routeId, steps[0].id, input.idempotencyKey,
      input.navigationMode, connection,
    );
    if (input.shareProgress) await repository.grantToActiveLinks(journeyId, travellerId, connection);
    const created = await repository.findJourney(journeyId, connection);
    return { journey: await response(created, connection), duplicate: false };
  });
}

async function current(auth, input) {
  const travellerId = scope(auth, input.travellerId);
  return withTransaction(async (connection) => {
    if (input.journeyId !== undefined) {
      const exact = auth.role === 'traveller'
        ? await repository.findJourney(input.journeyId, connection)
        : await repository.findAuthorizedById(
          input.journeyId, travellerId, auth.userId, connection,
        );
      if (!exact || String(exact.traveller_id) !== String(travellerId)) return null;
      return response(exact, connection);
    }
    const row = auth.role === 'traveller'
      ? await repository.findCurrentForTraveller(travellerId, connection)
      : await repository.findAuthorizedCurrent(travellerId, auth.userId, connection);
    return row ? response(row, connection) : null;
  });
}

async function event(travellerId, journeyId, input) {
  return withTransaction(async (connection) => {
    const duplicate = await repository.findEventByKey(input.idempotencyKey, connection);
    if (duplicate) {
      if (String(duplicate.journey_id) !== String(journeyId) || duplicate.event_type !== input.eventType) {
        throw new AppError(409, 'Idempotency key was used for another event', 'IDEMPOTENCY_CONFLICT');
      }
      const existing = await repository.findJourney(journeyId, connection);
      if (!existing || String(existing.traveller_id) !== String(travellerId)) {
        throw new AppError(404, 'Journey not found', 'JOURNEY_NOT_FOUND');
      }
      return { journey: await response(existing, connection), duplicate: true };
    }
    const journey = await repository.findJourney(journeyId, connection, true);
    if (!journey || String(journey.traveller_id) !== String(travellerId)) {
      throw new AppError(404, 'Journey not found', 'JOURNEY_NOT_FOUND');
    }
    const steps = await repository.listSteps(journey.route_id, connection);
    const currentIndex = Number(journey.current_sequence_no) - 1;
    let eventStepId = null;
    if (input.eventType === 'step_completed') {
      if (journey.status !== 'active' || input.stepIndex !== currentIndex || currentIndex >= steps.length - 1) {
        throw new AppError(409, 'Step cannot be completed in the current journey state', 'INVALID_JOURNEY_TRANSITION');
      }
      eventStepId = journey.current_route_step_id;
      await repository.updateProgress(journeyId, steps[currentIndex + 1].id, connection);
    } else if (input.eventType === 'paused') {
      if (journey.status !== 'active') throw new AppError(409, 'Journey cannot be paused', 'INVALID_JOURNEY_TRANSITION');
      await repository.setStatus(journeyId, 'paused', connection);
    } else if (input.eventType === 'resumed') {
      if (journey.status === 'paused') {
        await repository.setStatus(journeyId, 'active', connection);
      } else if (journey.status === 'active' && journey.latest_event_type === 'delay_reported') {
        await repository.touch(journeyId, connection);
      } else {
        throw new AppError(409, 'Journey cannot be resumed', 'INVALID_JOURNEY_TRANSITION');
      }
    } else if (input.eventType === 'delay_reported') {
      if (journey.status !== 'active') throw new AppError(409, 'Delay cannot be recorded now', 'INVALID_JOURNEY_TRANSITION');
      await repository.touch(journeyId, connection);
    } else if (input.eventType === 'arrived') {
      if (journey.status !== 'active' || currentIndex !== steps.length - 1) {
        throw new AppError(409, 'Arrival cannot be confirmed before the final step', 'INVALID_JOURNEY_TRANSITION');
      }
      await repository.setStatus(journeyId, 'completed', connection);
      await repository.revokeConsents(journeyId, 'journey_ended', null, connection);
      await locationRepository.deleteJourney(journeyId, connection);
    } else if (input.eventType === 'ended') {
      if (!['active', 'paused'].includes(journey.status)) {
        throw new AppError(409, 'Journey has already ended', 'INVALID_JOURNEY_TRANSITION');
      }
      await repository.setStatus(journeyId, 'ended', connection);
      await repository.revokeConsents(journeyId, 'journey_ended', null, connection);
      await locationRepository.deleteJourney(journeyId, connection);
    }
    await repository.insertEvent(
      journeyId, travellerId, eventStepId, input.eventType, input.idempotencyKey, connection,
    );
    const updated = await repository.findJourney(journeyId, connection);
    return { journey: await response(updated, connection), duplicate: false };
  });
}

async function sharing(travellerId, journeyId, enabled) {
  return withTransaction(async (connection) => {
    const journey = await repository.findJourney(journeyId, connection, true);
    if (!journey || String(journey.traveller_id) !== String(travellerId)) {
      throw new AppError(404, 'Journey not found', 'JOURNEY_NOT_FOUND');
    }
    if (!['active', 'paused'].includes(journey.status)) {
      throw new AppError(409, 'Sharing can only change during a journey', 'INVALID_JOURNEY_TRANSITION');
    }
    if (enabled) await repository.grantToActiveLinks(journeyId, travellerId, connection);
    else {
      await repository.revokeConsents(journeyId, 'traveller_revoked', travellerId, connection);
      await locationRepository.deleteJourney(journeyId, connection);
    }
    const updated = await repository.findJourney(journeyId, connection);
    return response(updated, connection);
  });
}

async function history(auth, input) {
  const travellerId = scope(auth, input.travellerId);
  return withTransaction(async (connection) => {
    const rows = await repository.listHistory(
      travellerId, auth.role === 'caretaker' ? auth.userId : null,
      input.afterId, input.limit + 1, connection,
    );
    const visible = rows.slice(0, input.limit);
    return {
      items: await Promise.all(visible.map((row) => response(row, connection))),
      nextAfterId: rows.length > input.limit ? String(visible.at(-1).id) : null,
    };
  });
}

async function authorizeUpdate(auth, travellerId, journeyId) {
  if (auth.role !== 'caretaker') return false;
  return Boolean(await repository.findProgressUpdateAccess(
    journeyId, travellerId, auth.userId,
  ));
}

module.exports = { authorizeUpdate, current, event, history, sharing, start };
