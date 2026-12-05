const { executeQuery } = require('../database');

function query(sql, parameters = [], connection) {
  return executeQuery(sql, parameters, { connection });
}

async function lockTraveller(travellerId, connection) {
  const rows = await query(
    `SELECT id
       FROM users
      WHERE id = ? AND role = 'traveller' AND account_status = 'active'
      LIMIT 1
      FOR UPDATE`,
    [travellerId],
    connection,
  );
  return rows[0] ?? null;
}

async function findCurrentJourney(travellerId, connection) {
  const rows = await query(
    `SELECT j.id, j.current_route_step_id,
            step.instruction_en, step.instruction_ne
       FROM journeys j
       JOIN route_steps step ON step.id = j.current_route_step_id
      WHERE j.traveller_id = ? AND j.status IN ('active', 'paused')
      LIMIT 1
      FOR UPDATE`,
    [travellerId],
    connection,
  );
  return rows[0] ?? null;
}

async function findByIdempotency(travellerId, idempotencyKey, connection) {
  const rows = await query(
    `SELECT id
       FROM alerts
      WHERE created_by_traveller_id = ?
        AND idempotency_key = UUID_TO_BIN(?)
      LIMIT 1`,
    [travellerId, idempotencyKey],
    connection,
  );
  return rows[0] ?? null;
}

async function findRecentDuplicate(
  travellerId,
  journeyId,
  alertType,
  connection,
) {
  const rows = await query(
    `SELECT id
       FROM alerts
      WHERE created_by_traveller_id = ?
        AND journey_id <=> ?
        AND alert_type = ?
        AND status = 'open'
        AND created_at >= UTC_TIMESTAMP(6) - INTERVAL 30 SECOND
      ORDER BY id DESC
      LIMIT 1
      FOR UPDATE`,
    [travellerId, journeyId, alertType],
    connection,
  );
  return rows[0] ?? null;
}

async function listActiveLinks(travellerId, connection) {
  return query(
    `SELECT id, caretaker_id
       FROM traveller_caretaker_links
      WHERE traveller_id = ? AND active = TRUE
      ORDER BY id
      FOR UPDATE`,
    [travellerId],
    connection,
  );
}

async function createAlert(input, connection) {
  const result = await query(
    `INSERT INTO alerts
       (journey_id, created_by_traveller_id, route_step_id, alert_type,
        idempotency_key, status, created_at, updated_at)
     VALUES (?, ?, ?, ?, UUID_TO_BIN(?), 'open', UTC_TIMESTAMP(6),
             UTC_TIMESTAMP(6))`,
    [
      input.journeyId,
      input.travellerId,
      input.routeStepId,
      input.alertType,
      input.idempotencyKey,
    ],
    connection,
  );
  return result.insertId;
}

async function createRecipients(
  alertId,
  travellerId,
  links,
  shareContact,
  connection,
) {
  for (const link of links) {
    await query(
      `INSERT INTO alert_recipients
         (alert_id, traveller_id, traveller_caretaker_link_id,
          delivery_status, notified_at, acknowledged_at,
          contact_access_granted_at, contact_access_expires_at,
          created_at, updated_at)
       VALUES (?, ?, ?, 'pending', NULL, NULL,
               IF(?, UTC_TIMESTAMP(6), NULL),
               IF(?, UTC_TIMESTAMP(6) + INTERVAL 24 HOUR, NULL), UTC_TIMESTAMP(6),
               UTC_TIMESTAMP(6))`,
      [alertId, travellerId, link.id, shareContact, shareContact],
      connection,
    );
  }
}

async function findForTraveller(alertId, travellerId, connection) {
  const rows = await query(
    `SELECT a.id, a.journey_id, a.created_by_traveller_id, a.route_step_id,
            a.alert_type, a.status, a.created_at, a.resolved_at,
            step.instruction_en, step.instruction_ne
       FROM alerts a
       LEFT JOIN route_steps step ON step.id = a.route_step_id
      WHERE a.id = ? AND a.created_by_traveller_id = ?
      LIMIT 1`,
    [alertId, travellerId],
    connection,
  );
  return rows[0] ?? null;
}

async function listForCaretaker(
  caretakerId,
  travellerId,
  beforeId,
  limit,
  connection,
) {
  return query(
    `SELECT a.id, a.journey_id, a.created_by_traveller_id, a.route_step_id,
            a.alert_type, a.status, a.created_at, a.resolved_at,
            recipient.delivery_status, recipient.notified_at,
            recipient.acknowledged_at,
            step.instruction_en, step.instruction_ne
       FROM traveller_caretaker_links link
       JOIN alert_recipients recipient
         ON recipient.traveller_caretaker_link_id = link.id
        AND recipient.traveller_id = link.traveller_id
       JOIN alerts a
         ON a.id = recipient.alert_id
        AND a.created_by_traveller_id = recipient.traveller_id
       LEFT JOIN route_steps step ON step.id = a.route_step_id
      WHERE link.caretaker_id = ?
        AND link.traveller_id = ?
        AND link.active = TRUE
        AND (? IS NULL OR a.id < ?)
      ORDER BY a.id DESC
      LIMIT ?`,
    [caretakerId, travellerId, beforeId, beforeId, limit],
    connection,
  );
}

async function lockRecipient(alertId, caretakerId, connection) {
  const rows = await query(
    `SELECT recipient.alert_id, recipient.traveller_caretaker_link_id,
            recipient.acknowledged_at, link.traveller_id
       FROM alert_recipients recipient
       JOIN traveller_caretaker_links link
         ON link.id = recipient.traveller_caretaker_link_id
        AND link.traveller_id = recipient.traveller_id
      WHERE recipient.alert_id = ?
        AND link.caretaker_id = ?
        AND link.active = TRUE
      LIMIT 1
      FOR UPDATE`,
    [alertId, caretakerId],
    connection,
  );
  return rows[0] ?? null;
}

async function acknowledge(alertId, linkId, connection) {
  await query(
    `UPDATE alert_recipients
        SET acknowledged_at = UTC_TIMESTAMP(6), updated_at = UTC_TIMESTAMP(6)
      WHERE alert_id = ?
        AND traveller_caretaker_link_id = ?
        AND acknowledged_at IS NULL`,
    [alertId, linkId],
    connection,
  );
}

async function findForCaretaker(alertId, caretakerId, connection) {
  const rows = await query(
    `SELECT a.id, a.journey_id, a.created_by_traveller_id, a.route_step_id,
            a.alert_type, a.status, a.created_at, a.resolved_at,
            recipient.delivery_status, recipient.notified_at,
            recipient.acknowledged_at,
            step.instruction_en, step.instruction_ne
       FROM alert_recipients recipient
       JOIN traveller_caretaker_links link
         ON link.id = recipient.traveller_caretaker_link_id
        AND link.traveller_id = recipient.traveller_id
       JOIN alerts a ON a.id = recipient.alert_id
       LEFT JOIN route_steps step ON step.id = a.route_step_id
      WHERE a.id = ? AND link.caretaker_id = ? AND link.active = TRUE
      LIMIT 1`,
    [alertId, caretakerId],
    connection,
  );
  return rows[0] ?? null;
}

async function findContact(alertId, caretakerId, connection) {
  const rows = await query(
    `SELECT traveller.phone_e164
       FROM alert_recipients recipient
       JOIN traveller_caretaker_links link
         ON link.id = recipient.traveller_caretaker_link_id
        AND link.traveller_id = recipient.traveller_id
       JOIN alerts alert
         ON alert.id = recipient.alert_id
        AND alert.created_by_traveller_id = recipient.traveller_id
       JOIN users traveller ON traveller.id = recipient.traveller_id
      WHERE recipient.alert_id = ?
        AND link.caretaker_id = ?
        AND link.active = TRUE
        AND recipient.contact_access_granted_at IS NOT NULL
        AND recipient.contact_access_expires_at > UTC_TIMESTAMP(6)
      LIMIT 1`,
    [alertId, caretakerId],
    connection,
  );
  return rows[0] ?? null;
}

async function findActiveLink(travellerId, caretakerId, connection) {
  const rows = await query(
    `SELECT id
       FROM traveller_caretaker_links
      WHERE traveller_id = ? AND caretaker_id = ? AND active = TRUE
      LIMIT 1`,
    [travellerId, caretakerId],
    connection,
  );
  return rows[0] ?? null;
}

async function findAuthorizedRecipient(alertId, caretakerId, connection) {
  const rows = await query(
    `SELECT recipient.traveller_caretaker_link_id AS link_id,
            recipient.traveller_id
       FROM alert_recipients recipient
       JOIN traveller_caretaker_links link
         ON link.id = recipient.traveller_caretaker_link_id
        AND link.traveller_id = recipient.traveller_id
      WHERE recipient.alert_id = ?
        AND link.caretaker_id = ?
        AND link.active = TRUE
      LIMIT 1`,
    [alertId, caretakerId],
    connection,
  );
  return rows[0] ?? null;
}

async function markNotified(alertId, linkId, connection) {
  await query(
    `UPDATE alert_recipients
        SET delivery_status = 'notified',
            notified_at = COALESCE(notified_at, UTC_TIMESTAMP(6)),
            updated_at = UTC_TIMESTAMP(6)
      WHERE alert_id = ? AND traveller_caretaker_link_id = ?`,
    [alertId, linkId],
    connection,
  );
}

module.exports = {
  acknowledge,
  createAlert,
  createRecipients,
  findActiveLink,
  findAuthorizedRecipient,
  findByIdempotency,
  findContact,
  findCurrentJourney,
  findForCaretaker,
  findForTraveller,
  findRecentDuplicate,
  listActiveLinks,
  listForCaretaker,
  lockRecipient,
  lockTraveller,
  markNotified,
};
