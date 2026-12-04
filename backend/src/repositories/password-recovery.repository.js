const { executeQuery } = require('../database');

function query(sql, parameters, connection) {
  return executeQuery(sql, parameters, { connection });
}

async function findActiveUserByEmail(role, email, connection) {
  const rows = await query(
    `SELECT id, role, display_name, email
       FROM users
      WHERE role = ? AND email = ? AND account_status = 'active'
      LIMIT 1`,
    [role, email],
    connection,
  );
  return rows[0] ?? null;
}

async function lockRecentRequests(identifierHash, ipHash, connection) {
  return query(
    `SELECT id, user_id, identifier_hash, ip_hash, email_status, created_at,
            invalidated_at
       FROM password_reset_requests
      WHERE (identifier_hash = ? OR ip_hash = ?)
        AND created_at >= UTC_TIMESTAMP(6) - INTERVAL 1 DAY
        AND created_at <= UTC_TIMESTAMP(6) + INTERVAL 1 MINUTE
      ORDER BY id
      FOR UPDATE`,
    [identifierHash, ipHash],
    connection,
  );
}

async function lockDailyEmailRequests(connection) {
  return query(
    `SELECT id
       FROM password_reset_requests
      WHERE email_status IN ('pending', 'accepted')
        AND created_at >= UTC_DATE()
        AND created_at < UTC_DATE() + INTERVAL 1 DAY
      ORDER BY id
      FOR UPDATE`,
    [],
    connection,
  );
}

async function createRequest(input, connection) {
  const result = await query(
    `INSERT INTO password_reset_requests
       (user_id, role, identifier_hash, ip_hash, otp_hash, otp_expires_at,
        email_status)
     VALUES (?, ?, ?, ?, ?, ?, ?)`,
    [
      input.userId,
      input.role,
      input.identifierHash,
      input.ipHash,
      input.otpHash,
      input.otpExpiresAt,
      input.emailStatus,
    ],
    connection,
  );
  return result.insertId;
}

async function invalidateOpenRequests(identifierHash, connection) {
  await query(
    `UPDATE password_reset_requests
        SET invalidated_at = UTC_TIMESTAMP(6), otp_hash = NULL,
            reset_token_hash = NULL
      WHERE identifier_hash = ? AND invalidated_at IS NULL
        AND consumed_at IS NULL`,
    [identifierHash],
    connection,
  );
}

async function markEmailOutcome(id, status, providerId, connection) {
  await query(
    `UPDATE password_reset_requests
        SET email_status = ?, email_provider_id = ?,
            invalidated_at = IF(? = 'failed', UTC_TIMESTAMP(6), invalidated_at),
            otp_hash = IF(? = 'failed', NULL, otp_hash)
      WHERE id = ? AND email_status = 'pending'`,
    [status, providerId, status, status, id],
    connection,
  );
}

async function findLatestForVerification(identifierHash, role, connection) {
  const rows = await query(
    `SELECT *
       FROM password_reset_requests
      WHERE identifier_hash = ? AND role = ?
      ORDER BY id DESC
      LIMIT 1
      FOR UPDATE`,
    [identifierHash, role],
    connection,
  );
  return rows[0] ?? null;
}

async function incrementAttempts(id, invalidate, connection) {
  await query(
    `UPDATE password_reset_requests
        SET verification_attempts = verification_attempts + 1,
            invalidated_at = IF(?, UTC_TIMESTAMP(6), invalidated_at),
            otp_hash = IF(?, NULL, otp_hash)
      WHERE id = ?`,
    [invalidate, invalidate, id],
    connection,
  );
}

async function authorizeReset(id, tokenHash, expiresAt, connection) {
  await query(
    `UPDATE password_reset_requests
        SET verified_at = UTC_TIMESTAMP(6), otp_hash = NULL,
            reset_token_hash = ?, reset_token_expires_at = ?
      WHERE id = ?`,
    [tokenHash, expiresAt, id],
    connection,
  );
}

async function findByResetTokenForUpdate(tokenHash, connection) {
  const rows = await query(
    `SELECT r.*, u.account_status
       FROM password_reset_requests r
       JOIN users u ON u.id = r.user_id
      WHERE r.reset_token_hash = ?
      LIMIT 1
      FOR UPDATE`,
    [tokenHash],
    connection,
  );
  return rows[0] ?? null;
}

async function updatePassword(userId, passwordHash, connection) {
  await query('UPDATE users SET password_hash = ? WHERE id = ?', [passwordHash, userId], connection);
}

async function consumeRequest(id, connection) {
  await query(
    `UPDATE password_reset_requests
        SET consumed_at = UTC_TIMESTAMP(6), reset_token_hash = NULL
      WHERE id = ?`,
    [id],
    connection,
  );
}

async function invalidateUserRequests(userId, consumedId, connection) {
  await query(
    `UPDATE password_reset_requests
        SET invalidated_at = COALESCE(invalidated_at, UTC_TIMESTAMP(6)),
            otp_hash = NULL, reset_token_hash = NULL
      WHERE user_id = ? AND id <> ? AND consumed_at IS NULL`,
    [userId, consumedId],
    connection,
  );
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

module.exports = {
  authorizeReset,
  consumeRequest,
  createRequest,
  findActiveUserByEmail,
  findByResetTokenForUpdate,
  findLatestForVerification,
  incrementAttempts,
  invalidateOpenRequests,
  invalidateUserRequests,
  lockRecentRequests,
  lockDailyEmailRequests,
  markEmailOutcome,
  revokeAllUserSessions,
  updatePassword,
};
