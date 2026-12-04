const fs = require('fs');
const path = require('path');

require('../src/config/load-env');

const { loadDatabaseConfig } = require('../src/config/database');
const { closePool } = require('../src/config/database-pool');
const { executeQuery, withTransaction } = require('../src/database');

const mode = process.argv[2] ?? 'apply';
const rootDirectory = path.resolve(__dirname, '../..');
const fixturePath = path.join(
  rootDirectory,
  'database/seeds/001_demo_workflows.json',
);
const migrationsDirectory = path.join(rootDirectory, 'database/migrations');
const routeVerificationSource =
  'Fictional demonstration route; not verified live transport information.';
const activatedAt = '2026-11-27 07:30:00.000000';

class SeedDataError extends Error {
  constructor(message, code = 'SEED_DATA_CONFLICT') {
    super(message);
    this.name = 'SeedDataError';
    this.code = code;
  }
}

function readFixture() {
  return JSON.parse(fs.readFileSync(fixturePath, 'utf8'));
}

function expectedMigrations() {
  return fs
    .readdirSync(migrationsDirectory)
    .filter((name) => /^\d{3}_[a-z0-9_]+\.sql$/.test(name))
    .sort()
    .map((name) => ({ version: Number(name.slice(0, 3)), name }));
}

function createCounts() {
  return Object.fromEntries(
    [
      'users',
      'user_preferences',
      'link_codes',
      'link_requests',
      'traveller_caretaker_links',
      'places',
      'routes',
      'route_steps',
    ].map((table) => [table, { inserted: 0, existing: 0 }]),
  );
}

function normalize(value) {
  if (Buffer.isBuffer(value)) {
    return value.toString('hex');
  }
  if (typeof value === 'bigint') {
    return value.toString();
  }
  if (value === null || value === undefined) {
    return value;
  }
  return String(value);
}

function assertFields(row, expected, label) {
  for (const [field, expectedValue] of Object.entries(expected)) {
    if (normalize(row[field]) !== normalize(expectedValue)) {
      throw new SeedDataError(`${label} conflicts with existing ${field}.`);
    }
  }
}

async function selectSingle(connection, sql, parameters, label) {
  const rows = await executeQuery(sql, parameters, { connection });
  if (rows.length > 1) {
    throw new SeedDataError(`${label} has duplicate stable-key records.`);
  }
  return rows[0] ?? null;
}

async function insertOrVerify({
  connection,
  mode,
  counts,
  table,
  label,
  selectSql,
  selectParameters,
  expected,
  insertSql,
  insertParameters,
}) {
  const existing = await selectSingle(
    connection,
    selectSql,
    selectParameters,
    label,
  );

  if (existing) {
    assertFields(existing, expected, label);
    counts[table].existing += 1;
    return existing.id ?? null;
  }

  if (mode === 'verify') {
    throw new SeedDataError(`${label} is missing.`, 'SEED_DATA_MISSING');
  }

  const result = await executeQuery(insertSql, insertParameters, { connection });
  counts[table].inserted += 1;
  return result.insertId ?? null;
}

async function verifyMigrationState(connection) {
  const config = loadDatabaseConfig();
  if (config.database !== 'sarthi' || config.user !== 'sarthi_app') {
    throw new SeedDataError(
      'Seed runner requires the sarthi database and restricted sarthi_app account.',
      'SEED_RUNTIME_ACCOUNT_REQUIRED',
    );
  }

  const [identity] = await executeQuery(
    'SELECT DATABASE() AS database_name, CURRENT_USER() AS authenticated_account',
    [],
    { connection },
  );
  if (
    identity.database_name !== 'sarthi' ||
    identity.authenticated_account !== 'sarthi_app@127.0.0.1'
  ) {
    throw new SeedDataError(
      'Connected database identity is not the restricted Sarthi runtime account.',
      'SEED_RUNTIME_IDENTITY_MISMATCH',
    );
  }

  const expected = expectedMigrations();
  const rows = await executeQuery(
    'SELECT version, name FROM _schema_migrations ORDER BY version',
    [],
    { connection },
  );

  if (rows.length !== expected.length) {
    throw new SeedDataError(
      'The complete approved migration ledger is required before seeding.',
      'SEED_MIGRATIONS_INCOMPLETE',
    );
  }

  expected.forEach((migration, index) => {
    if (
      Number(rows[index].version) !== migration.version ||
      rows[index].name !== migration.name
    ) {
      throw new SeedDataError(
        'The migration ledger does not match the approved migration files.',
        'SEED_MIGRATION_MISMATCH',
      );
    }
  });
}

async function seedUsers(connection, fixture, mode, counts, ids) {
  for (const user of fixture.users) {
    const label = `fixture user ${user.key}`;
    const id = await insertOrVerify({
      connection,
      mode,
      counts,
      table: 'users',
      label,
      selectSql: `
        SELECT id, role, display_name, email, phone_e164, password_hash,
          account_status,
          DATE_FORMAT(activated_at, '%Y-%m-%d %H:%i:%s.%f') AS activated_at,
          DATE_FORMAT(verified_at, '%Y-%m-%d %H:%i:%s.%f') AS verified_at
        FROM users
        WHERE email = ?`,
      selectParameters: [user.email],
      expected: {
        role: user.role,
        display_name: user.display_name,
        email: user.email,
        phone_e164: null,
        password_hash: user.password_hash,
        account_status: 'active',
        activated_at: activatedAt,
        verified_at: null,
      },
      insertSql: `
        INSERT INTO users
          (role, display_name, email, phone_e164, password_hash,
           account_status, activated_at, verified_at)
        VALUES (?, ?, ?, NULL, ?, 'active', ?, NULL)`,
      insertParameters: [
        user.role,
        user.display_name,
        user.email,
        user.password_hash,
        activatedAt,
      ],
    });
    ids.users[user.key] = id;

    await insertOrVerify({
      connection,
      mode,
      counts,
      table: 'user_preferences',
      label: `preferences for ${user.key}`,
      selectSql: `
        SELECT user_id AS id, locale, large_text_enabled,
          audio_guidance_enabled, sms_updates_enabled
        FROM user_preferences
        WHERE user_id = ?`,
      selectParameters: [id],
      expected: {
        locale: user.locale,
        large_text_enabled: Number(user.large_text_enabled),
        audio_guidance_enabled: Number(user.audio_guidance_enabled),
        sms_updates_enabled: Number(user.sms_updates_enabled),
      },
      insertSql: `
        INSERT INTO user_preferences
          (user_id, locale, large_text_enabled, audio_guidance_enabled,
           sms_updates_enabled)
        VALUES (?, ?, ?, ?, ?)`,
      insertParameters: [
        id,
        user.locale,
        user.large_text_enabled,
        user.audio_guidance_enabled,
        user.sms_updates_enabled,
      ],
    });
  }
}

async function seedLinks(connection, fixture, mode, counts, ids) {
  for (const link of fixture.approved_links) {
    const travellerId = ids.users[link.traveller];
    const caretakerId = ids.users[link.caretaker];
    const hash = Buffer.from(link.code_hash_hex, 'hex');
    const codeId = await insertOrVerify({
      connection,
      mode,
      counts,
      table: 'link_codes',
      label: `link code ${link.key}`,
      selectSql: `
        SELECT id, traveller_id, HEX(code_hash) AS code_hash_hex,
          DATE_FORMAT(expires_at, '%Y-%m-%d %H:%i:%s.%f') AS expires_at,
          DATE_FORMAT(consumed_at, '%Y-%m-%d %H:%i:%s.%f') AS consumed_at,
          revoked_at,
          DATE_FORMAT(created_at, '%Y-%m-%d %H:%i:%s.%f') AS created_at
        FROM link_codes
        WHERE code_hash = ?`,
      selectParameters: [hash],
      expected: {
        traveller_id: travellerId,
        code_hash_hex: link.code_hash_hex.toUpperCase(),
        expires_at: link.expires_at,
        consumed_at: link.approved_at,
        revoked_at: null,
        created_at: link.created_at,
      },
      insertSql: `
        INSERT INTO link_codes
          (traveller_id, code_hash, expires_at, consumed_at, revoked_at, created_at)
        VALUES (?, ?, ?, ?, NULL, ?)`,
      insertParameters: [
        travellerId,
        hash,
        link.expires_at,
        link.approved_at,
        link.created_at,
      ],
    });
    ids.linkCodes[link.key] = codeId;

    const requestId = await insertOrVerify({
      connection,
      mode,
      counts,
      table: 'link_requests',
      label: `approved link request ${link.key}`,
      selectSql: `
        SELECT id, link_code_id, traveller_id, caretaker_id, status,
          DATE_FORMAT(requested_at, '%Y-%m-%d %H:%i:%s.%f') AS requested_at,
          DATE_FORMAT(decided_at, '%Y-%m-%d %H:%i:%s.%f') AS decided_at,
          decision_by_traveller_id, cancelled_at
        FROM link_requests
        WHERE link_code_id = ?`,
      selectParameters: [codeId],
      expected: {
        link_code_id: codeId,
        traveller_id: travellerId,
        caretaker_id: caretakerId,
        status: 'approved',
        requested_at: link.requested_at,
        decided_at: link.approved_at,
        decision_by_traveller_id: travellerId,
        cancelled_at: null,
      },
      insertSql: `
        INSERT INTO link_requests
          (link_code_id, traveller_id, caretaker_id, status, requested_at,
           decided_at, decision_by_traveller_id, cancelled_at)
        VALUES (?, ?, ?, 'approved', ?, ?, ?, NULL)`,
      insertParameters: [
        codeId,
        travellerId,
        caretakerId,
        link.requested_at,
        link.approved_at,
        travellerId,
      ],
    });
    ids.linkRequests[link.key] = requestId;

    const relationshipId = await insertOrVerify({
      connection,
      mode,
      counts,
      table: 'traveller_caretaker_links',
      label: `active account link ${link.key}`,
      selectSql: `
        SELECT id, traveller_id, caretaker_id, latest_approved_request_id,
          active,
          DATE_FORMAT(approved_at, '%Y-%m-%d %H:%i:%s.%f') AS approved_at,
          unlinked_at, unlinked_by_user_id
        FROM traveller_caretaker_links
        WHERE traveller_id = ? AND caretaker_id = ?`,
      selectParameters: [travellerId, caretakerId],
      expected: {
        traveller_id: travellerId,
        caretaker_id: caretakerId,
        latest_approved_request_id: requestId,
        active: 1,
        approved_at: link.approved_at,
        unlinked_at: null,
        unlinked_by_user_id: null,
      },
      insertSql: `
        INSERT INTO traveller_caretaker_links
          (traveller_id, caretaker_id, latest_approved_request_id, active,
           approved_at, unlinked_at, unlinked_by_user_id)
        VALUES (?, ?, ?, TRUE, ?, NULL, NULL)`,
      insertParameters: [travellerId, caretakerId, requestId, link.approved_at],
    });
    ids.links[link.key] = relationshipId;
  }
}

async function seedPlaces(connection, fixture, mode, counts, ids) {
  for (const place of fixture.places) {
    const travellerId = ids.users[place.traveller];
    const creatorId = ids.users[place.created_by];
    const id = await insertOrVerify({
      connection,
      mode,
      counts,
      table: 'places',
      label: `place ${place.key}`,
      selectSql: `
        SELECT id, traveller_id, name, address, latitude, longitude, image_ref,
          created_by_user_id, updated_by_user_id, active
        FROM places
        WHERE traveller_id = ? AND name = ?`,
      selectParameters: [travellerId, place.name],
      expected: {
        traveller_id: travellerId,
        name: place.name,
        address: 'Fictional demonstration location',
        latitude: null,
        longitude: null,
        image_ref: null,
        created_by_user_id: creatorId,
        updated_by_user_id: creatorId,
        active: 1,
      },
      insertSql: `
        INSERT INTO places
          (traveller_id, name, address, latitude, longitude, image_ref,
           created_by_user_id, updated_by_user_id, active)
        VALUES (?, ?, 'Fictional demonstration location', NULL, NULL, NULL,
          ?, ?, TRUE)`,
      insertParameters: [travellerId, place.name, creatorId, creatorId],
    });
    ids.places[place.key] = id;
  }
}

async function seedRoutes(connection, fixture, mode, counts, ids) {
  for (const route of fixture.routes) {
    const travellerId = ids.users[route.traveller];
    const originId = ids.places[route.origin];
    const destinationId = ids.places[route.destination];
    const creatorId = ids.users[route.created_by];
    const routeId = await insertOrVerify({
      connection,
      mode,
      counts,
      table: 'routes',
      label: `route ${route.key}`,
      selectSql: `
        SELECT id, traveller_id, origin_place_id, destination_place_id,
          route_type, display_name, estimated_minutes, transport_summary,
          version, verification_status, verification_source, verified_at,
          created_by_user_id, active
        FROM routes
        WHERE traveller_id = ? AND origin_place_id = ?
          AND destination_place_id = ? AND route_type = ? AND version = 1`,
      selectParameters: [
        travellerId,
        originId,
        destinationId,
        route.route_type,
      ],
      expected: {
        traveller_id: travellerId,
        origin_place_id: originId,
        destination_place_id: destinationId,
        route_type: route.route_type,
        display_name: route.display_name,
        estimated_minutes: route.estimated_minutes,
        transport_summary: route.transport_summary,
        version: 1,
        verification_status: 'draft',
        verification_source: routeVerificationSource,
        verified_at: null,
        created_by_user_id: creatorId,
        active: 0,
      },
      insertSql: `
        INSERT INTO routes
          (traveller_id, origin_place_id, destination_place_id, route_type,
           display_name, estimated_minutes, transport_summary, version,
           verification_status, verification_source, verified_at,
           created_by_user_id, active)
        VALUES (?, ?, ?, ?, ?, ?, ?, 1, 'draft', ?, NULL, ?, FALSE)`,
      insertParameters: [
        travellerId,
        originId,
        destinationId,
        route.route_type,
        route.display_name,
        route.estimated_minutes,
        route.transport_summary,
        routeVerificationSource,
        creatorId,
      ],
    });
    ids.routes[route.key] = routeId;

    for (const [index, step] of route.steps.entries()) {
      const [stepType, instructionEn, instructionNe, landmarkName] = step;
      await insertOrVerify({
        connection,
        mode,
        counts,
        table: 'route_steps',
        label: `route step ${route.key}:${index + 1}`,
        selectSql: `
          SELECT id, route_id, sequence_no, step_type, instruction_en,
            instruction_ne, landmark_name, latitude, longitude, image_ref,
            audio_ref
          FROM route_steps
          WHERE route_id = ? AND sequence_no = ?`,
        selectParameters: [routeId, index + 1],
        expected: {
          route_id: routeId,
          sequence_no: index + 1,
          step_type: stepType,
          instruction_en: instructionEn,
          instruction_ne: instructionNe,
          landmark_name: landmarkName,
          latitude: null,
          longitude: null,
          image_ref: null,
          audio_ref: null,
        },
        insertSql: `
          INSERT INTO route_steps
            (route_id, sequence_no, step_type, instruction_en, instruction_ne,
             landmark_name, latitude, longitude, image_ref, audio_ref)
          VALUES (?, ?, ?, ?, ?, ?, NULL, NULL, NULL, NULL)`,
        insertParameters: [
          routeId,
          index + 1,
          stepType,
          instructionEn,
          instructionNe,
          landmarkName,
        ],
      });
    }
  }
}

async function processFixture(connection, fixture, selectedMode) {
  const counts = createCounts();
  const ids = {
    users: {},
    linkCodes: {},
    linkRequests: {},
    links: {},
    places: {},
    routes: {},
  };

  await verifyMigrationState(connection);
  await seedUsers(connection, fixture, selectedMode, counts, ids);
  await seedLinks(connection, fixture, selectedMode, counts, ids);
  await seedPlaces(connection, fixture, selectedMode, counts, ids);
  await seedRoutes(connection, fixture, selectedMode, counts, ids);
  return counts;
}

function printCounts(counts) {
  console.log('Seed record summary:');
  for (const [table, count] of Object.entries(counts)) {
    console.log(
      `- ${table}: inserted ${count.inserted}, existing ${count.existing}`,
    );
  }
  const inserted = Object.values(counts).reduce(
    (total, count) => total + count.inserted,
    0,
  );
  const existing = Object.values(counts).reduce(
    (total, count) => total + count.existing,
    0,
  );
  console.log(`- total: inserted ${inserted}, existing ${existing}`);
}

async function main() {
  if (!['apply', 'verify'].includes(mode)) {
    throw new SeedDataError(
      'Use seed mode apply or verify.',
      'SEED_MODE_INVALID',
    );
  }
  if ((process.env.NODE_ENV ?? 'development') !== 'development') {
    throw new SeedDataError(
      'Demonstration seeding is disabled outside development.',
      'SEED_ENVIRONMENT_BLOCKED',
    );
  }

  const fixture = readFixture();
  const counts = await withTransaction((connection) =>
    processFixture(connection, fixture, mode),
  );
  printCounts(counts);
  console.log(
    mode === 'apply'
      ? 'Development demonstration seed: PASS'
      : 'Development demonstration seed verification: PASS',
  );
}

main()
  .catch((error) => {
    const safeCode = error?.code ?? 'SEED_FAILED';
    const safeMessage =
      error instanceof SeedDataError || error?.name === 'DatabaseAccessError'
        ? error.message
        : 'Development demonstration seed failed.';
    console.error(`${safeCode}: ${safeMessage}`);
    process.exitCode = 1;
  })
  .finally(async () => {
    try {
      await closePool();
    } catch {
      console.error('DATABASE_POOL_CLOSE_FAILED: Database pool shutdown failed.');
      process.exitCode = 1;
    }
  });
