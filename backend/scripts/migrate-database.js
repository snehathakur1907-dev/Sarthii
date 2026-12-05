const crypto = require('node:crypto');
const fs = require('node:fs');
const path = require('node:path');
const dotenv = require('dotenv');
const mysql = require('mysql2/promise');

const TARGET_DATABASE = 'sarthi';
const EXPECTED_CHARACTER_SET = 'utf8mb4';
const EXPECTED_COLLATION = 'utf8mb4_0900_ai_ci';
const MIGRATION_TABLE = '_schema_migrations';
const MIGRATION_LOCK = 'sarthi_schema_migrations';
const DATABASE_DIRECTORY = path.resolve(__dirname, '../../database');
const ADMIN_ENV_PATH = path.join(DATABASE_DIRECTORY, '.env.admin');
const MIGRATIONS_DIRECTORY = path.join(DATABASE_DIRECTORY, 'migrations');
const EXPECTED_MIGRATIONS = [
  ['001', '001_create_users.sql', 'users', 'create'],
  ['002', '002_create_user_preferences.sql', 'user_preferences', 'create'],
  ['003', '003_create_link_codes.sql', 'link_codes', 'create'],
  ['004', '004_create_link_requests.sql', 'link_requests', 'create'],
  ['005', '005_create_traveller_caretaker_links.sql', 'traveller_caretaker_links', 'create'],
  ['006', '006_create_places.sql', 'places', 'create'],
  ['007', '007_create_routes.sql', 'routes', 'create'],
  ['008', '008_create_route_steps.sql', 'route_steps', 'create'],
  ['009', '009_create_journeys.sql', 'journeys', 'create'],
  ['010', '010_create_journey_events.sql', 'journey_events', 'create'],
  ['011', '011_create_journey_sharing_consents.sql', 'journey_sharing_consents', 'create'],
  ['012', '012_create_alerts.sql', 'alerts', 'create'],
  ['013', '013_create_alert_recipients.sql', 'alert_recipients', 'create'],
  ['014', '014_separate_user_activation.sql', 'users', 'alter'],
  ['015', '015_create_auth_refresh_sessions.sql', 'auth_refresh_sessions', 'create'],
  ['016', '016_require_refresh_session_created_at.sql', 'auth_refresh_sessions', 'alter'],
  ['017', '017_create_place_requests.sql', 'place_requests', 'create'],
  ['018', '018_create_journey_locations.sql', 'journey_locations', 'create'],
  ['019', '019_enable_standalone_idempotent_alerts.sql', 'alerts', 'alter'],
  ['020', '020_finalize_alert_recipient_contact_access.sql', 'alert_recipients', 'alter'],
  ['021', '021_enhance_navigation_configuration.sql', 'places', 'alter'],
  ['022', '022_enhance_route_configuration.sql', 'routes', 'alter'],
  ['023', '023_add_journey_navigation_mode.sql', 'journeys', 'alter'],
  ['024', '024_create_journey_simulation_locations.sql', 'journey_simulation_locations', 'create'],
  ['025', '025_add_map_route_origins.sql', 'places', 'alter'],
  ['026', '026_create_password_reset_requests.sql', 'password_reset_requests', 'create'],
];
const DEFERRED_TABLES = new Set([
  'verification_tokens',
]);

function sha256(value) {
  return crypto.createHash('sha256').update(value).digest('hex');
}

function normalizeCreateTable(createSql) {
  return createSql
    .replace(/\r\n/g, '\n')
    .replace(/\sAUTO_INCREMENT=\d+/gi, '')
    .trim();
}

function loadAdminConfig() {
  if (!fs.existsSync(ADMIN_ENV_PATH)) {
    throw new Error('Missing ignored database/.env.admin migration credentials.');
  }

  const values = dotenv.parse(fs.readFileSync(ADMIN_ENV_PATH));
  const required = [
    'DB_ADMIN_HOST',
    'DB_ADMIN_PORT',
    'DB_ADMIN_USER',
    'DB_ADMIN_PASSWORD',
  ];

  for (const key of required) {
    if (!values[key] || values[key].startsWith('REPLACE_')) {
      throw new Error(`Missing usable ${key} in database/.env.admin.`);
    }
  }

  const port = Number(values.DB_ADMIN_PORT);
  if (!Number.isInteger(port) || port < 1 || port > 65535) {
    throw new Error('DB_ADMIN_PORT in database/.env.admin is invalid.');
  }

  const sslMode = values.DB_ADMIN_SSL_MODE || 'disabled';
  if (!['disabled', 'required', 'verify_ca', 'verify_identity'].includes(sslMode)) {
    throw new Error('DB_ADMIN_SSL_MODE in database/.env.admin is invalid.');
  }
  const encodedCa = values.DB_ADMIN_SSL_CA_BASE64;
  if (['verify_ca', 'verify_identity'].includes(sslMode) && !encodedCa) {
    throw new Error('Verified remote migrations require DB_ADMIN_SSL_CA_BASE64.');
  }
  let ssl;
  if (sslMode !== 'disabled') {
    const ca = encodedCa ? Buffer.from(encodedCa, 'base64').toString('utf8') : null;
    if (encodedCa && !ca.includes('-----BEGIN CERTIFICATE-----')) {
      throw new Error('DB_ADMIN_SSL_CA_BASE64 must contain a base64-encoded PEM certificate.');
    }
    ssl = {
      rejectUnauthorized: ['verify_ca', 'verify_identity'].includes(sslMode),
      ...(ca ? { ca } : {}),
      ...(sslMode === 'verify_ca'
        ? { checkServerIdentity: () => undefined }
        : {}),
    };
  }

  const runtimeUser = values.DB_RUNTIME_USER || 'sarthi_app';
  const runtimeHost = values.DB_RUNTIME_HOST || '127.0.0.1';
  if (!/^[A-Za-z0-9_]+$/.test(runtimeUser) || !/^[A-Za-z0-9_.:%-]+$/.test(runtimeHost)) {
    throw new Error('DB_RUNTIME_USER or DB_RUNTIME_HOST in database/.env.admin is invalid.');
  }

  return {
    host: values.DB_ADMIN_HOST,
    port,
    user: values.DB_ADMIN_USER,
    password: values.DB_ADMIN_PASSWORD,
    connectTimeout: 5000,
    ...(ssl ? { ssl } : {}),
    runtimeUser,
    runtimeHost,
  };
}

function readMigrations() {
  const expectedNames = EXPECTED_MIGRATIONS.map(([, name]) => name);
  const actualNames = fs.readdirSync(MIGRATIONS_DIRECTORY)
    .filter((name) => name.endsWith('.sql'))
    .sort();

  if (JSON.stringify(actualNames) !== JSON.stringify(expectedNames)) {
    throw new Error('Migration files do not match the approved order.');
  }

  return EXPECTED_MIGRATIONS.map(([version, name, tableName, kind]) => {
    const sql = fs.readFileSync(path.join(MIGRATIONS_DIRECTORY, name), 'utf8').trim();
    const createMatches = [...sql.matchAll(/\bCREATE\s+TABLE\s+`?([a-z0-9_]+)`?/gi)];

    if (
      kind === 'create' &&
      (createMatches.length !== 1 || createMatches[0][1] !== tableName)
    ) {
      throw new Error(`${name} must create exactly the approved ${tableName} table.`);
    }
    if (kind === 'alter' && createMatches.length !== 0) {
      throw new Error(`${name} must not create a table.`);
    }
    if (!sql.endsWith(';')) {
      throw new Error(`${name} must end with a statement terminator.`);
    }
    for (const deferredTable of DEFERRED_TABLES) {
      if (new RegExp(`\\b${deferredTable}\\b`, 'i').test(sql)) {
        throw new Error(`${name} references deferred table ${deferredTable}.`);
      }
    }

    return {
      version,
      name,
      tableName,
      kind,
      sql,
      checksum: sha256(`${sql}\n`),
    };
  });
}

function splitStatements(sql) {
  return sql
    .split(';')
    .map((statement) => statement.trim())
    .filter(Boolean);
}

async function connectToTarget(adminConfig) {
  const {
    runtimeUser: _runtimeUser,
    runtimeHost: _runtimeHost,
    ...connectionConfig
  } = adminConfig;
  const connection = await mysql.createConnection(connectionConfig);
  const [schemas] = await connection.execute(
    `SELECT SCHEMA_NAME, DEFAULT_CHARACTER_SET_NAME, DEFAULT_COLLATION_NAME
       FROM INFORMATION_SCHEMA.SCHEMATA
      WHERE SCHEMA_NAME = ?`,
    [TARGET_DATABASE],
  );

  if (schemas.length !== 1) {
    await connection.end();
    throw new Error('Target database sarthi is missing or ambiguous.');
  }
  const schema = schemas[0];
  if (
    schema.DEFAULT_CHARACTER_SET_NAME !== EXPECTED_CHARACTER_SET ||
    schema.DEFAULT_COLLATION_NAME !== EXPECTED_COLLATION
  ) {
    await connection.end();
    throw new Error('Target database encoding does not match the approved schema.');
  }

  await connection.changeUser({ database: TARGET_DATABASE });
  return connection;
}

async function listTables(connection) {
  const [rows] = await connection.execute(
    `SELECT TABLE_NAME
       FROM INFORMATION_SCHEMA.TABLES
      WHERE TABLE_SCHEMA = ?
      ORDER BY TABLE_NAME`,
    [TARGET_DATABASE],
  );
  return rows.map((row) => row.TABLE_NAME);
}

async function migrationTableExists(connection) {
  const [rows] = await connection.execute(
    `SELECT 1 AS found
       FROM INFORMATION_SCHEMA.TABLES
      WHERE TABLE_SCHEMA = ? AND TABLE_NAME = ?`,
    [TARGET_DATABASE, MIGRATION_TABLE],
  );
  return rows.length === 1;
}

async function assertMigrationTableShape(connection) {
  const [rows] = await connection.execute(
    `SELECT COLUMN_NAME, COLUMN_TYPE, IS_NULLABLE
       FROM INFORMATION_SCHEMA.COLUMNS
      WHERE TABLE_SCHEMA = ? AND TABLE_NAME = ?
      ORDER BY ORDINAL_POSITION`,
    [TARGET_DATABASE, MIGRATION_TABLE],
  );
  const actual = rows.map((row) => [
    row.COLUMN_NAME,
    row.COLUMN_TYPE.toLowerCase(),
    row.IS_NULLABLE,
  ]);
  const expected = [
    ['version', 'char(3)', 'NO'],
    ['name', 'varchar(128)', 'NO'],
    ['table_name', 'varchar(64)', 'NO'],
    ['checksum', 'char(64)', 'NO'],
    ['schema_checksum', 'char(64)', 'NO'],
    ['execution_ms', 'int unsigned', 'NO'],
    ['applied_at', 'datetime(6)', 'NO'],
  ];
  if (JSON.stringify(actual) !== JSON.stringify(expected)) {
    throw new Error('Migration tracking table has an unexpected structure.');
  }
}

async function readAppliedMigrations(connection, hasMigrationTable) {
  if (!hasMigrationTable) return [];
  await assertMigrationTableShape(connection);
  const [rows] = await connection.query(
    `SELECT version, name, table_name, checksum, schema_checksum, execution_ms,
            applied_at
       FROM ${mysql.escapeId(MIGRATION_TABLE)}
      ORDER BY version`,
  );
  return rows;
}

async function showCreateTable(connection, tableName) {
  const [rows] = await connection.query(
    `SHOW CREATE TABLE ${mysql.escapeId(tableName)}`,
  );
  return Object.values(rows[0])[1];
}

async function inspectState(connection, migrations, options = {}) {
  const tables = await listTables(connection);
  const hasMigrationTable = tables.includes(MIGRATION_TABLE);

  if (!hasMigrationTable && tables.length > 0) {
    throw new Error(
      `Found tables without ${MIGRATION_TABLE}: ${tables.join(', ')}.`,
    );
  }

  const appliedRows = await readAppliedMigrations(connection, hasMigrationTable);
  const migrationsByVersion = new Map(migrations.map((item) => [item.version, item]));
  const appliedByVersion = new Map();

  for (const row of appliedRows) {
    const migration = migrationsByVersion.get(row.version);
    if (!migration) {
      throw new Error(`Unknown migration record ${row.version}.`);
    }
    if (appliedByVersion.has(row.version)) {
      throw new Error(`Duplicate migration record ${row.version}.`);
    }
    if (row.name !== migration.name || row.table_name !== migration.tableName) {
      throw new Error(`Migration record ${row.version} does not match its file.`);
    }
    if (row.checksum !== migration.checksum) {
      throw new Error(`Applied migration ${row.version} checksum does not match.`);
    }
    appliedByVersion.set(row.version, row);
  }

  const allowedTables = new Set([
    MIGRATION_TABLE,
    ...migrations.map((item) => item.tableName),
  ]);
  const unexpectedTables = tables.filter((table) => !allowedTables.has(table));
  if (unexpectedTables.length > 0) {
    throw new Error(`Unexpected tables found: ${unexpectedTables.join(', ')}.`);
  }

  const latestAppliedByTable = new Map();
  for (const migration of migrations) {
    if (appliedByVersion.has(migration.version)) {
      latestAppliedByTable.set(migration.tableName, migration);
    }
  }

  for (const migration of migrations) {
    const record = appliedByVersion.get(migration.version);
    const tableExists = tables.includes(migration.tableName);
    if (record && !tableExists) {
      throw new Error(`Applied migration ${migration.version} is missing its table.`);
    }
    if (!record && tableExists && migration.kind === 'create') {
      throw new Error(
        `Table ${migration.tableName} exists without migration ${migration.version}.`,
      );
    }
    if (record && latestAppliedByTable.get(migration.tableName) === migration) {
      const liveCreate = normalizeCreateTable(
        await showCreateTable(connection, migration.tableName),
      );
      const hasPendingAlter = migrations.some(
        (item) =>
          item.kind === 'alter' &&
          item.tableName === migration.tableName &&
          !appliedByVersion.has(item.version),
      );
      if (
        sha256(liveCreate) !== record.schema_checksum &&
        !(options.allowPendingAlterDrift && hasPendingAlter)
      ) {
        throw new Error(`Schema drift detected for ${migration.tableName}.`);
      }
    }
  }

  return { tables, hasMigrationTable, appliedByVersion };
}

async function printStatus(connection, migrations, state) {
  const [[identity]] = await connection.query(
    'SELECT DATABASE() AS database_name, CURRENT_USER() AS authenticated_account',
  );
  console.log(`Target database: ${identity.database_name}`);
  console.log(`Migration account: ${identity.authenticated_account}`);
  console.log(`Tracking table: ${state.hasMigrationTable ? 'present' : 'absent'}`);
  for (const migration of migrations) {
    const status = state.appliedByVersion.has(migration.version) ? 'applied' : 'pending';
    console.log(`${migration.version} ${migration.tableName}: ${status}`);
  }
}

async function createMigrationTable(connection) {
  await connection.query(`
    CREATE TABLE ${mysql.escapeId(MIGRATION_TABLE)} (
      version CHAR(3) NOT NULL,
      name VARCHAR(128) NOT NULL,
      table_name VARCHAR(64) NOT NULL,
      checksum CHAR(64) NOT NULL,
      schema_checksum CHAR(64) NOT NULL,
      execution_ms INT UNSIGNED NOT NULL,
      applied_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
      PRIMARY KEY (version),
      CONSTRAINT uq_schema_migrations_name UNIQUE (name),
      CONSTRAINT uq_schema_migrations_table UNIQUE (table_name)
    ) ENGINE = InnoDB
      DEFAULT CHARACTER SET = utf8mb4
      COLLATE = utf8mb4_0900_ai_ci
  `);
}

async function reportActualState(connection) {
  const tables = await listTables(connection);
  console.error(`Actual tables after failure: ${tables.join(', ') || '(none)'}`);
  if (tables.includes(MIGRATION_TABLE)) {
    const [rows] = await connection.query(
      `SELECT version, table_name FROM ${mysql.escapeId(MIGRATION_TABLE)} ORDER BY version`,
    );
    console.error(
      `Recorded migrations after failure: ${rows.map((row) => row.version).join(', ') || '(none)'}`,
    );
  }
  console.error(
    'MySQL DDL uses implicit commits; no automatic multi-table rollback was attempted.',
  );
}

async function applyMigrations(connection, migrations) {
  const [[lock]] = await connection.execute(
    'SELECT GET_LOCK(?, 10) AS acquired',
    [MIGRATION_LOCK],
  );
  if (lock.acquired !== 1) throw new Error('Could not acquire the migration lock.');

  try {
    let state = await inspectState(connection, migrations, {
      allowPendingAlterDrift: true,
    });
    if (!state.hasMigrationTable) {
      console.log(`Creating ${MIGRATION_TABLE}.`);
      await createMigrationTable(connection);
      state = await inspectState(connection, migrations, {
        allowPendingAlterDrift: true,
      });
    }

    console.log(
      'Applying forward-only migrations; MySQL DDL is not wrapped in an atomic multi-table transaction.',
    );
    for (const migration of migrations) {
      if (state.appliedByVersion.has(migration.version)) continue;

      console.log(`Applying ${migration.name}.`);
      const startedAt = process.hrtime.bigint();
      try {
        for (const statement of splitStatements(migration.sql)) {
          await connection.query(statement);
        }
        const liveCreate = normalizeCreateTable(
          await showCreateTable(connection, migration.tableName),
        );
        const elapsedMs = Number((process.hrtime.bigint() - startedAt) / 1000000n);
        await connection.execute(
          `INSERT INTO ${mysql.escapeId(MIGRATION_TABLE)}
             (version, name, table_name, checksum, schema_checksum, execution_ms)
           VALUES (?, ?, ?, ?, ?, ?)`,
          [
            migration.version,
            migration.name,
            migration.tableName,
            migration.checksum,
            sha256(liveCreate),
            elapsedMs,
          ],
        );
      } catch (error) {
        await reportActualState(connection);
        throw new Error(
          `Migration ${migration.version} failed (${error.code || 'SQL_ERROR'}): ${error.message}`,
        );
      }
      state = await inspectState(connection, migrations, {
        allowPendingAlterDrift: true,
      });
    }

    await inspectState(connection, migrations);
    console.log('All approved migrations are applied.');
  } finally {
    await connection.execute('SELECT RELEASE_LOCK(?) AS released', [MIGRATION_LOCK]);
  }
}

async function verifySchema(connection, migrations, adminConfig) {
  const state = await inspectState(connection, migrations);
  const pending = migrations.filter(
    (migration) => !state.appliedByVersion.has(migration.version),
  );
  if (pending.length > 0) {
    throw new Error(`Pending migrations remain: ${pending.map((item) => item.version).join(', ')}.`);
  }

  const expectedTables = new Set([
    MIGRATION_TABLE,
    ...migrations.map((migration) => migration.tableName),
  ]);
  if (
    state.tables.length !== expectedTables.size ||
    state.tables.some((table) => !expectedTables.has(table))
  ) {
    throw new Error('The target database table inventory is not exact.');
  }

  const tableNames = [...new Set(migrations.map((migration) => migration.tableName))];
  const placeholders = tableNames.map(() => '?').join(', ');
  const [[structure]] = await connection.execute(
    `SELECT
       (SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS
         WHERE TABLE_SCHEMA = ? AND TABLE_NAME IN (${placeholders})) AS column_count,
       (SELECT COUNT(DISTINCT CONCAT(TABLE_NAME, ':', INDEX_NAME))
          FROM INFORMATION_SCHEMA.STATISTICS
         WHERE TABLE_SCHEMA = ? AND TABLE_NAME IN (${placeholders})) AS index_count,
       (SELECT COUNT(*) FROM INFORMATION_SCHEMA.REFERENTIAL_CONSTRAINTS
         WHERE CONSTRAINT_SCHEMA = ? AND TABLE_NAME IN (${placeholders})) AS foreign_key_count,
       (SELECT COUNT(*) FROM INFORMATION_SCHEMA.TABLE_CONSTRAINTS
         WHERE CONSTRAINT_SCHEMA = ? AND TABLE_NAME IN (${placeholders})
           AND CONSTRAINT_TYPE = 'CHECK') AS check_count`,
    [
      TARGET_DATABASE,
      ...tableNames,
      TARGET_DATABASE,
      ...tableNames,
      TARGET_DATABASE,
      ...tableNames,
      TARGET_DATABASE,
      ...tableNames,
    ],
  );

  const expectedPrivileges = ['DELETE', 'INSERT', 'SELECT', 'UPDATE'];
  const runtimeGrantee = `'${adminConfig.runtimeUser}'@'${adminConfig.runtimeHost}'`;
  const [schemaPrivileges] = await connection.execute(
    `SELECT PRIVILEGE_TYPE, IS_GRANTABLE
       FROM INFORMATION_SCHEMA.SCHEMA_PRIVILEGES
      WHERE GRANTEE = ? AND TABLE_SCHEMA = ?
      ORDER BY PRIVILEGE_TYPE`,
    [runtimeGrantee, TARGET_DATABASE],
  );
  const actualPrivileges = schemaPrivileges.map((row) => row.PRIVILEGE_TYPE);
  if (
    JSON.stringify(actualPrivileges) !== JSON.stringify(expectedPrivileges) ||
    schemaPrivileges.some((row) => row.IS_GRANTABLE !== 'NO')
  ) {
    throw new Error('Restricted runtime schema privileges changed unexpectedly.');
  }
  const [globalPrivileges] = await connection.execute(
    `SELECT PRIVILEGE_TYPE, IS_GRANTABLE
       FROM INFORMATION_SCHEMA.USER_PRIVILEGES
      WHERE GRANTEE = ?`,
    [runtimeGrantee],
  );
  const hasOnlyNonGrantableUsage =
    globalPrivileges.length === 0 ||
    (
      globalPrivileges.length === 1 &&
      globalPrivileges[0].PRIVILEGE_TYPE === 'USAGE' &&
      globalPrivileges[0].IS_GRANTABLE === 'NO'
    );
  if (!hasOnlyNonGrantableUsage) {
    throw new Error('Restricted runtime account has unexpected global privileges.');
  }

  console.log(`Tracked application tables: PASS (${tableNames.length})`);
  console.log(`Migration records and file checksums: PASS (${migrations.length})`);
  console.log('Live schema checksums: PASS');
  console.log(`Columns present: PASS (${structure.column_count})`);
  console.log(`Indexes present: PASS (${structure.index_count})`);
  console.log(`Foreign keys present: PASS (${structure.foreign_key_count})`);
  console.log(`Check constraints present: PASS (${structure.check_count})`);
  console.log('Restricted runtime privileges: PASS');
}

async function main() {
  const command = process.argv[2] || 'status';
  if (!['status', 'apply', 'verify'].includes(command)) {
    throw new Error('Usage: migrate-database.js <status|apply|verify>');
  }

  const migrations = readMigrations();
  const adminConfig = loadAdminConfig();
  const connection = await connectToTarget(adminConfig);
  try {
    if (command === 'status') {
      const state = await inspectState(connection, migrations, {
        allowPendingAlterDrift: true,
      });
      await printStatus(connection, migrations, state);
    } else if (command === 'apply') {
      await applyMigrations(connection, migrations);
      const state = await inspectState(connection, migrations);
      await printStatus(connection, migrations, state);
    } else {
      await verifySchema(connection, migrations, adminConfig);
    }
  } finally {
    await connection.end();
  }
}

main().catch((error) => {
  console.error(`Migration command failed: ${error.message}`);
  process.exitCode = 1;
});
