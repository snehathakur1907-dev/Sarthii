const { withConnection } = require('../config/database-pool');
const { DatabaseAccessError, sanitizeDatabaseError } = require('./database-error');

async function withDatabaseConnection(operation) {
  if (typeof operation !== 'function') {
    throw new TypeError('Database connection operation must be a function.');
  }

  try {
    return await withConnection(operation);
  } catch (error) {
    if (error instanceof DatabaseAccessError) {
      throw error;
    }

    if (
      error?.message === 'Database connection acquisition failed.' ||
      error?.message === 'Database pool initialization failed.'
    ) {
      throw new DatabaseAccessError(
        'Database connection unavailable.',
        'DATABASE_CONNECTION_UNAVAILABLE',
      );
    }

    throw sanitizeDatabaseError(
      error,
      'Database connection operation failed.',
      'DATABASE_CONNECTION_FAILED',
    );
  }
}

module.exports = { withDatabaseConnection };
