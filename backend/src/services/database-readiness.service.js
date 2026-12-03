const AppError = require('../utils/app-error');

const DEFAULT_READINESS_TIMEOUT_MS = 2000;

function databaseUnavailable() {
  return new AppError(503, 'Database unavailable', 'DATABASE_UNAVAILABLE');
}

function acquireConnection(pool, timeoutMs) {
  let expired = false;
  let timer;

  const acquisition = Promise.resolve(pool.getConnection()).then((connection) => {
    if (expired) {
      connection.release();
      throw databaseUnavailable();
    }
    return connection;
  });

  const timeout = new Promise((_, reject) => {
    timer = setTimeout(() => {
      expired = true;
      reject(databaseUnavailable());
    }, timeoutMs);
  });

  return Promise.race([acquisition, timeout]).finally(() => clearTimeout(timer));
}

async function checkDatabaseReadiness(options = {}) {
  const timeoutMs = options.timeoutMs ?? DEFAULT_READINESS_TIMEOUT_MS;
  let connection;
  const deadline = Date.now() + timeoutMs;

  try {
    const pool = options.pool ?? require('../config/database-pool').getPool();
    connection = await acquireConnection(pool, timeoutMs);
    const remainingMs = deadline - Date.now();
    if (remainingMs <= 0) throw databaseUnavailable();

    const [rows] = await connection.query({
      sql: 'SELECT 1 AS connection_test',
      timeout: remainingMs,
    });
    if (rows[0]?.connection_test !== 1) throw databaseUnavailable();
  } catch {
    throw databaseUnavailable();
  } finally {
    if (connection) connection.release();
  }
}

module.exports = { checkDatabaseReadiness, DEFAULT_READINESS_TIMEOUT_MS };
