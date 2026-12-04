const fs = require('node:fs');
const path = require('node:path');
const dotenv = require('dotenv');
const mysql = require('mysql2/promise');

const TEST_DATABASE = 'sarthi_auth_test';
const ROOT_DIRECTORY = path.resolve(__dirname, '../..');
const ADMIN_ENV_PATH = path.join(ROOT_DIRECTORY, 'database/.env.admin');
const RUNTIME_ENV_PATH = path.join(ROOT_DIRECTORY, 'backend/.env');
const MIGRATIONS_DIRECTORY = path.join(ROOT_DIRECTORY, 'database/migrations');
const MIGRATIONS = fs.readdirSync(MIGRATIONS_DIRECTORY)
  .filter((name) => /^\d{3}_.+\.sql$/.test(name))
  .sort();

function readEnv(filePath, label) {
  if (!fs.existsSync(filePath)) {
    throw new Error(`Missing ignored ${label} environment file.`);
  }
  return dotenv.parse(fs.readFileSync(filePath));
}

function required(values, name) {
  const value = values[name];
  if (!value || value.startsWith('REPLACE_')) {
    throw new Error(`Missing usable ${name}.`);
  }
  return value;
}

async function main() {
  // This fixed name prevents the setup command from targeting development or
  // production data through an environment-variable mistake.
  if (!TEST_DATABASE.endsWith('_test')) {
    throw new Error('Refusing to recreate a database without the _test suffix.');
  }

  const admin = readEnv(ADMIN_ENV_PATH, 'database/.env.admin');
  const runtime = readEnv(RUNTIME_ENV_PATH, 'backend/.env');
  if (required(runtime, 'DB_USER') !== 'sarthi_app') {
    throw new Error('The auth test database requires the restricted runtime account.');
  }

  const connection = await mysql.createConnection({
    host: required(admin, 'DB_ADMIN_HOST'),
    port: Number(required(admin, 'DB_ADMIN_PORT')),
    user: required(admin, 'DB_ADMIN_USER'),
    password: required(admin, 'DB_ADMIN_PASSWORD'),
    multipleStatements: true,
  });

  try {
    if (process.argv[2] === 'revoke') {
      await connection.query(
        `REVOKE SELECT, INSERT, UPDATE, DELETE ON \`${TEST_DATABASE}\`.* FROM 'sarthi_app'@'127.0.0.1'`,
      );
      process.stdout.write('Authentication test database access revoked.\n');
      return;
    }
    await connection.query(`DROP DATABASE IF EXISTS \`${TEST_DATABASE}\``);
    await connection.query(
      `CREATE DATABASE \`${TEST_DATABASE}\` CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci`,
    );
    await connection.query(
      `GRANT SELECT, INSERT, UPDATE, DELETE ON \`${TEST_DATABASE}\`.* TO 'sarthi_app'@'127.0.0.1'`,
    );
    await connection.changeUser({ database: TEST_DATABASE });
    for (const migration of MIGRATIONS) {
      const sql = fs.readFileSync(path.join(MIGRATIONS_DIRECTORY, migration), 'utf8');
      await connection.query(sql);
    }
  } finally {
    await connection.end();
  }

  process.stdout.write(
    `Isolated authentication test database ready: ${TEST_DATABASE}\n`,
  );
}

main().catch(() => {
  process.stderr.write('Authentication test database setup failed.\n');
  process.exitCode = 1;
});
