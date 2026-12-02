const { withDatabaseConnection } = require('./connection');
const { DatabaseAccessError } = require('./database-error');
const { executeQuery } = require('./query');
const { withTransaction } = require('./transaction');

module.exports = {
  DatabaseAccessError,
  executeQuery,
  withDatabaseConnection,
  withTransaction,
};
