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
      charset: 'utf8mb4',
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
  } catch {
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
