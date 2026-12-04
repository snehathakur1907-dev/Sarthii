const { executeQuery } = require('../database');

function query(sql, parameters = [], connection) {
  return executeQuery(sql, parameters, { connection });
}

async function findProfile(userId, connection) {
  const rows = await query(
    `SELECT id, role, display_name, email, phone_e164, account_status,
            DATE_FORMAT(activated_at, '%Y-%m-%d %H:%i:%s.%f') AS activated_at,
            DATE_FORMAT(verified_at, '%Y-%m-%d %H:%i:%s.%f') AS verified_at
       FROM users
      WHERE id = ? AND account_status = 'active'
      LIMIT 1`,
    [userId],
    connection,
  );
  return rows[0] ?? null;
}

async function updateDisplayName(userId, displayName, connection) {
  return query(
    `UPDATE users
        SET display_name = ?
      WHERE id = ? AND account_status = 'active'`,
    [displayName, userId],
    connection,
  );
}

async function findPreferences(userId, connection) {
  const rows = await query(
    `SELECT user_id, locale, large_text_enabled, audio_guidance_enabled,
            sms_updates_enabled
       FROM user_preferences
      WHERE user_id = ?
      LIMIT 1`,
    [userId],
    connection,
  );
  return rows[0] ?? null;
}

async function updatePreferences(userId, input, connection) {
  return query(
    `UPDATE user_preferences
        SET locale = COALESCE(?, locale),
            large_text_enabled = COALESCE(?, large_text_enabled),
            audio_guidance_enabled = COALESCE(?, audio_guidance_enabled),
            sms_updates_enabled = COALESCE(?, sms_updates_enabled)
      WHERE user_id = ?`,
    [
      input.locale ?? null,
      input.largeTextEnabled ?? null,
      input.audioGuidanceEnabled ?? null,
      input.smsUpdatesEnabled ?? null,
      userId,
    ],
    connection,
  );
}

async function lockActiveUser(userId, role, connection) {
  const rows = await query(
    `SELECT id, role, display_name
       FROM users
      WHERE id = ? AND role = ? AND account_status = 'active'
      LIMIT 1
      FOR UPDATE`,
    [userId, role],
    connection,
  );
  return rows[0] ?? null;
}

async function revokeUnusedLinkCodes(travellerId, connection) {
  return query(
    `UPDATE link_codes
        SET revoked_at = UTC_TIMESTAMP(6)
      WHERE traveller_id = ?
        AND consumed_at IS NULL
        AND revoked_at IS NULL`,
    [travellerId],
    connection,
  );
}

async function createLinkCode(travellerId, codeHash, connection) {
  const result = await query(
    `INSERT INTO link_codes
       (traveller_id, code_hash, expires_at, created_at)
     VALUES (?, ?, DATE_ADD(UTC_TIMESTAMP(6), INTERVAL 10 MINUTE), UTC_TIMESTAMP(6))`,
    [travellerId, codeHash],
    connection,
  );
  const rows = await query(
    `SELECT id,
            DATE_FORMAT(expires_at, '%Y-%m-%d %H:%i:%s.%f') AS expires_at
       FROM link_codes
      WHERE id = ?
      LIMIT 1`,
    [result.insertId],
    connection,
  );
  return rows[0];
}

async function findLinkCodeForUpdate(codeHash, connection) {
  const rows = await query(
    `SELECT c.id, c.traveller_id, c.consumed_at, c.revoked_at,
            (c.expires_at <= UTC_TIMESTAMP(6)) AS expired,
            u.account_status AS traveller_status, u.role AS traveller_role,
            u.display_name AS traveller_name
       FROM link_codes c
       JOIN users u ON u.id = c.traveller_id
      WHERE c.code_hash = ?
      LIMIT 1
      FOR UPDATE`,
    [codeHash],
    connection,
  );
  return rows[0] ?? null;
}

async function findLinkForPairForUpdate(travellerId, caretakerId, connection) {
  const rows = await query(
    `SELECT id, traveller_id, caretaker_id, active
       FROM traveller_caretaker_links
      WHERE traveller_id = ? AND caretaker_id = ?
      LIMIT 1
      FOR UPDATE`,
    [travellerId, caretakerId],
    connection,
  );
  return rows[0] ?? null;
}

async function findPendingRequestForPairForUpdate(
  travellerId,
  caretakerId,
  connection,
) {
  const rows = await query(
    `SELECT id
       FROM link_requests
      WHERE traveller_id = ?
        AND caretaker_id = ?
        AND status = 'pending'
      LIMIT 1
      FOR UPDATE`,
    [travellerId, caretakerId],
    connection,
  );
  return rows[0] ?? null;
}

async function createLinkRequest(codeId, travellerId, caretakerId, connection) {
  const result = await query(
    `INSERT INTO link_requests
       (link_code_id, traveller_id, caretaker_id, status, requested_at,
        created_at, updated_at)
     VALUES (?, ?, ?, 'pending', UTC_TIMESTAMP(6), UTC_TIMESTAMP(6),
             UTC_TIMESTAMP(6))`,
    [codeId, travellerId, caretakerId],
    connection,
  );
  return result.insertId;
}

async function consumeLinkCode(codeId, connection) {
  return query(
    `UPDATE link_codes
        SET consumed_at = UTC_TIMESTAMP(6)
      WHERE id = ?
        AND consumed_at IS NULL
        AND revoked_at IS NULL
        AND expires_at > UTC_TIMESTAMP(6)`,
    [codeId],
    connection,
  );
}

async function findRequestForDecisionForUpdate(
  requestId,
  userId,
  role,
  connection,
) {
  const rows = await query(
    `SELECT id, traveller_id, caretaker_id, status
       FROM link_requests
      WHERE id = ?
        AND (
          (? = 'traveller' AND traveller_id = ?)
          OR (? = 'caretaker' AND caretaker_id = ?)
        )
      LIMIT 1
      FOR UPDATE`,
    [requestId, role, userId, role, userId],
    connection,
  );
  return rows[0] ?? null;
}

async function approveRequest(requestId, travellerId, connection) {
  return query(
    `UPDATE link_requests
        SET status = 'approved', decided_at = UTC_TIMESTAMP(6),
            decision_by_traveller_id = ?, updated_at = UTC_TIMESTAMP(6)
      WHERE id = ? AND traveller_id = ? AND status = 'pending'`,
    [travellerId, requestId, travellerId],
    connection,
  );
}

async function declineRequest(requestId, travellerId, connection) {
  return query(
    `UPDATE link_requests
        SET status = 'declined', decided_at = UTC_TIMESTAMP(6),
            decision_by_traveller_id = ?, updated_at = UTC_TIMESTAMP(6)
      WHERE id = ? AND traveller_id = ? AND status = 'pending'`,
    [travellerId, requestId, travellerId],
    connection,
  );
}

async function cancelRequest(requestId, caretakerId, connection) {
  return query(
    `UPDATE link_requests
        SET status = 'cancelled', cancelled_at = UTC_TIMESTAMP(6),
            updated_at = UTC_TIMESTAMP(6)
      WHERE id = ? AND caretaker_id = ? AND status = 'pending'`,
    [requestId, caretakerId],
    connection,
  );
}

async function createLink(request, connection) {
  const result = await query(
    `INSERT INTO traveller_caretaker_links
       (traveller_id, caretaker_id, latest_approved_request_id, active,
        approved_at, created_at, updated_at)
     VALUES (?, ?, ?, TRUE, UTC_TIMESTAMP(6), UTC_TIMESTAMP(6), UTC_TIMESTAMP(6))`,
    [request.traveller_id, request.caretaker_id, request.id],
    connection,
  );
  return result.insertId;
}

async function reactivateLink(linkId, requestId, connection) {
  return query(
    `UPDATE traveller_caretaker_links
        SET latest_approved_request_id = ?, active = TRUE,
            approved_at = UTC_TIMESTAMP(6), unlinked_at = NULL,
            unlinked_by_user_id = NULL, updated_at = UTC_TIMESTAMP(6)
      WHERE id = ? AND active = FALSE`,
    [requestId, linkId],
    connection,
  );
}

async function findLinkById(linkId, connection) {
  const rows = await query(
    `SELECT l.id, l.traveller_id, l.caretaker_id, l.active,
            DATE_FORMAT(l.approved_at, '%Y-%m-%d %H:%i:%s.%f') AS approved_at,
            t.display_name AS traveller_name,
            c.display_name AS caretaker_name
       FROM traveller_caretaker_links l
       JOIN users t ON t.id = l.traveller_id
       JOIN users c ON c.id = l.caretaker_id
      WHERE l.id = ?
      LIMIT 1`,
    [linkId],
    connection,
  );
  return rows[0] ?? null;
}

async function listPendingRequests(userId, role, afterId, limit, connection) {
  return query(
    `SELECT r.id, r.traveller_id, r.caretaker_id,
            DATE_FORMAT(r.requested_at, '%Y-%m-%d %H:%i:%s.%f') AS requested_at,
            other.id AS other_user_id, other.display_name AS other_display_name,
            other.role AS other_role
       FROM link_requests r
       JOIN users other ON other.id = CASE
         WHEN ? = 'traveller' THEN r.caretaker_id ELSE r.traveller_id END
      WHERE (
          (? = 'traveller' AND r.traveller_id = ?)
          OR (? = 'caretaker' AND r.caretaker_id = ?)
        )
        AND r.status = 'pending' AND r.id > ?
      ORDER BY r.id
      LIMIT ?`,
    [role, role, userId, role, userId, afterId, limit],
    connection,
  );
}

async function listActiveLinks(userId, role, afterId, limit, connection) {
  return query(
    `SELECT l.id,
            DATE_FORMAT(l.approved_at, '%Y-%m-%d %H:%i:%s.%f') AS approved_at,
            other.id AS other_user_id, other.display_name AS other_display_name,
            other.role AS other_role
       FROM traveller_caretaker_links l
       JOIN users other ON other.id = CASE
         WHEN ? = 'traveller' THEN l.caretaker_id ELSE l.traveller_id END
      WHERE (
          (? = 'traveller' AND l.traveller_id = ?)
          OR (? = 'caretaker' AND l.caretaker_id = ?)
        )
        AND l.active = TRUE AND l.id > ?
      ORDER BY l.id
      LIMIT ?`,
    [role, role, userId, role, userId, afterId, limit],
    connection,
  );
}

async function findActiveCaretakerContact(
  travellerId,
  caretakerId,
  connection,
) {
  const rows = await query(
    `SELECT caretaker.phone_e164
       FROM traveller_caretaker_links link_record
       JOIN users caretaker ON caretaker.id = link_record.caretaker_id
      WHERE link_record.traveller_id = ?
        AND link_record.caretaker_id = ?
        AND link_record.active = TRUE
        AND caretaker.role = 'caretaker'
        AND caretaker.account_status = 'active'
      LIMIT 1`,
    [travellerId, caretakerId],
    connection,
  );
  return rows[0] ?? null;
}

async function findLinkForParticipantForUpdate(linkId, userId, connection) {
  const rows = await query(
    `SELECT id, traveller_id, caretaker_id, active
       FROM traveller_caretaker_links
      WHERE id = ? AND (traveller_id = ? OR caretaker_id = ?)
      LIMIT 1
      FOR UPDATE`,
    [linkId, userId, userId],
    connection,
  );
  return rows[0] ?? null;
}

async function unlink(linkId, userId, connection) {
  return query(
    `UPDATE traveller_caretaker_links
        SET active = FALSE, unlinked_at = UTC_TIMESTAMP(6),
            unlinked_by_user_id = ?, updated_at = UTC_TIMESTAMP(6)
      WHERE id = ? AND active = TRUE`,
    [userId, linkId],
    connection,
  );
}

async function revokeLinkConsents(linkId, userId, connection) {
  return query(
    `UPDATE journey_sharing_consents
        SET revoked_at = UTC_TIMESTAMP(6), revoked_by_user_id = ?,
            revocation_reason = 'link_unlinked'
      WHERE traveller_caretaker_link_id = ? AND revoked_at IS NULL`,
    [userId, linkId],
    connection,
  );
}

async function cancelPendingPlaceRequestsForLink(linkId, connection) {
  return query(
    `UPDATE place_requests
        SET status = 'cancelled', cancelled_at = UTC_TIMESTAMP(6),
            cancellation_reason = 'link_unlinked', updated_at = UTC_TIMESTAMP(6)
      WHERE traveller_caretaker_link_id = ? AND status = 'pending'`,
    [linkId],
    connection,
  );
}

module.exports = {
  approveRequest,
  cancelPendingPlaceRequestsForLink,
  cancelRequest,
  consumeLinkCode,
  createLink,
  createLinkCode,
  createLinkRequest,
  declineRequest,
  findLinkById,
  findActiveCaretakerContact,
  findLinkCodeForUpdate,
  findLinkForPairForUpdate,
  findLinkForParticipantForUpdate,
  findPendingRequestForPairForUpdate,
  findPreferences,
  findProfile,
  findRequestForDecisionForUpdate,
  listActiveLinks,
  listPendingRequests,
  lockActiveUser,
  reactivateLink,
  revokeLinkConsents,
  revokeUnusedLinkCodes,
  unlink,
  updateDisplayName,
  updatePreferences,
};
