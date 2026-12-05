const { executeQuery } = require('../database');

function query(sql, parameters = [], connection) {
  return executeQuery(sql, parameters, { connection });
}

async function findActiveLink(travellerId, caretakerId, connection) {
  const rows = await query(
    `SELECT id, traveller_id, caretaker_id
       FROM traveller_caretaker_links
      WHERE traveller_id = ? AND caretaker_id = ? AND active = TRUE
      LIMIT 1`,
    [travellerId, caretakerId],
    connection,
  );
  return rows[0] ?? null;
}

async function lockActiveLink(travellerId, caretakerId, connection) {
  const rows = await query(
    `SELECT id, traveller_id, caretaker_id
       FROM traveller_caretaker_links
      WHERE traveller_id = ? AND caretaker_id = ? AND active = TRUE
      LIMIT 1
      FOR UPDATE`,
    [travellerId, caretakerId],
    connection,
  );
  return rows[0] ?? null;
}

async function lockActiveLinkById(linkId, travellerId, caretakerId, connection) {
  const rows = await query(
    `SELECT id, traveller_id, caretaker_id
       FROM traveller_caretaker_links
      WHERE id = ? AND traveller_id = ? AND caretaker_id = ? AND active = TRUE
      LIMIT 1
      FOR UPDATE`,
    [linkId, travellerId, caretakerId],
    connection,
  );
  return rows[0] ?? null;
}

async function lockActiveLinkForTravellerById(linkId, travellerId, connection) {
  const rows = await query(
    `SELECT id, traveller_id, caretaker_id
       FROM traveller_caretaker_links
      WHERE id = ? AND traveller_id = ? AND active = TRUE
      LIMIT 1
      FOR UPDATE`,
    [linkId, travellerId],
    connection,
  );
  return rows[0] ?? null;
}

async function createDestination(travellerId, actorId, input, connection) {
  const result = await query(
    `INSERT INTO places
       (traveller_id, name, place_kind, address, latitude, longitude,
        origin_mode, origin_place_id, origin_latitude, origin_longitude,
        configured_route_type,
        boarding_latitude, boarding_longitude, exit_latitude, exit_longitude,
        development_demo, image_ref, created_by_user_id,
        updated_by_user_id, active, created_at, updated_at)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NULL, ?, ?, TRUE, UTC_TIMESTAMP(6),
             UTC_TIMESTAMP(6))`,
    [travellerId, input.name, input.placeKind ?? 'custom', input.address ?? null,
      input.latitude ?? null, input.longitude ?? null, input.originMode ?? 'saved_place',
      input.originPlaceId ?? null, input.originPoint?.latitude ?? null,
      input.originPoint?.longitude ?? null, input.routeType ?? null,
      input.boardingPoint?.latitude ?? null, input.boardingPoint?.longitude ?? null,
      input.exitPoint?.latitude ?? null, input.exitPoint?.longitude ?? null,
      Boolean(input.developmentDemo), actorId, actorId],
    connection,
  );
  return result.insertId;
}

async function findDestination(destinationId, connection) {
  const rows = await query(
    `SELECT id, traveller_id, name, place_kind, address, latitude, longitude,
            origin_mode, origin_place_id, origin_latitude, origin_longitude,
            configured_route_type,
            boarding_latitude, boarding_longitude, exit_latitude, exit_longitude,
            development_demo, active,
            created_by_user_id, updated_by_user_id,
            DATE_FORMAT(created_at, '%Y-%m-%d %H:%i:%s.%f') AS created_at,
            DATE_FORMAT(updated_at, '%Y-%m-%d %H:%i:%s.%f') AS updated_at
       FROM places
      WHERE id = ?
      LIMIT 1`,
    [destinationId],
    connection,
  );
  return rows[0] ?? null;
}

async function lockDestination(destinationId, connection) {
  const rows = await query(
    `SELECT id, traveller_id, name, place_kind, address, latitude, longitude,
            origin_mode, origin_place_id, origin_latitude, origin_longitude,
            configured_route_type,
            boarding_latitude, boarding_longitude, exit_latitude, exit_longitude,
            development_demo, active
       FROM places
      WHERE id = ?
      LIMIT 1
      FOR UPDATE`,
    [destinationId],
    connection,
  );
  return rows[0] ?? null;
}

async function lockDestinationByNameKind(
  travellerId,
  name,
  placeKind,
  connection,
) {
  const rows = await query(
    `SELECT id, traveller_id, name, place_kind, latitude, longitude, active
       FROM places
      WHERE traveller_id = ? AND active = TRUE AND navigation_origin = FALSE
        AND place_kind = ? AND LOWER(TRIM(name)) = LOWER(TRIM(?))
      ORDER BY id
      LIMIT 1
      FOR UPDATE`,
    [travellerId, placeKind ?? 'custom', name],
    connection,
  );
  return rows[0] ?? null;
}

async function updateDestination(destinationId, actorId, input, connection) {
  const hasName = input.name !== undefined;
  const hasAddress = input.address !== undefined;
  const configured = input.latitude !== undefined;
  return query(
    `UPDATE places
        SET name = CASE WHEN ? THEN ? ELSE name END,
            address = CASE WHEN ? THEN ? ELSE address END,
            place_kind = CASE WHEN ? THEN ? ELSE place_kind END,
            latitude = CASE WHEN ? THEN ? ELSE latitude END,
            longitude = CASE WHEN ? THEN ? ELSE longitude END,
            origin_mode = CASE WHEN ? THEN ? ELSE origin_mode END,
            origin_place_id = CASE WHEN ? THEN ? ELSE origin_place_id END,
            origin_latitude = CASE WHEN ? THEN ? ELSE origin_latitude END,
            origin_longitude = CASE WHEN ? THEN ? ELSE origin_longitude END,
            configured_route_type = CASE WHEN ? THEN ? ELSE configured_route_type END,
            boarding_latitude = CASE WHEN ? THEN ? ELSE boarding_latitude END,
            boarding_longitude = CASE WHEN ? THEN ? ELSE boarding_longitude END,
            exit_latitude = CASE WHEN ? THEN ? ELSE exit_latitude END,
            exit_longitude = CASE WHEN ? THEN ? ELSE exit_longitude END,
            development_demo = CASE WHEN ? THEN ? ELSE development_demo END,
            updated_by_user_id = ?, updated_at = UTC_TIMESTAMP(6)
      WHERE id = ? AND active = TRUE`,
    [
      hasName,
      input.name ?? null,
      hasAddress,
      input.address ?? null,
      input.placeKind !== undefined, input.placeKind ?? null,
      configured, input.latitude ?? null, configured, input.longitude ?? null,
      input.originMode !== undefined, input.originMode ?? null,
      input.originMode !== undefined, input.originPlaceId ?? null,
      input.originMode !== undefined, input.originPoint?.latitude ?? null,
      input.originMode !== undefined, input.originPoint?.longitude ?? null,
      input.routeType !== undefined, input.routeType ?? null,
      input.routeType !== undefined, input.boardingPoint?.latitude ?? null,
      input.routeType !== undefined, input.boardingPoint?.longitude ?? null,
      input.routeType !== undefined, input.exitPoint?.latitude ?? null,
      input.routeType !== undefined, input.exitPoint?.longitude ?? null,
      input.developmentDemo !== undefined, Boolean(input.developmentDemo),
      actorId,
      destinationId,
    ],
    connection,
  );
}

async function removeDestination(destinationId, actorId, connection) {
  return query(
    `UPDATE places
        SET active = FALSE, updated_by_user_id = ?, updated_at = UTC_TIMESTAMP(6)
      WHERE id = ? AND active = TRUE`,
    [actorId, destinationId],
    connection,
  );
}

async function deactivateRoutesForDestination(
  destinationId,
  travellerId,
  connection,
) {
  return query(
    `UPDATE routes
        SET active = FALSE,
            verification_status = CASE
              WHEN verification_status = 'verified' THEN 'retired'
              ELSE verification_status
            END,
            updated_at = UTC_TIMESTAMP(6)
      WHERE traveller_id = ?
        AND (origin_place_id = ? OR destination_place_id = ?)
        AND active = TRUE`,
    [travellerId, destinationId, destinationId],
    connection,
  );
}

async function listDestinations(travellerId, afterId, limit, connection) {
  return query(
    `SELECT id, traveller_id, name, place_kind, address, latitude, longitude,
            origin_mode, origin_place_id, origin_latitude, origin_longitude,
            configured_route_type,
            boarding_latitude, boarding_longitude, exit_latitude, exit_longitude,
            development_demo,
            DATE_FORMAT(created_at, '%Y-%m-%d %H:%i:%s.%f') AS created_at,
            DATE_FORMAT(updated_at, '%Y-%m-%d %H:%i:%s.%f') AS updated_at
       FROM places
      WHERE traveller_id = ? AND active = TRUE AND navigation_origin = FALSE AND id > ?
      ORDER BY id
      LIMIT ?`,
    [travellerId, afterId, limit],
    connection,
  );
}

async function searchDestinations(
  travellerId,
  searchText,
  afterId,
  limit,
  connection,
) {
  return query(
    `SELECT id, traveller_id, name, place_kind, address, latitude, longitude,
            origin_mode, origin_place_id, origin_latitude, origin_longitude,
            configured_route_type,
            boarding_latitude, boarding_longitude, exit_latitude, exit_longitude,
            development_demo,
            DATE_FORMAT(created_at, '%Y-%m-%d %H:%i:%s.%f') AS created_at,
            DATE_FORMAT(updated_at, '%Y-%m-%d %H:%i:%s.%f') AS updated_at
       FROM places
      WHERE traveller_id = ?
        AND active = TRUE AND navigation_origin = FALSE
        AND id > ?
        AND LOCATE(LOWER(?), LOWER(CONCAT(name, ' ', COALESCE(address, '')))) > 0
      ORDER BY id
      LIMIT ?`,
    [travellerId, afterId, searchText, limit],
    connection,
  );
}

async function findOwnedActivePlace(placeId, travellerId, connection) {
  const rows = await query(
    `SELECT id, traveller_id, name, latitude, longitude FROM places
      WHERE id = ? AND traveller_id = ? AND active = TRUE LIMIT 1`,
    [placeId, travellerId], connection,
  );
  return rows[0] ?? null;
}

async function findCurrentOriginTemplate(routeId, travellerId, connection) {
  const rows = await query(
    `SELECT r.id, r.route_type, r.destination_place_id,
            r.boarding_latitude, r.boarding_longitude,
            r.exit_latitude, r.exit_longitude, r.development_demo,
            destination.name AS destination_name,
            destination.latitude AS destination_latitude,
            destination.longitude AS destination_longitude
       FROM routes r
       JOIN places destination ON destination.id = r.destination_place_id
        AND destination.traveller_id = r.traveller_id
      WHERE r.id = ? AND r.traveller_id = ? AND r.active = TRUE
        AND r.verification_status = 'verified'
        AND destination.active = TRUE
        AND destination.origin_mode = 'traveller_current'
      LIMIT 1`,
    [routeId, travellerId], connection,
  );
  return rows[0] ?? null;
}

async function createNavigationOrigin(travellerId, actorId, point, connection) {
  const result = await query(
    `INSERT INTO places
       (traveller_id, name, place_kind, latitude, longitude, origin_mode,
        navigation_origin, created_by_user_id, updated_by_user_id, active,
        created_at, updated_at)
     VALUES (?, 'Current location start', 'custom', ?, ?, 'saved_place', TRUE,
             ?, ?, TRUE, UTC_TIMESTAMP(6), UTC_TIMESTAMP(6))`,
    [travellerId, point.latitude, point.longitude, actorId, actorId], connection,
  );
  return result.insertId;
}

async function createResolvedRoute(
  travellerId,
  originPlaceId,
  actorId,
  template,
  generated,
  connection,
) {
  const result = await query(
    `INSERT INTO routes
       (traveller_id, origin_place_id, destination_place_id, route_type, display_name,
        estimated_minutes, transport_summary, geometry_json, distance_metres,
        boarding_latitude, boarding_longitude, exit_latitude, exit_longitude,
        development_demo, version, verification_status, verification_source,
        verified_at, created_by_user_id, active)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 1, 'verified',
             'Traveller current location with OpenStreetMap pedestrian route',
             UTC_TIMESTAMP(6), ?, TRUE)`,
    [travellerId, originPlaceId, template.destination_place_id, template.route_type,
      template.route_type === 'walking' ? 'Walking' : 'Walking + Bus',
      generated.estimatedMinutes,
      template.route_type === 'walking' ? 'Walking route' : 'Configured bus points with walking segments',
      JSON.stringify(generated.geometry), generated.distanceMetres,
      template.boarding_latitude, template.boarding_longitude,
      template.exit_latitude, template.exit_longitude,
      Boolean(template.development_demo), actorId], connection,
  );
  for (const step of generated.steps) {
    await query(
      `INSERT INTO route_steps
         (route_id, sequence_no, step_type, instruction_en, instruction_ne, latitude, longitude)
       VALUES (?, ?, ?, ?, ?, ?, ?)`,
      [result.insertId, step.sequence, step.stepType, step.instructionEn,
        step.instructionNe, step.latitude, step.longitude], connection,
    );
  }
  return result.insertId;
}

async function replaceGeneratedRoute(
  travellerId,
  destinationId,
  actorId,
  input,
  generated,
  connection,
  preserveOtherRouteTypes = false,
) {
  await query(
    `UPDATE routes SET active = FALSE, verification_status = 'retired', updated_at = UTC_TIMESTAMP(6)
      WHERE traveller_id = ? AND destination_place_id = ?
        AND (? = FALSE OR route_type = ?)
        AND active = TRUE AND verification_status = 'verified'`,
    [
      travellerId,
      destinationId,
      preserveOtherRouteTypes,
      input.routeType,
    ],
    connection,
  );
  const versions = await query(
    `SELECT COALESCE(MAX(version), 0) AS version FROM routes
      WHERE traveller_id = ? AND origin_place_id = ? AND destination_place_id = ? AND route_type = ?`,
    [travellerId, input.originPlaceId, destinationId, input.routeType], connection,
  );
  const result = await query(
    `INSERT INTO routes
       (traveller_id, origin_place_id, destination_place_id, route_type, display_name,
        estimated_minutes, transport_summary, geometry_json, distance_metres,
        boarding_latitude, boarding_longitude, exit_latitude, exit_longitude,
        development_demo, version, verification_status, verification_source,
        verified_at, created_by_user_id, active)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'verified',
             ?, UTC_TIMESTAMP(6), ?, TRUE)`,
    [travellerId, input.originPlaceId, destinationId, input.routeType,
      input.routeType === 'walking' ? 'Walking' : 'Walking + Bus', generated.estimatedMinutes,
      input.routeType === 'walking' ? 'Walking route' : 'Configured bus points with walking segments',
      JSON.stringify(generated.geometry), generated.distanceMetres,
      input.boardingPoint?.latitude ?? null, input.boardingPoint?.longitude ?? null,
      input.exitPoint?.latitude ?? null, input.exitPoint?.longitude ?? null,
      input.developmentDemo, Number(versions[0].version) + 1,
      input.originMode === 'traveller_current'
        ? 'Route generation deferred until Traveller grants GPS at journey start'
        : 'Caretaker confirmed OpenStreetMap pedestrian route',
      actorId], connection,
  );
  for (const step of generated.steps) {
    await query(
      `INSERT INTO route_steps
         (route_id, sequence_no, step_type, instruction_en, instruction_ne, latitude, longitude)
       VALUES (?, ?, ?, ?, ?, ?, ?)`,
      [result.insertId, step.sequence, step.stepType, step.instructionEn,
        step.instructionNe, step.latitude, step.longitude], connection,
    );
  }
  return result.insertId;
}

async function createPlaceRequest(travellerId, linkId, requestText, connection) {
  const result = await query(
    `INSERT INTO place_requests
       (traveller_id, traveller_caretaker_link_id, requested_by_user_id,
        request_text, status, created_at, updated_at)
     VALUES (?, ?, ?, ?, 'pending', UTC_TIMESTAMP(6), UTC_TIMESTAMP(6))`,
    [travellerId, linkId, travellerId, requestText],
    connection,
  );
  return result.insertId;
}

async function findPlaceRequest(placeRequestId, connection) {
  const rows = await query(
    `SELECT pr.id, pr.traveller_id, pr.traveller_caretaker_link_id,
            pr.request_text, pr.status, pr.fulfilled_place_id,
            pr.cancellation_reason,
            DATE_FORMAT(pr.created_at, '%Y-%m-%d %H:%i:%s.%f') AS created_at,
            DATE_FORMAT(pr.fulfilled_at, '%Y-%m-%d %H:%i:%s.%f') AS fulfilled_at,
            DATE_FORMAT(pr.cancelled_at, '%Y-%m-%d %H:%i:%s.%f') AS cancelled_at,
            l.caretaker_id, c.display_name AS caretaker_name,
            t.display_name AS traveller_name
       FROM place_requests pr
       JOIN traveller_caretaker_links l
         ON l.id = pr.traveller_caretaker_link_id
       JOIN users c ON c.id = l.caretaker_id
       JOIN users t ON t.id = pr.traveller_id
      WHERE pr.id = ?
      LIMIT 1`,
    [placeRequestId],
    connection,
  );
  return rows[0] ?? null;
}

async function listPlaceRequests(userId, role, status, afterId, limit, connection) {
  return query(
    `SELECT pr.id, pr.traveller_id, pr.traveller_caretaker_link_id,
            pr.request_text, pr.status, pr.fulfilled_place_id,
            pr.cancellation_reason,
            DATE_FORMAT(pr.created_at, '%Y-%m-%d %H:%i:%s.%f') AS created_at,
            DATE_FORMAT(pr.fulfilled_at, '%Y-%m-%d %H:%i:%s.%f') AS fulfilled_at,
            DATE_FORMAT(pr.cancelled_at, '%Y-%m-%d %H:%i:%s.%f') AS cancelled_at,
            l.caretaker_id, c.display_name AS caretaker_name,
            t.display_name AS traveller_name
       FROM place_requests pr
       JOIN traveller_caretaker_links l
         ON l.id = pr.traveller_caretaker_link_id
       JOIN users c ON c.id = l.caretaker_id
       JOIN users t ON t.id = pr.traveller_id
      WHERE pr.status = ? AND pr.id > ?
        AND (
          (? = 'traveller' AND pr.traveller_id = ?)
          OR (
            ? = 'caretaker'
            AND l.caretaker_id = ?
            AND l.active = TRUE
          )
        )
      ORDER BY pr.id
      LIMIT ?`,
    [status, afterId, role, userId, role, userId, limit],
    connection,
  );
}

async function lockPlaceRequestForTraveller(
  placeRequestId,
  travellerId,
  connection,
) {
  const rows = await query(
    `SELECT id, traveller_id, traveller_caretaker_link_id, status
       FROM place_requests
      WHERE id = ? AND traveller_id = ?
      LIMIT 1
      FOR UPDATE`,
    [placeRequestId, travellerId],
    connection,
  );
  return rows[0] ?? null;
}

async function findPlaceRequestTarget(placeRequestId, caretakerId, connection) {
  const rows = await query(
    `SELECT pr.id, pr.traveller_id, pr.traveller_caretaker_link_id,
            l.caretaker_id
       FROM place_requests pr
       JOIN traveller_caretaker_links l
         ON l.id = pr.traveller_caretaker_link_id
      WHERE pr.id = ? AND l.caretaker_id = ?
      LIMIT 1`,
    [placeRequestId, caretakerId],
    connection,
  );
  return rows[0] ?? null;
}

async function lockPlaceRequestForCaretaker(
  placeRequestId,
  caretakerId,
  connection,
) {
  const rows = await query(
    `SELECT pr.id, pr.traveller_id, pr.traveller_caretaker_link_id,
            pr.status
       FROM place_requests pr
       JOIN traveller_caretaker_links l
         ON l.id = pr.traveller_caretaker_link_id
      WHERE pr.id = ? AND l.caretaker_id = ?
      LIMIT 1
      FOR UPDATE`,
    [placeRequestId, caretakerId],
    connection,
  );
  return rows[0] ?? null;
}

async function cancelPlaceRequest(placeRequestId, travellerId, connection) {
  return query(
    `UPDATE place_requests
        SET status = 'cancelled', cancelled_at = UTC_TIMESTAMP(6),
            cancellation_reason = 'traveller_cancelled',
            updated_at = UTC_TIMESTAMP(6)
      WHERE id = ? AND traveller_id = ? AND status = 'pending'`,
    [placeRequestId, travellerId],
    connection,
  );
}

async function fulfilPlaceRequest(
  placeRequestId,
  caretakerId,
  destinationId,
  connection,
) {
  return query(
    `UPDATE place_requests
        SET status = 'fulfilled', fulfilled_by_user_id = ?,
            fulfilled_place_id = ?, fulfilled_at = UTC_TIMESTAMP(6),
            updated_at = UTC_TIMESTAMP(6)
      WHERE id = ? AND status = 'pending'`,
    [caretakerId, destinationId, placeRequestId],
    connection,
  );
}

async function listVerifiedRoutes(
  travellerId,
  originPlaceId,
  destinationPlaceId,
  afterId,
  limit,
  connection,
) {
  return query(
    `SELECT r.id, r.traveller_id, r.origin_place_id, r.destination_place_id,
            r.route_type, r.display_name, r.estimated_minutes,
            r.transport_summary, r.version, r.verification_source,
            r.geometry_json, r.distance_metres,
            DATE_FORMAT(r.verified_at, '%Y-%m-%d %H:%i:%s.%f') AS verified_at,
            origin.name AS origin_name, destination.name AS destination_name,
            (origin.navigation_origin OR destination.origin_mode = 'traveller_current')
              AS current_location_origin
       FROM routes r
       JOIN places origin
         ON origin.id = r.origin_place_id AND origin.traveller_id = r.traveller_id
       JOIN places destination
         ON destination.id = r.destination_place_id
        AND destination.traveller_id = r.traveller_id
      WHERE r.traveller_id = ?
        AND r.origin_place_id = ?
        AND r.destination_place_id = ?
        AND r.active = TRUE
        AND r.verification_status = 'verified'
        AND origin.active = TRUE
        AND destination.active = TRUE
        AND r.id > ?
      ORDER BY r.id
      LIMIT ?`,
    [travellerId, originPlaceId, destinationPlaceId, afterId, limit],
    connection,
  );
}

async function findVerifiedRoute(routeId, connection) {
  const rows = await query(
    `SELECT r.id, r.traveller_id, r.origin_place_id, r.destination_place_id,
            r.route_type, r.display_name, r.estimated_minutes,
            r.transport_summary, r.version, r.verification_source,
            r.geometry_json, r.distance_metres,
            DATE_FORMAT(r.verified_at, '%Y-%m-%d %H:%i:%s.%f') AS verified_at,
            origin.name AS origin_name, origin.address AS origin_address,
            destination.name AS destination_name,
            destination.address AS destination_address,
            (origin.navigation_origin OR destination.origin_mode = 'traveller_current')
              AS current_location_origin
       FROM routes r
       JOIN places origin
         ON origin.id = r.origin_place_id AND origin.traveller_id = r.traveller_id
       JOIN places destination
         ON destination.id = r.destination_place_id
        AND destination.traveller_id = r.traveller_id
      WHERE r.id = ?
        AND r.active = TRUE
        AND r.verification_status = 'verified'
        AND origin.active = TRUE
        AND destination.active = TRUE
      LIMIT 1`,
    [routeId],
    connection,
  );
  return rows[0] ?? null;
}

async function listRouteSteps(routeId, connection) {
  return query(
    `SELECT id, sequence_no, step_type, instruction_en, instruction_ne,
            landmark_name, latitude, longitude
       FROM route_steps
      WHERE route_id = ?
      ORDER BY sequence_no`,
    [routeId],
    connection,
  );
}

module.exports = {
  cancelPlaceRequest,
  createDestination,
  createNavigationOrigin,
  createPlaceRequest,
  createResolvedRoute,
  deactivateRoutesForDestination,
  findActiveLink,
  findCurrentOriginTemplate,
  findDestination,
  findOwnedActivePlace,
  findPlaceRequest,
  findPlaceRequestTarget,
  findVerifiedRoute,
  fulfilPlaceRequest,
  listDestinations,
  listPlaceRequests,
  listRouteSteps,
  listVerifiedRoutes,
  lockActiveLink,
  lockActiveLinkById,
  lockActiveLinkForTravellerById,
  lockDestination,
  lockDestinationByNameKind,
  lockPlaceRequestForCaretaker,
  lockPlaceRequestForTraveller,
  removeDestination,
  replaceGeneratedRoute,
  searchDestinations,
  updateDestination,
};
