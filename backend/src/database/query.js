const { withDatabaseConnection } = require('./connection');
const { sanitizeDatabaseError } = require('./database-error');

async function executeOnConnection(connection, sql, parameters) {
  try {
    const [result] = await connection.execute(sql, parameters);
    return result;
  } catch (error) {
    throw sanitizeDatabaseError(error);
  }
}

async function executeQuery(sql, parameters = [], options = {}) {
  if (typeof sql !== 'string' || sql.trim() === '') {
    throw new TypeError('SQL must be a non-empty string.');
  }
  if (!Array.isArray(parameters)) {
    throw new TypeError('SQL parameters must be an array.');
  }

  if (options.connection) {
    return executeOnConnection(options.connection, sql, parameters);
  }

  return withDatabaseConnection((connection) =>
    executeOnConnection(connection, sql, parameters),
  );
}

module.exports = { executeQuery };
