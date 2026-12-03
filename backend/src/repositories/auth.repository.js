const { executeQuery } = require('../database');

function query(sql, parameters, connection) {
  return executeQuery(sql, parameters, { connection });
}

async function findIdentifierConflicts(email, mobile, connection) {
  return query(
    `SELECT id
       FROM users
      WHERE (? IS NOT NULL AND email = ?)
         OR (? IS NOT NULL AND phone_e164 = ?)
      LIMIT 2
      FOR UPDATE`,
    [email, email, mobile, mobile],
    connection,
  );
}

async function createUser(input, passwordHash, connection) {
  const result = await query(
    `INSERT INTO users
       (role, display_name, email, phone_e164, password_hash, account_status,
        activated_at, verified_at)
     VALUES (?, ?, ?, ?, ?, 'active', UTC_TIMESTAMP(6), NULL)`,
    [input.role, input.displayName, input.email, input.mobile, passwordHash],
    connection,
  );
  return result.insertId;
}

async function createDefaultPreferences(userId, connection) {
  await query(
    `INSERT INTO user_preferences
       (user_id, locale, large_text_enabled, audio_guidance_enabled,
        sms_updates_enabled)
     VALUES (?, 'en', FALSE, TRUE, FALSE)`,
    [userId],
    connection,
  );
}

async function findUserByLogin(identifierType, identifier, connection) {
  const column = identifierType === 'email' ? 'email' : 'phone_e164';
  const rows = await query(
    `SELECT id, role, display_name, email, phone_e164, password_hash,
            account_status,
            DATE_FORMAT(activated_at, '%Y-%m-%d %H:%i:%s.%f') AS activated_at,
            DATE_FORMAT(verified_at, '%Y-%m-%d %H:%i:%s.%f') AS verified_at
       FROM users
      WHERE ${column} = ?
      LIMIT 1`,
    [identifier],
    connection,
  );
  return rows[0] ?? null;
}

async function lockActiveUser(userId, connection) {
  const rows = await query(
    `SELECT id, role, display_name, email, phone_e164, account_status,
            DATE_FORMAT(activated_at, '%Y-%m-%d %H:%i:%s.%f') AS activated_at,
            DATE_FORMAT(verified_at, '%Y-%m-%d %H:%i:%s.%f') AS verified_at
       FROM users
      WHERE id = ?
      LIMIT 1
      FOR UPDATE`,
    [userId],
    connection,
  );
  return rows[0] ?? null;
}

async function listActiveSessionsForUpdate(userId, connection) {
  return query(
    `SELECT id, token_family_id, created_at
       FROM auth_refresh_sessions
      WHERE user_id = ?
        AND revoked_at IS NULL
        AND expires_at > UTC_TIMESTAMP(6)
      ORDER BY created_at, id
      FOR UPDATE`,
    [userId],
    connection,
  );
}

async function revokeTokenFamily(tokenFamilyId, connection) {
  await query(
    `UPDATE auth_refresh_sessions
        SET revoked_at = COALESCE(revoked_at, UTC_TIMESTAMP(6))
      WHERE token_family_id = ?`,
    [tokenFamilyId],
    connection,
  );
}

async function createRefreshSession(input, connection) {
  const result = await query(
    `INSERT INTO auth_refresh_sessions
       (user_id, token_family_id, token_hash, device_label, expires_at, created_at)
     VALUES (?, ?, ?, ?, ?, UTC_TIMESTAMP(6))`,
    [
      input.userId,
      input.tokenFamilyId,
      input.tokenHash,
      input.deviceLabel,
      input.expiresAt,
    ],
    connection,
  );
  return result.insertId;
}

async function findRefreshSessionForUpdate(tokenHash, connection) {
  const rows = await query(
    `SELECT s.id, s.user_id, s.token_family_id, s.device_label, s.revoked_at,
            (s.expires_at <= UTC_TIMESTAMP(6)) AS expired,
            DATE_FORMAT(s.expires_at, '%Y-%m-%d %H:%i:%s.%f') AS expires_at,
            u.role, u.display_name, u.email, u.phone_e164, u.account_status,
            DATE_FORMAT(u.activated_at, '%Y-%m-%d %H:%i:%s.%f') AS activated_at,
            DATE_FORMAT(u.verified_at, '%Y-%m-%d %H:%i:%s.%f') AS verified_at
       FROM auth_refresh_sessions s
       JOIN users u ON u.id = s.user_id
      WHERE s.token_hash = ?
      LIMIT 1
      FOR UPDATE`,
    [tokenHash],
    connection,
  );
  return rows[0] ?? null;
}

async function markSessionRotated(sessionId, connection) {
  await query(
    `UPDATE auth_refresh_sessions
        SET revoked_at = UTC_TIMESTAMP(6), last_used_at = UTC_TIMESTAMP(6)
      WHERE id = ? AND revoked_at IS NULL`,
    [sessionId],
    connection,
  );
}

async function findActiveSessionUser(sessionId, userId, connection) {
  const rows = await query(
    `SELECT s.id AS session_id, s.token_family_id, u.id AS user_id, u.role,
            u.display_name, u.email, u.phone_e164, u.account_status,
            DATE_FORMAT(u.activated_at, '%Y-%m-%d %H:%i:%s.%f') AS activated_at,
            DATE_FORMAT(u.verified_at, '%Y-%m-%d %H:%i:%s.%f') AS verified_at
       FROM auth_refresh_sessions s
       JOIN users u ON u.id = s.user_id
      WHERE s.id = ?
        AND s.user_id = ?
        AND s.revoked_at IS NULL
        AND s.expires_at > UTC_TIMESTAMP(6)
        AND u.account_status = 'active'
      LIMIT 1`,
    [sessionId, userId],
    connection,
  );
  return rows[0] ?? null;
}

async function findSessionFamilyForUpdate(sessionId, userId, connection) {
  const rows = await query(
    `SELECT token_family_id
       FROM auth_refresh_sessions
      WHERE id = ? AND user_id = ?
      LIMIT 1
      FOR UPDATE`,
    [sessionId, userId],
    connection,
  );
  return rows[0] ?? null;
}

async function revokeAllUserSessions(userId, connection) {
  await query(
    `UPDATE auth_refresh_sessions
        SET revoked_at = COALESCE(revoked_at, UTC_TIMESTAMP(6))
      WHERE user_id = ?`,
    [userId],
    connection,
  );
}

async function findPublicUser(userId, connection) {
  const rows = await query(
    `SELECT id, role, display_name, email, phone_e164, account_status,
            DATE_FORMAT(activated_at, '%Y-%m-%d %H:%i:%s.%f') AS activated_at,
            DATE_FORMAT(verified_at, '%Y-%m-%d %H:%i:%s.%f') AS verified_at
       FROM users
      WHERE id = ?
      LIMIT 1`,
    [userId],
    connection,
  );
  return rows[0] ?? null;
}

module.exports = {
  createDefaultPreferences,
  createRefreshSession,
  createUser,
  findActiveSessionUser,
  findIdentifierConflicts,
  findPublicUser,
  findRefreshSessionForUpdate,
  findSessionFamilyForUpdate,
  findUserByLogin,
  listActiveSessionsForUpdate,
  lockActiveUser,
  markSessionRotated,
  revokeAllUserSessions,
  revokeTokenFamily,
};
