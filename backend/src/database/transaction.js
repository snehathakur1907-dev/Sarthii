const { withDatabaseConnection } = require('./connection');
const { DatabaseAccessError, sanitizeDatabaseError } = require('./database-error');

async function withTransaction(operation) {
  if (typeof operation !== 'function') {
    throw new TypeError('Transaction operation must be a function.');
  }

  return withDatabaseConnection(async (connection) => {
    let transactionStarted = false;

    try {
      await connection.beginTransaction();
      transactionStarted = true;
      const result = await operation(connection);
      await connection.commit();
      return result;
    } catch (error) {
      if (transactionStarted) {
        try {
          await connection.rollback();
        } catch {
          throw new DatabaseAccessError(
            'Database transaction rollback failed.',
            'DATABASE_ROLLBACK_FAILED',
          );
        }
      }

      throw sanitizeDatabaseError(
        error,
        'Database transaction failed.',
        'DATABASE_TRANSACTION_FAILED',
      );
    }
  });
}

module.exports = { withTransaction };
