const request = require('supertest');
const { closePool, getPool } = require('../../src/config/database-pool');

if (process.env.NODE_ENV !== 'test' || process.env.DB_NAME !== 'sarthi_auth_test') {
  throw new Error('Journey acceptance tests require sarthi_auth_test.');
}

const app = require('../../src/app');
const password = 'calm river window garden';
const state = {};
let keyCounter = 1;

function key() {
  return `00000000-0000-4000-8000-${String(keyCounter++).padStart(12, '0')}`;
}

function api(token, method, path) {
  return request(app)[method](path).set('Authorization', `Bearer ${token}`);
}

async function register(role, label) {
  const response = await request(app).post('/api/auth/register').send({
    role,
    displayName: `Phase 7 ${label}`,
    email: `phase7.${label}@journey.sarthi.invalid`,
    password,
    deviceLabel: 'Phase 7 acceptance test',
  });
  expect(response.status).toBe(201);
  return response.body;
}

beforeAll(async () => {
  const [database] = await getPool().query('SELECT DATABASE() AS name');
  expect(database[0].name).toBe('sarthi_auth_test');
  state.traveller = await register('traveller', 'traveller');
  state.caretaker = await register('caretaker', 'caretaker');
  state.other = await register('caretaker', 'other');

  const code = await api(state.traveller.accessToken, 'post', '/api/links/codes').send({});
  const linkRequest = await api(state.caretaker.accessToken, 'post', '/api/links/requests')
    .send({ code: code.body.linkCode.code });
  const approved = await api(
    state.traveller.accessToken, 'post',
    `/api/links/requests/${linkRequest.body.linkRequest.id}/approve`,
  ).send({});
  state.linkId = approved.body.link.id;

  const home = await api(state.traveller.accessToken, 'post', '/api/destinations')
    .send({ name: 'home' });
  const destination = await api(state.traveller.accessToken, 'post', '/api/destinations')
    .send({ name: 'Phase 7 Test Centre' });
  state.homeId = home.body.destination.id;
  state.destinationId = destination.body.destination.id;

  const [route] = await getPool().execute(
    `INSERT INTO routes
       (traveller_id, origin_place_id, destination_place_id, route_type,
        display_name, estimated_minutes, transport_summary, verification_status,
        verification_source, verified_at, created_by_user_id, active)
     VALUES (?, ?, ?, 'easiest', 'Isolated Phase 7 route', 20, 'Test bus',
             'verified', 'Automated isolated fixture', UTC_TIMESTAMP(6), ?, TRUE)`,
    [state.traveller.user.id, state.homeId, state.destinationId, state.traveller.user.id],
  );
  state.routeId = String(route.insertId);
  await getPool().execute(
    `INSERT INTO route_steps
       (route_id, sequence_no, step_type, instruction_en, instruction_ne)
     VALUES
       (?, 1, 'walk', 'Walk to the test stop', 'परीक्षण बिसौनीसम्म हिँड्नुहोस्'),
       (?, 2, 'board', 'Board the test bus', 'परीक्षण बस चढ्नुहोस्'),
       (?, 3, 'alight', 'Get off at the test centre', 'परीक्षण केन्द्रमा ओर्लनुहोस्'),
       (?, 4, 'arrive', 'Enter the test centre', 'परीक्षण केन्द्रमा प्रवेश गर्नुहोस्')`,
    [state.routeId, state.routeId, state.routeId, state.routeId],
  );
});

afterAll(async () => closePool());

test('journey lifecycle persists, restores, deduplicates and enforces consent', async () => {
  const startKey = key();
  const started = await api(state.traveller.accessToken, 'post', '/api/journeys').send({
    routeId: state.routeId,
    shareProgress: true,
    idempotencyKey: startKey,
  });
  expect(started.status).toBe(201);
  expect(started.body.journey).toEqual(expect.objectContaining({
    status: 'active', currentStepIndex: 0, sharingEnabled: true,
  }));
  expect(started.body.journey.steps[0].instruction).toEqual({
    en: 'Walk to the test stop', ne: 'परीक्षण बिसौनीसम्म हिँड्नुहोस्',
  });
  state.journeyId = started.body.journey.id;

  const duplicateStart = await api(state.traveller.accessToken, 'post', '/api/journeys').send({
    routeId: state.routeId,
    shareProgress: true,
    idempotencyKey: startKey,
  });
  expect(duplicateStart.status).toBe(200);
  expect(duplicateStart.body.duplicate).toBe(true);
  expect(duplicateStart.body.journey.id).toBe(state.journeyId);
  const secondStart = await api(state.traveller.accessToken, 'post', '/api/journeys').send({
    routeId: state.routeId,
    shareProgress: true,
    idempotencyKey: key(),
  });
  expect(secondStart.status).toBe(409);
  expect(secondStart.body.code).toBe('JOURNEY_ALREADY_ACTIVE');

  const caretakerView = await api(
    state.caretaker.accessToken, 'get',
    `/api/journeys/current?travellerId=${state.traveller.user.id}`,
  );
  expect(caretakerView.body.journey.id).toBe(state.journeyId);
  const otherView = await api(
    state.other.accessToken, 'get',
    `/api/journeys/current?travellerId=${state.traveller.user.id}`,
  );
  expect(otherView.status).toBe(200);
  expect(otherView.body.journey).toBeNull();

  const stepKey = key();
  const step = await api(
    state.traveller.accessToken, 'post', `/api/journeys/${state.journeyId}/events`,
  ).send({ eventType: 'step_completed', stepIndex: 0, idempotencyKey: stepKey });
  expect(step.body.journey.currentStepIndex).toBe(1);
  const duplicateStep = await api(
    state.traveller.accessToken, 'post', `/api/journeys/${state.journeyId}/events`,
  ).send({ eventType: 'step_completed', stepIndex: 0, idempotencyKey: stepKey });
  expect(duplicateStep.body.duplicate).toBe(true);
  expect(duplicateStep.body.journey.currentStepIndex).toBe(1);

  const delayed = await api(
    state.traveller.accessToken, 'post', `/api/journeys/${state.journeyId}/events`,
  ).send({ eventType: 'delay_reported', idempotencyKey: key() });
  expect(delayed.body.journey.status).toBe('delayed');
  const delayCleared = await api(
    state.traveller.accessToken, 'post', `/api/journeys/${state.journeyId}/events`,
  ).send({ eventType: 'resumed', idempotencyKey: key() });
  expect(delayCleared.body.journey.status).toBe('active');

  const invalidResume = await api(
    state.traveller.accessToken, 'post', `/api/journeys/${state.journeyId}/events`,
  ).send({ eventType: 'resumed', idempotencyKey: key() });
  expect(invalidResume.status).toBe(409);
  expect(invalidResume.body.code).toBe('INVALID_JOURNEY_TRANSITION');

  const paused = await api(
    state.traveller.accessToken, 'post', `/api/journeys/${state.journeyId}/events`,
  ).send({ eventType: 'paused', idempotencyKey: key() });
  expect(paused.body.journey.status).toBe('paused');
  const restored = await api(state.traveller.accessToken, 'get', '/api/journeys/current');
  expect(restored.body.journey).toEqual(expect.objectContaining({
    id: state.journeyId, status: 'paused', currentStepIndex: 1,
  }));
  await api(
    state.traveller.accessToken, 'post', `/api/journeys/${state.journeyId}/events`,
  ).send({ eventType: 'resumed', idempotencyKey: key() }).expect(200);

  await api(
    state.traveller.accessToken, 'patch', `/api/journeys/${state.journeyId}/sharing`,
  ).send({ enabled: false }).expect(200);
  const revokedView = await api(
    state.caretaker.accessToken, 'get',
    `/api/journeys/current?travellerId=${state.traveller.user.id}`,
  );
  expect(revokedView.body.journey).toBeNull();
  await api(
    state.traveller.accessToken, 'patch', `/api/journeys/${state.journeyId}/sharing`,
  ).send({ enabled: true }).expect(200);

  for (const stepIndex of [1, 2]) {
    await api(
      state.traveller.accessToken, 'post', `/api/journeys/${state.journeyId}/events`,
    ).send({ eventType: 'step_completed', stepIndex, idempotencyKey: key() }).expect(200);
  }
  const arrived = await api(
    state.traveller.accessToken, 'post', `/api/journeys/${state.journeyId}/events`,
  ).send({ eventType: 'arrived', idempotencyKey: key() });
  expect(arrived.body.journey.status).toBe('completed');
  expect((await api(state.traveller.accessToken, 'get', '/api/journeys/current')).body.journey)
    .toBeNull();
  const terminalView = await api(
    state.caretaker.accessToken, 'get',
    `/api/journeys/current?travellerId=${state.traveller.user.id}&journeyId=${state.journeyId}`,
  );
  expect(terminalView.body.journey).toEqual(expect.objectContaining({
    id: state.journeyId, status: 'completed', currentStepIndex: 3,
  }));
  const unauthorizedTerminalView = await api(
    state.other.accessToken, 'get',
    `/api/journeys/current?travellerId=${state.traveller.user.id}&journeyId=${state.journeyId}`,
  );
  expect(unauthorizedTerminalView.body.journey).toBeNull();

  const ownHistory = await api(state.traveller.accessToken, 'get', '/api/journeys/history');
  expect(ownHistory.body.items.map((item) => item.id)).toContain(state.journeyId);
  const sharedHistory = await api(
    state.caretaker.accessToken, 'get',
    `/api/journeys/history?travellerId=${state.traveller.user.id}`,
  );
  expect(sharedHistory.body.items.map((item) => item.id)).toContain(state.journeyId);

  const [events] = await getPool().execute(
    `SELECT event_type, COUNT(*) AS count FROM journey_events
      WHERE journey_id = ? GROUP BY event_type`, [state.journeyId],
  );
  expect(events.find((row) => row.event_type === 'step_completed').count).toBe(3);
  const [consents] = await getPool().execute(
    `SELECT revoked_at, revocation_reason FROM journey_sharing_consents
      WHERE journey_id = ? ORDER BY id`, [state.journeyId],
  );
  expect(consents.at(-1).revoked_at).not.toBeNull();
  expect(consents.at(-1).revocation_reason).toBe('journey_ended');
});

test('verified ownership and early termination are enforced', async () => {
  const wrongOwner = await api(state.other.accessToken, 'post', '/api/journeys').send({
    routeId: state.routeId, shareProgress: false, idempotencyKey: key(),
  });
  expect(wrongOwner.status).toBe(403);

  const started = await api(state.traveller.accessToken, 'post', '/api/journeys').send({
    routeId: state.routeId, shareProgress: false, idempotencyKey: key(),
  });
  expect(started.status).toBe(201);
  const ended = await api(
    state.traveller.accessToken, 'post',
    `/api/journeys/${started.body.journey.id}/events`,
  ).send({ eventType: 'ended', idempotencyKey: key() });
  expect(ended.body.journey.status).toBe('ended');
  const repeated = await api(
    state.traveller.accessToken, 'post',
    `/api/journeys/${started.body.journey.id}/events`,
  ).send({ eventType: 'ended', idempotencyKey: key() });
  expect(repeated.status).toBe(409);
});
