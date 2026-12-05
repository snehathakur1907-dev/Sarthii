const { executeQuery } = require('../database');

function query(sql, parameters = [], connection) {
  return executeQuery(sql, parameters, { connection });
}

async function lockSubmissionScope(journeyId, travellerId, connection) {
  const rows = await query(
    `SELECT j.id, j.traveller_id, j.status, j.navigation_mode
       FROM journeys j
      WHERE j.id = ? AND j.traveller_id = ?
        AND j.status IN ('active', 'paused')
        AND j.navigation_mode = 'real_gps'
        AND EXISTS (
          SELECT 1 FROM journey_sharing_consents c
           WHERE c.journey_id = j.id AND c.permission_type = 'live_location'
             AND c.revoked_at IS NULL
        )
      LIMIT 1 FOR UPDATE`,
    [journeyId, travellerId], connection,
  );
  return rows[0] ?? null;
}

async function simulationStep(journeyId, travellerId, stepIndex, connection) {
  const rows = await query(
    `SELECT j.id AS journey_id, rs.id AS route_step_id, rs.latitude, rs.longitude
       FROM journeys j JOIN route_steps rs ON rs.route_id = j.route_id
      WHERE j.id = ? AND j.traveller_id = ? AND j.navigation_mode = 'simulation'
        AND j.status IN ('active', 'paused') AND rs.sequence_no = ?
        AND j.current_route_step_id = rs.id
        AND rs.latitude IS NOT NULL AND rs.longitude IS NOT NULL
        AND EXISTS (SELECT 1 FROM journey_sharing_consents c WHERE c.journey_id = j.id
          AND c.permission_type = 'live_location' AND c.revoked_at IS NULL)
      LIMIT 1 FOR UPDATE`,
    [journeyId, travellerId, stepIndex + 1], connection,
  );
  return rows[0] ?? null;
}

async function upsertSimulation(row, connection) {
  await query(
    `INSERT INTO journey_simulation_locations
       (journey_id, route_step_id, latitude, longitude, observed_at)
     VALUES (?, ?, ?, ?, UTC_TIMESTAMP(6))
     ON DUPLICATE KEY UPDATE route_step_id = VALUES(route_step_id),
       latitude = VALUES(latitude), longitude = VALUES(longitude), observed_at = UTC_TIMESTAMP(6)`,
    [row.journey_id, row.route_step_id, row.latitude, row.longitude], connection,
  );
}

async function upsertLatest(journeyId, input, connection) {
  return query(
    `INSERT INTO journey_locations
       (journey_id, latitude, longitude, accuracy_metres, observed_at, received_at)
     VALUES (?, ?, ?, ?, ?, UTC_TIMESTAMP(6))
     ON DUPLICATE KEY UPDATE
       latitude = IF(VALUES(observed_at) >= observed_at, VALUES(latitude), latitude),
       longitude = IF(VALUES(observed_at) >= observed_at, VALUES(longitude), longitude),
       accuracy_metres = IF(VALUES(observed_at) >= observed_at, VALUES(accuracy_metres), accuracy_metres),
       received_at = IF(VALUES(observed_at) >= observed_at, UTC_TIMESTAMP(6), received_at),
       observed_at = GREATEST(observed_at, VALUES(observed_at))`,
    [journeyId, input.latitude, input.longitude, input.accuracyMetres, input.observedAt],
    connection,
  );
}

async function findForTraveller(journeyId, travellerId, connection) {
  const rows = await query(
    `SELECT j.id AS journey_id, j.navigation_mode,
            CASE WHEN j.navigation_mode = 'simulation' THEN sl.latitude ELSE jl.latitude END AS latitude,
            CASE WHEN j.navigation_mode = 'simulation' THEN sl.longitude ELSE jl.longitude END AS longitude,
            CASE WHEN j.navigation_mode = 'simulation' THEN 0 ELSE jl.accuracy_metres END AS accuracy_metres,
            CASE WHEN j.navigation_mode = 'simulation' THEN sl.observed_at ELSE jl.observed_at END AS observed_at,
            CASE WHEN j.navigation_mode = 'simulation' THEN sl.observed_at ELSE jl.received_at END AS received_at
       FROM journeys j
       LEFT JOIN journey_locations jl ON jl.journey_id = j.id
       LEFT JOIN journey_simulation_locations sl ON sl.journey_id = j.id
      WHERE j.id = ? AND j.traveller_id = ?
      LIMIT 1`,
    [journeyId, travellerId], connection,
  );
  return rows[0] ?? null;
}

async function findAuthorizedCurrent(travellerId, caretakerId, connection) {
  const rows = await query(
    `SELECT j.id AS journey_id, j.navigation_mode,
            CASE WHEN j.navigation_mode = 'simulation' THEN sl.latitude ELSE jl.latitude END AS latitude,
            CASE WHEN j.navigation_mode = 'simulation' THEN sl.longitude ELSE jl.longitude END AS longitude,
            CASE WHEN j.navigation_mode = 'simulation' THEN 0 ELSE jl.accuracy_metres END AS accuracy_metres,
            CASE WHEN j.navigation_mode = 'simulation' THEN sl.observed_at ELSE jl.observed_at END AS observed_at,
            CASE WHEN j.navigation_mode = 'simulation' THEN sl.observed_at ELSE jl.received_at END AS received_at
       FROM journeys j
       JOIN traveller_caretaker_links l
         ON l.traveller_id = j.traveller_id AND l.caretaker_id = ? AND l.active = TRUE
       JOIN journey_sharing_consents c
         ON c.journey_id = j.id AND c.traveller_caretaker_link_id = l.id
        AND c.permission_type = 'live_location' AND c.revoked_at IS NULL
       LEFT JOIN journey_locations jl ON jl.journey_id = j.id
       LEFT JOIN journey_simulation_locations sl ON sl.journey_id = j.id
      WHERE j.traveller_id = ? AND j.status IN ('active', 'paused')
      LIMIT 1`,
    [caretakerId, travellerId], connection,
  );
  return rows[0] ?? null;
}

async function deleteJourney(journeyId, connection) {
  await query('DELETE FROM journey_locations WHERE journey_id = ?', [journeyId], connection);
  return query(
    'DELETE FROM journey_simulation_locations WHERE journey_id = ?',
    [journeyId], connection,
  );
}

async function deleteWithoutConsentForLink(linkId, connection) {
  await query(
    `DELETE jl FROM journey_locations jl
      JOIN journeys j ON j.id = jl.journey_id
     WHERE EXISTS (
       SELECT 1 FROM journey_sharing_consents oldc
        WHERE oldc.journey_id = j.id AND oldc.traveller_caretaker_link_id = ?
          AND oldc.permission_type = 'live_location'
     ) AND NOT EXISTS (
       SELECT 1 FROM journey_sharing_consents activec
        WHERE activec.journey_id = j.id AND activec.permission_type = 'live_location'
          AND activec.revoked_at IS NULL
     )`,
    [linkId], connection,
  );
  return query(
    `DELETE sl FROM journey_simulation_locations sl
      JOIN journeys j ON j.id = sl.journey_id
     WHERE EXISTS (
       SELECT 1 FROM journey_sharing_consents oldc
        WHERE oldc.journey_id = j.id AND oldc.traveller_caretaker_link_id = ?
          AND oldc.permission_type = 'live_location'
     ) AND NOT EXISTS (
       SELECT 1 FROM journey_sharing_consents activec
        WHERE activec.journey_id = j.id AND activec.permission_type = 'live_location'
          AND activec.revoked_at IS NULL
     )`,
    [linkId], connection,
  );
}

module.exports = {
  deleteJourney, deleteWithoutConsentForLink, findAuthorizedCurrent,
  findForTraveller, lockSubmissionScope, simulationStep, upsertLatest,
  upsertSimulation,
};
