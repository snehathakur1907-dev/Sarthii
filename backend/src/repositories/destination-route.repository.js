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
       (traveller_id, name, address, latitude, longitude, image_ref,
        created_by_user_id, updated_by_user_id, active, created_at, updated_at)
     VALUES (?, ?, ?, NULL, NULL, NULL, ?, ?, TRUE, UTC_TIMESTAMP(6),
             UTC_TIMESTAMP(6))`,
    [travellerId, input.name, input.address ?? null, actorId, actorId],
    connection,
  );
  return result.insertId;
}

async function findDestination(destinationId, connection) {
  const rows = await query(
    `SELECT id, traveller_id, name, address, active,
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
    `SELECT id, traveller_id, name, address, active
       FROM places
      WHERE id = ?
      LIMIT 1
      FOR UPDATE`,
    [destinationId],
    connection,
  );
  return rows[0] ?? null;
}

async function updateDestination(destinationId, actorId, input, connection) {
  const hasName = input.name !== undefined;
  const hasAddress = input.address !== undefined;
  return query(
    `UPDATE places
        SET name = CASE WHEN ? THEN ? ELSE name END,
            address = CASE WHEN ? THEN ? ELSE address END,
            updated_by_user_id = ?, updated_at = UTC_TIMESTAMP(6)
      WHERE id = ? AND active = TRUE`,
    [
      hasName,
      input.name ?? null,
      hasAddress,
      input.address ?? null,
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
    `SELECT id, traveller_id, name, address,
            DATE_FORMAT(created_at, '%Y-%m-%d %H:%i:%s.%f') AS created_at,
            DATE_FORMAT(updated_at, '%Y-%m-%d %H:%i:%s.%f') AS updated_at
       FROM places
      WHERE traveller_id = ? AND active = TRUE AND id > ?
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
    `SELECT id, traveller_id, name, address,
            DATE_FORMAT(created_at, '%Y-%m-%d %H:%i:%s.%f') AS created_at,
            DATE_FORMAT(updated_at, '%Y-%m-%d %H:%i:%s.%f') AS updated_at
       FROM places
      WHERE traveller_id = ?
        AND active = TRUE
        AND id > ?
        AND LOCATE(LOWER(?), LOWER(CONCAT(name, ' ', COALESCE(address, '')))) > 0
      ORDER BY id
      LIMIT ?`,
    [travellerId, afterId, searchText, limit],
    connection,
  );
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
            DATE_FORMAT(r.verified_at, '%Y-%m-%d %H:%i:%s.%f') AS verified_at,
            origin.name AS origin_name, destination.name AS destination_name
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
            DATE_FORMAT(r.verified_at, '%Y-%m-%d %H:%i:%s.%f') AS verified_at,
            origin.name AS origin_name, origin.address AS origin_address,
            destination.name AS destination_name,
            destination.address AS destination_address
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
            landmark_name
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
  createPlaceRequest,
  deactivateRoutesForDestination,
  findActiveLink,
  findDestination,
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
  lockPlaceRequestForCaretaker,
  lockPlaceRequestForTraveller,
  removeDestination,
  searchDestinations,
  updateDestination,
};
