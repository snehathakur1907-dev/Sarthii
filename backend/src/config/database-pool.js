const mysql = require('mysql2/promise');
const { loadDatabaseConfig } = require('./database');

let pool;

function getPool() {
  if (pool) return pool;

  const config = loadDatabaseConfig();
  try {
    pool = mysql.createPool({
      host: config.host,
      port: config.port,
      database: config.database,
      user: config.user,
      password: config.password,
      waitForConnections: true,
      connectionLimit: config.connectionLimit,
      queueLimit: 0,
      connectTimeout: config.connectTimeout,
      ...(config.tls ? {
        ssl: {
          rejectUnauthorized: config.tls.rejectUnauthorized,
          ...(config.tls.ca ? { ca: config.tls.ca } : {}),
          ...(config.tls.mode === 'verify_ca'
            ? { checkServerIdentity: () => undefined }
            : {}),
        },
      } : {}),
      charset: 'utf8mb4',
      // All schema timestamps are written with UTC_TIMESTAMP. Without an
      // explicit driver timezone mysql2 interprets DATETIME values as the
      // Node host's local time and shifts them again during ISO serialization.
      timezone: 'Z',
    });
  } catch {
    throw new Error('Database pool initialization failed.');
  }
  return pool;
}

async function withConnection(operation) {
  if (typeof operation !== 'function') {
    throw new TypeError('A database operation function is required.');
  }

  let connection;
  try {
    connection = await getPool().getConnection();
    // MySQL's CURRENT_TIMESTAMP follows the server/session timezone. The
    // driver `timezone` option only controls JavaScript date conversion, so
    // explicitly keep every borrowed session on UTC as the schema expects.
    await connection.query("SET time_zone = '+00:00'");
  } catch {
    connection?.release();
    throw new Error('Database connection acquisition failed.');
  }

  try {
    return await operation(connection);
  } finally {
    connection.release();
  }
}

async function closePool() {
  if (!pool) return false;

  const currentPool = pool;
  pool = undefined;
  try {
    await currentPool.end();
  } catch {
    throw new Error('Database pool shutdown failed.');
  }
  return true;
}

module.exports = { getPool, withConnection, closePool };
