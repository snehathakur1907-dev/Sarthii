const { executeQuery } = require('../database');

function query(sql, parameters = [], connection) {
  return executeQuery(sql, parameters, { connection });
}

const journeySelect = `
  SELECT j.id, j.traveller_id, j.route_id, j.current_route_step_id, j.status, j.navigation_mode,
         j.started_at, j.paused_at, j.ended_at, j.last_progress_at,
         r.display_name, r.route_type, r.estimated_minutes, r.transport_summary,
         r.geometry_json,
         op.name AS origin_name, dp.name AS destination_name,
         rs.sequence_no AS current_sequence_no,
         (
           SELECT je.event_type FROM journey_events je
            WHERE je.journey_id = j.id ORDER BY je.id DESC LIMIT 1
         ) AS latest_event_type,
         EXISTS(
           SELECT 1 FROM journey_sharing_consents c
            WHERE c.journey_id = j.id AND c.permission_type = 'journey_progress'
              AND c.revoked_at IS NULL
         ) AS sharing_enabled
    FROM journeys j
    JOIN routes r ON r.id = j.route_id
    JOIN places op ON op.id = r.origin_place_id
    JOIN places dp ON dp.id = r.destination_place_id
    JOIN route_steps rs ON rs.id = j.current_route_step_id`;

async function findVerifiedRoute(routeId, travellerId, connection, lock = false) {
  const rows = await query(
    `SELECT r.id, r.traveller_id
       FROM routes r
       JOIN places op ON op.id = r.origin_place_id AND op.active = TRUE
       JOIN places dp ON dp.id = r.destination_place_id AND dp.active = TRUE
      WHERE r.id = ? AND r.traveller_id = ? AND r.active = TRUE
        AND r.verification_status = 'verified'
      LIMIT 1${lock ? ' FOR UPDATE' : ''}`,
    [routeId, travellerId], connection,
  );
  return rows[0] ?? null;
}

async function lockTraveller(travellerId, connection) {
  const rows = await query(
    `SELECT id FROM users WHERE id = ? AND role = 'traveller' LIMIT 1 FOR UPDATE`,
    [travellerId], connection,
  );
  return rows[0] ?? null;
}

async function listSteps(routeId, connection) {
  return query(
    `SELECT id, sequence_no, step_type, instruction_en, instruction_ne,
            landmark_name, image_ref, audio_ref, latitude, longitude
       FROM route_steps WHERE route_id = ? ORDER BY sequence_no`,
    [routeId], connection,
  );
}

async function findEventByKey(key, connection) {
  const rows = await query(
    `SELECT journey_id, event_type FROM journey_events
      WHERE idempotency_key = UNHEX(REPLACE(?, '-', '')) LIMIT 1`,
    [key], connection,
  );
  return rows[0] ?? null;
}

async function createJourney(travellerId, routeId, stepId, key, navigationMode, connection) {
  const result = await query(
    `INSERT INTO journeys
       (traveller_id, route_id, current_route_step_id, status, navigation_mode, started_at, last_progress_at)
     VALUES (?, ?, ?, 'active', ?, UTC_TIMESTAMP(6), UTC_TIMESTAMP(6))`,
    [travellerId, routeId, stepId, navigationMode], connection,
  );
  await insertEvent(result.insertId, travellerId, stepId, 'started', key, connection);
  return result.insertId;
}

function insertEvent(journeyId, actorId, stepId, eventType, key, connection) {
  return query(
    `INSERT INTO journey_events
       (journey_id, actor_user_id, route_step_id, event_type, idempotency_key, occurred_at)
     VALUES (?, ?, ?, ?, UNHEX(REPLACE(?, '-', '')), UTC_TIMESTAMP(6))`,
    [journeyId, actorId, stepId, eventType, key], connection,
  );
}

async function findJourney(id, connection, lock = false) {
  const rows = await query(`${journeySelect} WHERE j.id = ? LIMIT 1${lock ? ' FOR UPDATE' : ''}`, [id], connection);
  return rows[0] ?? null;
}

async function findCurrentForTraveller(travellerId, connection) {
  const rows = await query(
    `${journeySelect} WHERE j.traveller_id = ? AND j.status IN ('active', 'paused') LIMIT 1`,
    [travellerId], connection,
  );
  return rows[0] ?? null;
}

async function findAuthorizedCurrent(travellerId, caretakerId, connection) {
  const rows = await query(
    `${journeySelect}
      JOIN traveller_caretaker_links l ON l.traveller_id = j.traveller_id
       AND l.caretaker_id = ? AND l.active = TRUE
      JOIN journey_sharing_consents ac ON ac.journey_id = j.id
       AND ac.traveller_caretaker_link_id = l.id
       AND ac.permission_type = 'journey_progress' AND ac.revoked_at IS NULL
     WHERE j.traveller_id = ? AND j.status IN ('active', 'paused') LIMIT 1`,
    [caretakerId, travellerId], connection,
  );
  return rows[0] ?? null;
}

async function findAuthorizedById(journeyId, travellerId, caretakerId, connection) {
  const rows = await query(
    `${journeySelect}
      JOIN traveller_caretaker_links l ON l.traveller_id = j.traveller_id
       AND l.caretaker_id = ? AND l.active = TRUE
      JOIN journey_sharing_consents ac ON ac.journey_id = j.id
       AND ac.traveller_caretaker_link_id = l.id
       AND ac.permission_type = 'journey_progress'
       AND (ac.revoked_at IS NULL OR ac.revocation_reason = 'journey_ended')
     WHERE j.id = ? AND j.traveller_id = ? LIMIT 1`,
    [caretakerId, journeyId, travellerId], connection,
  );
  return rows[0] ?? null;
}

async function findProgressUpdateAccess(journeyId, travellerId, caretakerId, connection) {
  const rows = await query(
    `SELECT j.id
       FROM journeys j
       JOIN traveller_caretaker_links l
         ON l.traveller_id = j.traveller_id AND l.caretaker_id = ? AND l.active = TRUE
       JOIN journey_sharing_consents c
         ON c.journey_id = j.id AND c.traveller_caretaker_link_id = l.id
        AND c.permission_type = 'journey_progress'
        AND (c.revoked_at IS NULL OR c.revocation_reason = 'journey_ended')
      WHERE j.id = ? AND j.traveller_id = ?
      LIMIT 1`,
    [caretakerId, journeyId, travellerId], connection,
  );
  return rows[0] ?? null;
}

async function updateProgress(id, nextStepId, connection) {
  return query(
    `UPDATE journeys SET current_route_step_id = ?, last_progress_at = UTC_TIMESTAMP(6)
      WHERE id = ? AND status = 'active'`,
    [nextStepId, id], connection,
  );
}

async function setStatus(id, status, connection) {
  if (status === 'paused') {
    return query(`UPDATE journeys SET status = 'paused', paused_at = UTC_TIMESTAMP(6), last_progress_at = UTC_TIMESTAMP(6) WHERE id = ? AND status = 'active'`, [id], connection);
  }
  if (status === 'active') {
    return query(`UPDATE journeys SET status = 'active', paused_at = NULL, last_progress_at = UTC_TIMESTAMP(6) WHERE id = ? AND status = 'paused'`, [id], connection);
  }
  return query(
    `UPDATE journeys SET status = ?, ended_at = UTC_TIMESTAMP(6), paused_at = NULL,
            last_progress_at = UTC_TIMESTAMP(6) WHERE id = ? AND status IN ('active', 'paused')`,
    [status, id], connection,
  );
}

function touch(id, connection) {
  return query(`UPDATE journeys SET last_progress_at = UTC_TIMESTAMP(6) WHERE id = ?`, [id], connection);
}

async function grantToActiveLinks(journeyId, travellerId, connection) {
  return query(
    `INSERT INTO journey_sharing_consents
       (journey_id, traveller_id, traveller_caretaker_link_id,
        granted_by_traveller_id, permission_type, granted_at)
     SELECT ?, ?, l.id, ?, permissions.permission_type, UTC_TIMESTAMP(6)
       FROM traveller_caretaker_links l
       JOIN (SELECT 'journey_progress' AS permission_type
             UNION ALL SELECT 'live_location') permissions
      WHERE l.traveller_id = ? AND l.active = TRUE
        AND NOT EXISTS (
          SELECT 1 FROM journey_sharing_consents c
           WHERE c.journey_id = ? AND c.traveller_caretaker_link_id = l.id
             AND c.permission_type = permissions.permission_type AND c.revoked_at IS NULL
        )`,
    [journeyId, travellerId, travellerId, travellerId, journeyId], connection,
  );
}

function revokeConsents(journeyId, reason, actorId, connection) {
  return query(
    `UPDATE journey_sharing_consents
        SET revoked_at = UTC_TIMESTAMP(6), revoked_by_user_id = ?, revocation_reason = ?
      WHERE journey_id = ? AND revoked_at IS NULL`,
    [actorId, reason, journeyId], connection,
  );
}

async function listHistory(travellerId, caretakerId, afterId, limit, connection) {
  const accessJoin = caretakerId
    ? `JOIN traveller_caretaker_links l ON l.traveller_id = j.traveller_id AND l.caretaker_id = ? AND l.active = TRUE
       JOIN journey_sharing_consents hc ON hc.journey_id = j.id AND hc.traveller_caretaker_link_id = l.id
        AND hc.permission_type = 'journey_progress' AND hc.revocation_reason = 'journey_ended'`
    : '';
  const params = caretakerId
    ? [caretakerId, travellerId, afterId, limit]
    : [travellerId, afterId, limit];
  return query(
    `${journeySelect} ${accessJoin}
      WHERE j.traveller_id = ? AND j.status IN ('completed', 'ended') AND j.id > ?
      ORDER BY j.id LIMIT ?`, params, connection,
  );
}

module.exports = {
  createJourney, findAuthorizedById, findAuthorizedCurrent, findCurrentForTraveller,
  findEventByKey,
  findProgressUpdateAccess,
  findJourney, findVerifiedRoute, grantToActiveLinks, insertEvent, listHistory,
  listSteps, lockTraveller, revokeConsents, setStatus, touch, updateProgress,
};
