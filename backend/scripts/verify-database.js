const {
  withConnection,
  closePool,
} = require('../src/config/database-pool');

const EXPECTED_DATABASE = 'sarthi';
const EXPECTED_ACCOUNT = 'sarthi_app@127.0.0.1';
const EXPECTED_CHARACTER_SET = 'utf8mb4';
const EXPECTED_COLLATION = 'utf8mb4_0900_ai_ci';

function assertVerification(condition) {
  if (!condition) throw new Error('Database verification failed.');
}

function grantsMatchApprovedModel(rows) {
  const grants = rows.map((row) => Object.values(row)[0]);
  const usagePattern = /^GRANT USAGE ON \*\.\* TO `sarthi_app`@`127\.0\.0\.1`$/;
  const dataPattern = /^GRANT SELECT, INSERT, UPDATE, DELETE ON `sarthi`\.\* TO `sarthi_app`@`127\.0\.0\.1`$/;

  return grants.length === 2 &&
    grants.some((grant) => usagePattern.test(grant)) &&
    grants.some((grant) => dataPattern.test(grant));
}

async function verifyDatabase(options = {}) {
  const useConnection = options.withConnection ?? withConnection;
  const shutDown = options.closePool ?? closePool;
  const write = options.write ?? console.log;
  let verificationPassed = false;
  let shutdownPassed = false;
  let initialConnectionId;

  try {
    await useConnection(async (connection) => {
      const [[connectionCheck]] = await connection.query(
        'SELECT 1 AS connection_test, CONNECTION_ID() AS connection_id',
      );
      assertVerification(connectionCheck?.connection_test === 1);
      assertVerification(Number.isInteger(connectionCheck?.connection_id));
      initialConnectionId = connectionCheck.connection_id;
      write('Connection and SELECT 1: PASS');

      const [[identity]] = await connection.query(
        'SELECT DATABASE() AS database_name, CURRENT_USER() AS current_user_name, VERSION() AS server_version',
      );
      assertVerification(identity?.database_name === EXPECTED_DATABASE);
      assertVerification(identity?.current_user_name === EXPECTED_ACCOUNT);
      assertVerification(typeof identity?.server_version === 'string' && identity.server_version.length > 0);
      write(`Database and restricted account: PASS`);
      write(`MySQL server version: PASS (${identity.server_version})`);

      const [[schema]] = await connection.query(
        `SELECT DEFAULT_CHARACTER_SET_NAME AS character_set_name,
                DEFAULT_COLLATION_NAME AS collation_name
           FROM INFORMATION_SCHEMA.SCHEMATA
          WHERE SCHEMA_NAME = ?`,
        [EXPECTED_DATABASE],
      );
      assertVerification(schema?.character_set_name === EXPECTED_CHARACTER_SET);
      assertVerification(schema?.collation_name === EXPECTED_COLLATION);
      write('Database character set and collation: PASS');

      const [grantRows] = await connection.query('SHOW GRANTS');
      assertVerification(grantsMatchApprovedModel(grantRows));
      write('Restricted runtime privileges: PASS');

      const [[schemaState]] = await connection.query(
        `SELECT COUNT(*) AS table_count
           FROM INFORMATION_SCHEMA.TABLES
          WHERE TABLE_SCHEMA = ?`,
        [EXPECTED_DATABASE],
      );
      assertVerification(Number.isInteger(schemaState?.table_count));
      write(`Schema inspection: PASS (${schemaState.table_count} table(s))`);
    });

    await useConnection(async (connection) => {
      const [[reuseCheck]] = await connection.query(
        'SELECT CONNECTION_ID() AS connection_id',
      );
      assertVerification(reuseCheck?.connection_id === initialConnectionId);
    });
    write('Connection release and pool reuse: PASS');
    verificationPassed = true;
  } catch {
    write('Database verification: FAIL');
  } finally {
    try {
      const closed = await shutDown();
      assertVerification(closed === true);
      write('Pool shutdown: PASS');
      shutdownPassed = true;
    } catch {
      write('Pool shutdown: FAIL');
    }
  }

  return verificationPassed && shutdownPassed;
}

if (require.main === module) {
  verifyDatabase().then((passed) => {
    if (!passed) process.exitCode = 1;
  });
}

module.exports = { verifyDatabase, grantsMatchApprovedModel };
