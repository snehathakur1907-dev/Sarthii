#!/usr/bin/env node

require('../src/config/load-env');

const fs = require('node:fs');
const path = require('node:path');
const { loadDatabaseConfig } = require('../src/config/database');
const { closePool } = require('../src/config/database-pool');
const { executeQuery, withTransaction } = require('../src/database');
const destinationService = require('../src/services/destination-route.service');

const fixture = JSON.parse(fs.readFileSync(path.resolve(
  __dirname, '../../database/fixtures/navigation_demo_locations.json',
), 'utf8'));

class FixtureError extends Error {}

function argumentsFor(argv) {
  const command = argv[0];
  const index = argv.indexOf('--traveller-id');
  const travellerId = index >= 0 ? argv[index + 1] : null;
  if (!['setup', 'verify', 'cleanup'].includes(command) ||
      typeof travellerId !== 'string' || !/^[1-9]\d*$/.test(travellerId)) {
    throw new FixtureError(
      'Usage: npm run fixture:navigation -- <setup|verify|cleanup> --traveller-id <id>',
    );
  }
  return { command, travellerId };
}

function assertDevelopment() {
  const config = loadDatabaseConfig();
  if (process.env.NODE_ENV !== 'development' || config.database !== 'sarthi' ||
      config.user !== 'sarthi_app') {
    throw new FixtureError('This fixture only permits the local development sarthi database.');
  }
}

async function target(travellerId) {
  const rows = await executeQuery(
    `SELECT u.id, l.caretaker_id
       FROM users u JOIN traveller_caretaker_links l
         ON l.traveller_id = u.id AND l.active = TRUE
      WHERE u.id = ? AND u.role = 'traveller' AND u.account_status = 'active'
      ORDER BY l.id LIMIT 1`,
    [travellerId],
  );
  if (!rows[0]) throw new FixtureError('Use an active Traveller with an active Caretaker link.');
  return rows[0];
}

async function demoPlaces(travellerId) {
  return executeQuery(
    `SELECT id, name, place_kind, origin_place_id, configured_route_type
       FROM places WHERE traveller_id = ? AND active = TRUE
        AND address = ? ORDER BY id`,
    [travellerId, fixture.marker],
  );
}

async function setup(travellerId) {
  const account = await target(travellerId);
  let places = await demoPlaces(travellerId);
  let home = places.find((place) => place.name === fixture.home.name);
  if (!home) {
    const result = await executeQuery(
      `INSERT INTO places
         (traveller_id, name, place_kind, address, latitude, longitude,
          origin_mode, navigation_origin, development_demo,
          created_by_user_id, updated_by_user_id, active, created_at, updated_at)
       VALUES (?, ?, 'home', ?, ?, ?, 'saved_place', FALSE, TRUE,
               ?, ?, TRUE, UTC_TIMESTAMP(6), UTC_TIMESTAMP(6))`,
      [travellerId, fixture.home.name, fixture.marker, fixture.home.latitude,
        fixture.home.longitude, account.caretaker_id, account.caretaker_id],
    );
    home = { id: result.insertId, name: fixture.home.name };
  }
  const auth = { userId: String(account.caretaker_id), role: 'caretaker' };
  for (const destination of fixture.destinations) {
    if (places.some((place) => place.name === destination.name)) continue;
    await destinationService.createDestination(auth, {
      travellerId: String(travellerId),
      name: destination.name,
      address: fixture.marker,
      placeKind: destination.placeKind,
      latitude: destination.latitude,
      longitude: destination.longitude,
      originMode: 'saved_place',
      originPlaceId: String(home.id),
      routeType: destination.routeType,
      boardingPoint: destination.boardingPoint,
      exitPoint: destination.exitPoint,
      developmentDemo: true,
    });
  }
  places = await demoPlaces(travellerId);
  return { placeCount: places.length, places: places.map((place) => place.name) };
}

async function verify(travellerId) {
  await target(travellerId);
  const places = await demoPlaces(travellerId);
  const routes = await executeQuery(
    `SELECT r.id, r.route_type, COUNT(rs.id) AS step_count
       FROM routes r JOIN places p ON p.id = r.destination_place_id
       JOIN route_steps rs ON rs.route_id = r.id
      WHERE r.traveller_id = ? AND r.active = TRUE
        AND r.verification_status = 'verified' AND r.development_demo = TRUE
        AND p.address = ? GROUP BY r.id, r.route_type ORDER BY r.id`,
    [travellerId, fixture.marker],
  );
  if (places.length !== 3 || routes.length !== 2 ||
      routes.some((route) => Number(route.step_count) < 2)) {
    throw new FixtureError('Navigation demo fixture is incomplete; run setup first.');
  }
  return { placeCount: places.length, routeCount: routes.length,
    routes: routes.map((route) => ({ id: String(route.id), type: route.route_type,
      steps: Number(route.step_count) })) };
}

async function cleanup(travellerId) {
  await target(travellerId);
  return withTransaction(async (connection) => {
    const active = await executeQuery(
      `SELECT j.id FROM journeys j JOIN routes r ON r.id = j.route_id
        WHERE r.traveller_id = ? AND r.development_demo = TRUE
          AND j.status IN ('active', 'paused') LIMIT 1 FOR UPDATE`,
      [travellerId], { connection },
    );
    if (active[0]) throw new FixtureError('End the active demo journey before cleanup.');
    const routes = await executeQuery(
      `UPDATE routes SET active = FALSE, verification_status = 'retired',
              updated_at = UTC_TIMESTAMP(6)
        WHERE traveller_id = ? AND development_demo = TRUE AND active = TRUE`,
      [travellerId], { connection },
    );
    const places = await executeQuery(
      `UPDATE places SET active = FALSE, updated_at = UTC_TIMESTAMP(6)
        WHERE traveller_id = ? AND address = ? AND development_demo = TRUE
          AND active = TRUE`,
      [travellerId, fixture.marker], { connection },
    );
    return { retiredRoutes: routes.affectedRows, deactivatedPlaces: places.affectedRows };
  });
}

async function main() {
  const { command, travellerId } = argumentsFor(process.argv.slice(2));
  assertDevelopment();
  const result = command === 'setup' ? await setup(travellerId)
    : command === 'verify' ? await verify(travellerId) : await cleanup(travellerId);
  process.stdout.write(`${JSON.stringify({ command, travellerId, ...result }, null, 2)}\n`);
}

main().catch((error) => {
  process.stderr.write(`${error instanceof FixtureError ? error.message : 'Fixture operation failed.'}\n`);
  process.exitCode = 1;
}).finally(() => closePool());
