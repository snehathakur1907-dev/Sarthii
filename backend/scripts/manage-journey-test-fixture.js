#!/usr/bin/env node

require('../src/config/load-env');

const crypto = require('node:crypto');
const fs = require('node:fs');
const path = require('node:path');
const request = require('supertest');
const app = require('../src/app');
const { loadDatabaseConfig } = require('../src/config/database');
const { closePool } = require('../src/config/database-pool');
const { executeQuery, withTransaction } = require('../src/database');
const authRepository = require('../src/repositories/auth.repository');
const {
  generateRefreshToken,
  generateTokenFamilyId,
  hashRefreshToken,
  signAccessToken,
} = require('../src/services/token.service');

const fixturePath = path.resolve(
  __dirname,
  '../../database/fixtures/phase_8_3_journey.json',
);
const fixture = JSON.parse(fs.readFileSync(fixturePath, 'utf8'));

class FixtureError extends Error {}

function usage() {
  return 'Usage: npm run fixture:journey -- <setup|verify|cleanup> --traveller-id <id>';
}

function parseArguments(argv) {
  const command = argv[0];
  const flagIndex = argv.indexOf('--traveller-id');
  const travellerId = flagIndex >= 0 ? argv[flagIndex + 1] : undefined;
  if (!['setup', 'verify', 'cleanup'].includes(command) ||
      typeof travellerId !== 'string' || !/^[1-9]\d*$/.test(travellerId)) {
    throw new FixtureError(usage());
  }
  return { command, travellerId };
}

function assertDevelopmentDatabase() {
  const config = loadDatabaseConfig();
  if (process.env.NODE_ENV !== 'development') {
    throw new FixtureError('NODE_ENV must be development for this fixture.');
  }
  if (config.database !== 'sarthi' || config.user !== 'sarthi_app') {
    throw new FixtureError(
      'The fixture only permits the local sarthi database through sarthi_app.',
    );
  }
}

async function assertDatabaseIdentity(connection) {
  const rows = await executeQuery(
    'SELECT DATABASE() AS database_name, CURRENT_USER() AS database_user',
    [],
    { connection },
  );
  if (rows[0]?.database_name !== 'sarthi' ||
      !String(rows[0]?.database_user ?? '').startsWith('sarthi_app@')) {
    throw new FixtureError(
      'Connected database identity is not the approved local target.',
    );
  }
}

async function lockTarget(connection, travellerId) {
  const travellers = await executeQuery(
    `SELECT id, role, account_status
       FROM users
      WHERE id = ?
      LIMIT 1
      FOR UPDATE`,
    [travellerId],
    { connection },
  );
  const traveller = travellers[0];
  if (!traveller || traveller.role !== 'traveller' ||
      traveller.account_status !== 'active') {
    throw new FixtureError(
      'Traveller ID must identify an existing active traveller.',
    );
  }
  const links = await executeQuery(
    `SELECT id, caretaker_id
       FROM traveller_caretaker_links
      WHERE traveller_id = ? AND active = TRUE
      ORDER BY id
      LIMIT 1
      FOR UPDATE`,
    [travellerId],
    { connection },
  );
  if (!links[0]) {
    throw new FixtureError('Traveller must already have an active caretaker link.');
  }
  return links[0];
}

async function findActiveFixture(connection, travellerId, lock = false) {
  const rows = await executeQuery(
    `SELECT r.id AS route_id, r.origin_place_id, r.destination_place_id,
            origin.address AS origin_address,
            destination.address AS destination_address
       FROM routes r
       JOIN places origin ON origin.id = r.origin_place_id
       JOIN places destination ON destination.id = r.destination_place_id
      WHERE r.traveller_id = ?
        AND r.display_name = ?
        AND r.verification_source = ?
        AND r.active = TRUE
        AND r.verification_status = 'verified'
        AND origin.active = TRUE
        AND destination.active = TRUE
      ORDER BY r.id DESC
      LIMIT 1${lock ? ' FOR UPDATE' : ''}`,
    [travellerId, fixture.route.displayName, fixture.provenance],
    { connection },
  );
  return rows[0] ?? null;
}

async function findOrCreateOrigin(connection, travellerId) {
  const homes = await executeQuery(
    `SELECT id
       FROM places
      WHERE traveller_id = ? AND active = TRUE AND LOWER(TRIM(name)) = 'home'
      ORDER BY id`,
    [travellerId],
    { connection },
  );
  if (homes.length > 1) {
    throw new FixtureError(
      'Multiple active home places exist; resolve the ambiguity first.',
    );
  }
  if (homes[0]) return { id: homes[0].id, created: false };

  const result = await executeQuery(
    `INSERT INTO places
       (traveller_id, name, address, latitude, longitude, image_ref,
        created_by_user_id, updated_by_user_id, active, created_at, updated_at)
     VALUES (?, ?, ?, ?, ?, NULL, ?, ?, TRUE, UTC_TIMESTAMP(6), UTC_TIMESTAMP(6))`,
    [
      travellerId,
      fixture.origin.name,
      fixture.origin.address,
      fixture.origin.latitude,
      fixture.origin.longitude,
      travellerId,
      travellerId,
    ],
    { connection },
  );
  return { id: result.insertId, created: true };
}

async function setup(travellerId) {
  return withTransaction(async (connection) => {
    await assertDatabaseIdentity(connection);
    const link = await lockTarget(connection, travellerId);
    const existing = await findActiveFixture(connection, travellerId, true);
    if (existing) {
      return { ...existing, caretaker_id: link.caretaker_id, reused: true };
    }

    const origin = await findOrCreateOrigin(connection, travellerId);
    const destination = await executeQuery(
      `INSERT INTO places
         (traveller_id, name, address, latitude, longitude, image_ref,
          created_by_user_id, updated_by_user_id, active, created_at, updated_at)
       VALUES (?, ?, ?, ?, ?, NULL, ?, ?, TRUE, UTC_TIMESTAMP(6), UTC_TIMESTAMP(6))`,
      [
        travellerId,
        fixture.destination.name,
        fixture.destination.address,
        fixture.destination.latitude,
        fixture.destination.longitude,
        travellerId,
        travellerId,
      ],
      { connection },
    );
    const route = await executeQuery(
      `INSERT INTO routes
         (traveller_id, origin_place_id, destination_place_id, route_type,
          display_name, estimated_minutes, transport_summary, version,
          verification_status, verification_source, verified_at,
          created_by_user_id, active, created_at, updated_at)
       VALUES (?, ?, ?, ?, ?, ?, ?, 1, 'verified', ?, UTC_TIMESTAMP(6), ?, TRUE,
               UTC_TIMESTAMP(6), UTC_TIMESTAMP(6))`,
      [
        travellerId,
        origin.id,
        destination.insertId,
        fixture.route.routeType,
        fixture.route.displayName,
        fixture.route.estimatedMinutes,
        fixture.route.transportSummary,
        fixture.provenance,
        travellerId,
      ],
      { connection },
    );
    for (const step of fixture.steps) {
      await executeQuery(
        `INSERT INTO route_steps
           (route_id, sequence_no, step_type, instruction_en, instruction_ne,
            landmark_name, latitude, longitude, image_ref, audio_ref,
            created_at, updated_at)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, NULL, NULL, UTC_TIMESTAMP(6),
                 UTC_TIMESTAMP(6))`,
        [
          route.insertId,
          step.sequence,
          step.stepType,
          step.instructionEn,
          step.instructionNe,
          step.landmarkName,
          step.latitude,
          step.longitude,
        ],
        { connection },
      );
    }
    return {
      route_id: route.insertId,
      origin_place_id: origin.id,
      destination_place_id: destination.insertId,
      caretaker_id: link.caretaker_id,
      reused: false,
    };
  });
}

async function createSession(userId, role) {
  const refreshToken = generateRefreshToken();
  return withTransaction(async (connection) => {
    const sessionId = await authRepository.createRefreshSession({
      userId,
      tokenFamilyId: generateTokenFamilyId(),
      tokenHash: hashRefreshToken(refreshToken),
      deviceLabel: `${fixture.fixtureKey}_verification`,
      expiresAt: new Date(Date.now() + 10 * 60 * 1000),
    }, connection);
    return {
      sessionId,
      accessToken: signAccessToken({ userId, role, sessionId }),
    };
  });
}

function assertResponse(response, status, label) {
  if (response.status !== status || response.body?.success !== true) {
    throw new FixtureError(
      `${label} failed (${response.status}): ${response.body?.code ?? response.text}`,
    );
  }
}

async function removeVerificationState(sessionIds, journeyId) {
  await withTransaction(async (connection) => {
    if (journeyId) {
      await executeQuery(
        'DELETE FROM journey_locations WHERE journey_id = ?',
        [journeyId],
        { connection },
      );
      await executeQuery(
        'DELETE FROM journey_sharing_consents WHERE journey_id = ?',
        [journeyId],
        { connection },
      );
      await executeQuery(
        'DELETE FROM journey_events WHERE journey_id = ?',
        [journeyId],
        { connection },
      );
      await executeQuery(
        'DELETE FROM journeys WHERE id = ?',
        [journeyId],
        { connection },
      );
    }
    for (const sessionId of sessionIds) {
      await executeQuery(
        'DELETE FROM auth_refresh_sessions WHERE id = ? AND device_label = ?',
        [sessionId, `${fixture.fixtureKey}_verification`],
        { connection },
      );
    }
  });
}

async function verify(travellerId) {
  const target = await withTransaction(async (connection) => {
    await assertDatabaseIdentity(connection);
    const link = await lockTarget(connection, travellerId);
    const activeJourney = await executeQuery(
      `SELECT id FROM journeys
        WHERE traveller_id = ? AND status IN ('active', 'paused') LIMIT 1`,
      [travellerId],
      { connection },
    );
    if (activeJourney[0]) {
      throw new FixtureError('End the existing active journey before fixture verification.');
    }
    const route = await findActiveFixture(connection, travellerId, true);
    if (!route) throw new FixtureError('Fixture is not set up for this traveller.');
    return { ...route, caretaker_id: link.caretaker_id };
  });

  const sessions = [];
  let journeyId;
  try {
    const travellerSession = await createSession(travellerId, 'traveller');
    sessions.push(travellerSession.sessionId);
    const caretakerSession = await createSession(target.caretaker_id, 'caretaker');
    sessions.push(caretakerSession.sessionId);
    const travellerAuth = `Bearer ${travellerSession.accessToken}`;
    const caretakerAuth = `Bearer ${caretakerSession.accessToken}`;

    const travellerRoutes = await request(app)
      .get('/api/routes')
      .set('Authorization', travellerAuth)
      .query({
        originPlaceId: target.origin_place_id,
        destinationPlaceId: target.destination_place_id,
      });
    assertResponse(travellerRoutes, 200, 'Traveller route discovery');
    if (!travellerRoutes.body.items?.some(
      (item) => item.id === String(target.route_id),
    )) {
      throw new FixtureError('Traveller route discovery omitted the fixture route.');
    }

    const routeDetails = await request(app)
      .get(`/api/routes/${target.route_id}`)
      .set('Authorization', travellerAuth);
    assertResponse(routeDetails, 200, 'Route details');
    if (routeDetails.body.route?.steps?.length !== fixture.steps.length) {
      throw new FixtureError('Route details did not return all bilingual steps.');
    }
    const instructionsMatch = routeDetails.body.route.steps.every((step, index) =>
      step.instructionEn === fixture.steps[index].instructionEn &&
      step.instructionNe === fixture.steps[index].instructionNe,
    );
    if (!instructionsMatch) {
      throw new FixtureError('Route details changed a fixture instruction.');
    }

    const caretakerRoutes = await request(app)
      .get('/api/routes')
      .set('Authorization', caretakerAuth)
      .query({
        travellerId,
        originPlaceId: target.origin_place_id,
        destinationPlaceId: target.destination_place_id,
      });
    assertResponse(caretakerRoutes, 200, 'Caretaker route discovery');
    if (!caretakerRoutes.body.items?.some(
      (item) => item.id === String(target.route_id),
    )) {
      throw new FixtureError('Caretaker route discovery omitted the fixture route.');
    }

    const started = await request(app)
      .post('/api/journeys')
      .set('Authorization', travellerAuth)
      .send({
        routeId: String(target.route_id),
        shareProgress: true,
        idempotencyKey: crypto.randomUUID(),
      });
    assertResponse(started, 201, 'Journey initiation');
    journeyId = started.body.journey?.id;
    if (!journeyId) throw new FixtureError('Journey initiation returned no journey ID.');

    const caretakerCurrent = await request(app)
      .get('/api/journeys/current')
      .set('Authorization', caretakerAuth)
      .query({ travellerId });
    assertResponse(caretakerCurrent, 200, 'Caretaker current journey');
    if (caretakerCurrent.body.journey?.id !== journeyId) {
      throw new FixtureError('Caretaker could not read the shared fixture journey.');
    }

    const ended = await request(app)
      .post(`/api/journeys/${journeyId}/events`)
      .set('Authorization', travellerAuth)
      .send({ eventType: 'ended', idempotencyKey: crypto.randomUUID() });
    assertResponse(ended, 200, 'Journey ending');

    return {
      routeId: String(target.route_id),
      journeyId,
      travellerRouteDiscovery: 'passed',
      caretakerRouteDiscovery: 'passed',
      bilingualStepCount: fixture.steps.length,
      journeyInitiation: 'passed',
      caretakerJourneyVisibility: 'passed',
    };
  } finally {
    await removeVerificationState(sessions, journeyId);
  }
}

async function cleanup(travellerId) {
  return withTransaction(async (connection) => {
    await assertDatabaseIdentity(connection);
    await lockTarget(connection, travellerId);
    const route = await findActiveFixture(connection, travellerId, true);
    if (!route) return { cleaned: false };
    const activeJourney = await executeQuery(
      `SELECT id FROM journeys
        WHERE route_id = ? AND status IN ('active', 'paused') LIMIT 1`,
      [route.route_id],
      { connection },
    );
    if (activeJourney[0]) {
      throw new FixtureError('End the active fixture journey before cleanup.');
    }
    await executeQuery(
      `UPDATE routes
          SET active = FALSE, verification_status = 'retired',
              updated_at = UTC_TIMESTAMP(6)
        WHERE id = ?`,
      [route.route_id],
      { connection },
    );
    const fixturePlaceIds = [];
    if (String(route.origin_address ?? '').startsWith(fixture.marker)) {
      fixturePlaceIds.push(route.origin_place_id);
    }
    if (String(route.destination_address ?? '').startsWith(fixture.marker)) {
      fixturePlaceIds.push(route.destination_place_id);
    }
    for (const placeId of fixturePlaceIds) {
      await executeQuery(
        `UPDATE places
            SET active = FALSE, updated_by_user_id = ?, updated_at = UTC_TIMESTAMP(6)
          WHERE id = ? AND traveller_id = ?`,
        [travellerId, placeId, travellerId],
        { connection },
      );
    }
    return {
      cleaned: true,
      routeId: String(route.route_id),
      deactivatedFixturePlaces: fixturePlaceIds.length,
    };
  });
}

function printResult(command, travellerId, result) {
  const output = { command, travellerId: String(travellerId), ...result };
  process.stdout.write(`${JSON.stringify(output, null, 2)}\n`);
}

async function main() {
  const { command, travellerId } = parseArguments(process.argv.slice(2));
  assertDevelopmentDatabase();
  if (command === 'setup') {
    printResult(command, travellerId, await setup(travellerId));
  }
  if (command === 'verify') {
    printResult(command, travellerId, await verify(travellerId));
  }
  if (command === 'cleanup') {
    printResult(command, travellerId, await cleanup(travellerId));
  }
}

main()
  .catch((error) => {
    const message = error instanceof FixtureError
      ? error.message
      : 'Fixture operation failed.';
    process.stderr.write(`${message}\n`);
    process.exitCode = 1;
  })
  .finally(async () => {
    try {
      await closePool();
    } catch {
      process.exitCode = 1;
    }
  });
