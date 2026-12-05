const http = require('node:http');
const { io: socketClient } = require('socket.io-client');
const request = require('supertest');
const { closePool, getPool } = require('../../src/config/database-pool');
const { attachRealtime } = require('../../src/realtime/location.gateway');

if (process.env.NODE_ENV !== 'test' || process.env.DB_NAME !== 'sarthi_auth_test') {
  throw new Error('Location acceptance tests require sarthi_auth_test.');
}

const app = require('../../src/app');
const password = 'calm river window garden';
const state = {};
let httpServer;
let realtime;

function api(token, method, path) {
  return request(app)[method](path).set('Authorization', `Bearer ${token}`);
}

async function register(role, label) {
  const response = await request(app).post('/api/auth/register').send({
    role,
    displayName: `Phase 8 ${label}`,
    email: `phase8.${label}@location.sarthi.invalid`,
    password,
    deviceLabel: 'Phase 8 isolated acceptance test',
  });
  expect(response.status).toBe(201);
  return response.body;
}

async function link(traveller, caretaker) {
  const code = await api(traveller.accessToken, 'post', '/api/links/codes').send({});
  const pending = await api(caretaker.accessToken, 'post', '/api/links/requests')
    .send({ code: code.body.linkCode.code });
  const approved = await api(
    traveller.accessToken,
    'post',
    `/api/links/requests/${pending.body.linkRequest.id}/approve`,
  ).send({});
  return approved.body.link.id;
}

function openSocket(token) {
  return new Promise((resolve, reject) => {
    const socket = socketClient(state.socketUrl, {
      transports: ['websocket'],
      auth: { token },
      reconnection: true,
      forceNew: true,
    });
    socket.once('connect', () => resolve(socket));
    socket.once('connect_error', reject);
  });
}

function acknowledge(socket, event, value) {
  return new Promise((resolve) => socket.emit(event, value, resolve));
}

beforeAll(async () => {
  const [database] = await getPool().query('SELECT DATABASE() AS name');
  expect(database[0].name).toBe('sarthi_auth_test');
  httpServer = http.createServer(app);
  realtime = attachRealtime(httpServer);
  await new Promise((resolve) => httpServer.listen(0, '127.0.0.1', resolve));
  state.socketUrl = `http://127.0.0.1:${httpServer.address().port}`;

  state.traveller = await register('traveller', 'traveller');
  state.caretakerOne = await register('caretaker', 'caretaker-one');
  state.caretakerTwo = await register('caretaker', 'caretaker-two');
  state.outsider = await register('caretaker', 'outsider');
  state.linkOne = await link(state.traveller, state.caretakerOne);
  state.linkTwo = await link(state.traveller, state.caretakerTwo);

  state.simTraveller = await register('traveller', 'simulation-traveller');
  state.simCaretaker = await register('caretaker', 'simulation-caretaker');
  await link(state.simTraveller, state.simCaretaker);

  const home = await api(state.traveller.accessToken, 'post', '/api/destinations')
    .send({ name: 'home' });
  const destination = await api(state.traveller.accessToken, 'post', '/api/destinations')
    .send({ name: 'Phase 8 Test Centre' });
  const [route] = await getPool().execute(
    `INSERT INTO routes
       (traveller_id, origin_place_id, destination_place_id, route_type,
        display_name, estimated_minutes, transport_summary, verification_status,
        verification_source, verified_at, created_by_user_id, active)
     VALUES (?, ?, ?, 'easiest', 'Isolated Phase 8 route', 15, 'Fixture bus',
             'verified', 'Automated isolated fixture', UTC_TIMESTAMP(6), ?, TRUE)`,
    [state.traveller.user.id, home.body.destination.id,
      destination.body.destination.id, state.traveller.user.id],
  );
  await getPool().execute(
    `INSERT INTO route_steps
       (route_id, sequence_no, step_type, instruction_en, instruction_ne)
     VALUES (?, 1, 'walk', 'Walk to the fixture stop', 'परीक्षण बिसौनीसम्म हिँड्नुहोस्')`,
    [route.insertId],
  );
  const started = await api(state.traveller.accessToken, 'post', '/api/journeys').send({
    routeId: String(route.insertId),
    shareProgress: true,
    idempotencyKey: '10000000-0000-4000-8000-000000000001',
  });
  expect(started.status).toBe(201);
  state.journeyId = started.body.journey.id;

  const simHome = await api(state.simTraveller.accessToken, 'post', '/api/destinations')
    .send({ name: 'home' });
  const simDestination = await api(state.simTraveller.accessToken, 'post', '/api/destinations')
    .send({ name: 'Simulation destination' });
  const [simRoute] = await getPool().execute(
    `INSERT INTO routes
       (traveller_id, origin_place_id, destination_place_id, route_type,
        display_name, verification_status, verification_source, verified_at,
        created_by_user_id, active)
     VALUES (?, ?, ?, 'walking', 'Simulation route', 'verified',
             'Automated simulation fixture', UTC_TIMESTAMP(6), ?, TRUE)`,
    [state.simTraveller.user.id, simHome.body.destination.id,
      simDestination.body.destination.id, state.simTraveller.user.id],
  );
  await getPool().execute(
    `INSERT INTO route_steps
       (route_id, sequence_no, step_type, instruction_en, instruction_ne, latitude, longitude)
     VALUES (?, 1, 'walk', 'Walk forward', 'अगाडि हिँड्नुहोस्', 27.717245, 85.323960),
            (?, 2, 'arrive', 'Arrive', 'पुग्नुहोस्', 27.719000, 85.326000)`,
    [simRoute.insertId, simRoute.insertId],
  );
  const simStarted = await api(state.simTraveller.accessToken, 'post', '/api/journeys').send({
    routeId: String(simRoute.insertId),
    shareProgress: true,
    navigationMode: 'simulation',
    idempotencyKey: '20000000-0000-4000-8000-000000000001',
  });
  expect(simStarted.status).toBe(201);
  state.simJourneyId = simStarted.body.journey.id;
});

test('simulation waypoints remain separate from real GPS and follow accepted progress', async () => {
  const caretaker = await openSocket(state.simCaretaker.accessToken);
  const traveller = await openSocket(state.simTraveller.accessToken);
  const scope = { travellerId: state.simTraveller.user.id };
  expect(await acknowledge(caretaker, 'location:subscribe', scope))
    .toEqual(expect.objectContaining({ success: true, location: null }));

  const firstReceived = new Promise((resolve) => caretaker.once('location:update', resolve));
  expect(await acknowledge(traveller, 'simulation:update', {
    journeyId: state.simJourneyId, stepIndex: 0,
  })).toEqual(expect.objectContaining({
    success: true,
    location: expect.objectContaining({ source: 'simulation' }),
  }));
  await expect(firstReceived).resolves.toEqual(expect.objectContaining({
    source: 'simulation', latitude: 27.717245, longitude: 85.32396,
  }));

  await api(
    state.simTraveller.accessToken, 'post', `/api/journeys/${state.simJourneyId}/events`,
  ).send({
    eventType: 'step_completed', stepIndex: 0,
    idempotencyKey: '20000000-0000-4000-8000-000000000002',
  }).expect(200);
  expect(await acknowledge(traveller, 'simulation:update', {
    journeyId: state.simJourneyId, stepIndex: 1,
  })).toEqual(expect.objectContaining({
    success: true,
    location: expect.objectContaining({ source: 'simulation' }),
  }));
  expect(await acknowledge(traveller, 'simulation:update', {
    journeyId: state.simJourneyId, stepIndex: 1,
  })).toEqual(expect.objectContaining({ success: true }));

  const realGps = await acknowledge(traveller, 'location:update', {
    journeyId: state.simJourneyId, latitude: 27.7, longitude: 85.3,
    accuracyMetres: 5, observedAt: new Date().toISOString(),
  });
  expect(realGps).toEqual({ success: false, code: 'LOCATION_UPDATE_REJECTED' });
  const [simRows] = await getPool().execute(
    'SELECT COUNT(*) AS count, MAX(latitude) AS latitude FROM journey_simulation_locations WHERE journey_id = ?',
    [state.simJourneyId],
  );
  const [gpsRows] = await getPool().execute(
    'SELECT COUNT(*) AS count FROM journey_locations WHERE journey_id = ?',
    [state.simJourneyId],
  );
  expect(simRows[0].count).toBe(1);
  expect(Number(simRows[0].latitude)).toBeCloseTo(27.719);
  expect(gpsRows[0].count).toBe(0);
  traveller.close();
  caretaker.close();
});

test('authorized destination and journey invalidations survive reconnect', async () => {
  const traveller = await openSocket(state.simTraveller.accessToken);
  const caretaker = await openSocket(state.simCaretaker.accessToken);
  const outsider = await openSocket(state.outsider.accessToken);
  const scope = { travellerId: state.simTraveller.user.id };
  expect(await acknowledge(traveller, 'destinations:subscribe', scope))
    .toEqual({ success: true });
  expect(await acknowledge(caretaker, 'journey:subscribe', scope))
    .toEqual({ success: true });
  expect(await acknowledge(outsider, 'journey:subscribe', scope))
    .toEqual({ success: false, code: 'JOURNEY_ACCESS_FORBIDDEN' });

  const destinationChanged = new Promise((resolve) =>
    traveller.once('destinations:changed', resolve));
  const created = await api(
    state.simCaretaker.accessToken, 'post', '/api/destinations',
  ).send({ travellerId: state.simTraveller.user.id, name: 'Realtime Library' });
  expect(created.status).toBe(201);
  await expect(destinationChanged).resolves.toEqual({
    travellerId: state.simTraveller.user.id,
  });

  const journeyChanged = new Promise((resolve) =>
    caretaker.once('journey:changed', resolve));
  await api(
    state.simTraveller.accessToken, 'post',
    `/api/journeys/${state.simJourneyId}/events`,
  ).send({
    eventType: 'paused',
    idempotencyKey: '20000000-0000-4000-8000-000000000003',
  }).expect(200);
  await expect(journeyChanged).resolves.toEqual({
    travellerId: state.simTraveller.user.id,
    journeyId: state.simJourneyId,
  });

  traveller.disconnect();
  traveller.connect();
  await new Promise((resolve) => traveller.once('connect', resolve));
  expect(await acknowledge(traveller, 'destinations:subscribe', scope))
    .toEqual({ success: true });
  const afterReconnect = new Promise((resolve) =>
    traveller.once('destinations:changed', resolve));
  await api(
    state.simCaretaker.accessToken, 'patch',
    `/api/destinations/${created.body.destination.id}`,
  ).send({ name: 'Realtime Community Library' }).expect(200);
  await expect(afterReconnect).resolves.toEqual({
    travellerId: state.simTraveller.user.id,
  });

  await api(
    state.simTraveller.accessToken, 'post',
    `/api/journeys/${state.simJourneyId}/events`,
  ).send({
    eventType: 'resumed',
    idempotencyKey: '20000000-0000-4000-8000-000000000004',
  }).expect(200);
  outsider.close();
  caretaker.close();
  traveller.close();
});

afterAll(async () => {
  realtime.close();
  await new Promise((resolve) => httpServer.close(resolve));
  await closePool();
});

test('GPS submission, authorized realtime delivery, reconnect and revocation are enforced', async () => {
  const caretakerOne = await openSocket(state.caretakerOne.accessToken);
  const caretakerTwo = await openSocket(state.caretakerTwo.accessToken);
  const outsider = await openSocket(state.outsider.accessToken);
  const traveller = await openSocket(state.traveller.accessToken);
  const scope = { travellerId: state.traveller.user.id };

  expect(await acknowledge(caretakerOne, 'location:subscribe', scope))
    .toEqual(expect.objectContaining({ success: true, location: null }));
  expect(await acknowledge(caretakerTwo, 'location:subscribe', scope))
    .toEqual(expect.objectContaining({ success: true, location: null }));
  expect(await acknowledge(outsider, 'location:subscribe', scope))
    .toEqual(expect.objectContaining({ success: false, code: 'LOCATION_ACCESS_FORBIDDEN' }));

  const first = {
    journeyId: state.journeyId,
    latitude: 27.7172,
    longitude: 85.324,
    accuracyMetres: 8.5,
    observedAt: new Date().toISOString(),
  };
  const receivedOne = new Promise((resolve) => caretakerOne.once('location:update', resolve));
  const receivedTwo = new Promise((resolve) => caretakerTwo.once('location:update', resolve));
  expect(await acknowledge(traveller, 'location:update', first)).toEqual(
    expect.objectContaining({
      success: true,
      location: expect.objectContaining(first),
    }),
  );
  expect(await receivedOne).toEqual(expect.objectContaining(first));
  expect(await receivedTwo).toEqual(expect.objectContaining(first));

  const current = await api(
    state.caretakerOne.accessToken,
    'get',
    `/api/locations/current?travellerId=${state.traveller.user.id}`,
  );
  expect(current.status).toBe(200);
  expect(current.body.location).toEqual(expect.objectContaining({
    journeyId: state.journeyId,
    latitude: first.latitude,
    longitude: first.longitude,
  }));

  caretakerOne.disconnect();
  caretakerOne.connect();
  await new Promise((resolve) => caretakerOne.once('connect', resolve));
  expect(await acknowledge(caretakerOne, 'location:subscribe', scope))
    .toEqual(expect.objectContaining({ success: true }));

  const caretakerRevoked = new Promise((resolve) => caretakerOne.once('location:revoked', resolve));
  await api(
    state.traveller.accessToken,
    'patch',
    `/api/journeys/${state.journeyId}/sharing`,
  ).send({ enabled: false }).expect(200);
  await expect(caretakerRevoked).resolves.toBeUndefined();
  const rejected = await api(
    state.traveller.accessToken,
    'post',
    `/api/locations/journeys/${state.journeyId}`,
  ).send({ ...first, journeyId: undefined, observedAt: new Date().toISOString() });
  expect(rejected.status).toBe(403);
  expect(rejected.body.code).toBe('LOCATION_SHARING_FORBIDDEN');
  await api(
    state.caretakerOne.accessToken,
    'get',
    `/api/locations/current?travellerId=${state.traveller.user.id}`,
  ).expect(403);
  const [removed] = await getPool().execute(
    'SELECT COUNT(*) AS count FROM journey_locations WHERE journey_id = ?',
    [state.journeyId],
  );
  expect(removed[0].count).toBe(0);

  // Leave one isolated active, explicitly shared fixture for the opt-in
  // Flutter -> Express -> Socket.IO -> MySQL live integration gate.
  await api(
    state.traveller.accessToken,
    'patch',
    `/api/journeys/${state.journeyId}/sharing`,
  ).send({ enabled: true }).expect(200);

  traveller.close();
  caretakerOne.close();
  caretakerTwo.close();
  outsider.close();
});
