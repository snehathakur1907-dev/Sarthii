class DatabaseAccessError extends Error {
  constructor(message = 'Database operation failed.', code = 'DATABASE_OPERATION_FAILED') {
    super(message);
    this.name = 'DatabaseAccessError';
    this.code = code;
  }
}

function isDatabaseDriverError(error) {
  return Boolean(
    error &&
      (typeof error.sqlState === 'string' ||
        Number.isInteger(error.errno) ||
        (typeof error.code === 'string' &&
          (error.code.startsWith('ER_') || error.code.startsWith('PROTOCOL_')))),
  );
}

function sanitizeDatabaseError(
  error,
  message = 'Database operation failed.',
  code = 'DATABASE_OPERATION_FAILED',
) {
  if (error instanceof DatabaseAccessError) {
    return error;
  }

  if (error?.code === 'ER_DUP_ENTRY') {
    return new DatabaseAccessError('Database conflict.', 'DATABASE_CONFLICT');
  }

  return isDatabaseDriverError(error) ? new DatabaseAccessError(message, code) : error;
}

module.exports = { DatabaseAccessError, isDatabaseDriverError, sanitizeDatabaseError };
