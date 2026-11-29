const mysql = require('mysql2/promise');
const env = require('../config/env');

let pool;

/**
 * Returns the shared MySQL connection pool, creating it on first use.
 * Nothing connects to MySQL until a query is actually run.
 */
function getPool() {
  if (!pool) {
    pool = mysql.createPool({
      host: env.db.host,
      port: env.db.port,
      database: env.db.name,
      user: env.db.user,
      password: env.db.password,
      connectionLimit: env.db.connectionLimit,
      charset: 'utf8mb4',
    });
  }
  return pool;
}

async function closePool() {
  if (pool) {
    await pool.end();
    pool = undefined;
  }
}

module.exports = { getPool, closePool };
