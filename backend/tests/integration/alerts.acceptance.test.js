const http = require('node:http');
const { io: socketClient } = require('socket.io-client');
const request = require('supertest');
const { closePool, getPool } = require('../../src/config/database-pool');
const { attachRealtime } = require('../../src/realtime/location.gateway');

if (process.env.NODE_ENV !== 'test' || process.env.DB_NAME !== 'sarthi_auth_test') {
  throw new Error('Alert acceptance tests require sarthi_auth_test.');
}

const app = require('../../src/app');
const password = 'calm river window garden';
const state = {};
let httpServer;
let realtime;

function api(token, method, path) {
  return request(app)[method](path).set('Authorization', `Bearer ${token}`);
}

async function register(role, label, mobile) {
  const response = await request(app).post('/api/auth/register').send({
    role,
    displayName: `Phase 9 ${label}`,
    email: `phase9.${label}@alerts.sarthi.invalid`,
    mobile,
    password,
    deviceLabel: 'Phase 9 isolated acceptance test',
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
  expect(approved.status).toBe(200);
  return approved.body.link.id;
}

function openSocket(token) {
  return new Promise((resolve, reject) => {
    const socket = socketClient(state.socketUrl, {
      transports: ['websocket'],
      auth: { token },
      reconnection: false,
      forceNew: true,
    });
    socket.once('connect', () => resolve(socket));
    socket.once('connect_error', reject);
  });
}

function socketAcknowledge(socket, event, value) {
  return new Promise((resolve) => socket.emit(event, value, resolve));
}

function createAlert(
  type,
  key,
  includeCurrentStep = false,
  shareContact = true,
) {
  return api(state.traveller.accessToken, 'post', '/api/alerts').send({
    alertType: type,
    includeCurrentStep,
    shareContact,
    idempotencyKey: key,
  });
}

beforeAll(async () => {
  const [database] = await getPool().query('SELECT DATABASE() AS name');
  expect(database[0].name).toBe('sarthi_auth_test');
  httpServer = http.createServer(app);
  realtime = attachRealtime(httpServer);
  await new Promise((resolve) => httpServer.listen(0, '127.0.0.1', resolve));
  state.socketUrl = `http://127.0.0.1:${httpServer.address().port}`;

  state.traveller = await register('traveller', 'traveller', '+9779812345699');
  state.caretakerOne = await register('caretaker', 'caretaker-one');
  state.caretakerTwo = await register('caretaker', 'caretaker-two');
  state.outsider = await register('caretaker', 'outsider');
  state.linkOne = await link(state.traveller, state.caretakerOne);
  state.linkTwo = await link(state.traveller, state.caretakerTwo);
});

afterAll(async () => {
  realtime.close();
  await new Promise((resolve) => httpServer.close(resolve));
  await closePool();
});

test('standalone HELP is persisted, delivered only to recipients and deduplicated', async () => {
  const caretaker = await openSocket(state.caretakerOne.accessToken);
  const outsider = await openSocket(state.outsider.accessToken);
  const scope = { travellerId: state.traveller.user.id };
  expect(await socketAcknowledge(caretaker, 'alerts:subscribe', scope))
    .toEqual({ success: true });
  expect(await socketAcknowledge(outsider, 'alerts:subscribe', scope))
    .toEqual({ success: false, code: 'ALERT_ACCESS_FORBIDDEN' });

  const received = new Promise((resolve) => caretaker.once(
    'alert:new',
    (alert, acknowledge) => {
      acknowledge({ success: true });
      resolve(alert);
    },
  ));
  const created = await createAlert(
    'help_request',
    '90000000-0000-4000-8000-000000000001',
  );
  expect(created.status).toBe(201);
  expect(created.body.alert).toEqual(expect.objectContaining({
    journeyId: null,
    alertType: 'help_request',
    status: 'open',
  }));
  await expect(received).resolves.toEqual(expect.objectContaining({
    id: created.body.alert.id,
    travellerId: state.traveller.user.id,
  }));
  state.alertId = created.body.alert.id;

  const sameKey = await createAlert(
    'help_request',
    '90000000-0000-4000-8000-000000000001',
  );
  expect(sameKey.status).toBe(200);
  expect(sameKey.body).toEqual(expect.objectContaining({ duplicate: true }));
  expect(sameKey.body.alert.id).toBe(state.alertId);
  const retry = await createAlert(
    'help_request',
    '90000000-0000-4000-8000-000000000002',
  );
  expect(retry.status).toBe(200);
  expect(retry.body.alert.id).toBe(state.alertId);

  await new Promise((resolve) => setTimeout(resolve, 30));
  const [rows] = await getPool().execute(
    `SELECT a.journey_id, a.route_step_id, a.status,
            r.traveller_caretaker_link_id, r.delivery_status, r.notified_at,
            r.contact_access_granted_at, r.contact_access_expires_at
       FROM alerts a JOIN alert_recipients r ON r.alert_id = a.id
      WHERE a.id = ? ORDER BY r.traveller_caretaker_link_id`,
    [state.alertId],
  );
  expect(rows).toHaveLength(2);
  expect(rows[0]).toEqual(expect.objectContaining({
    journey_id: null,
    route_step_id: null,
    status: 'open',
    delivery_status: 'notified',
  }));
  expect(rows[0].notified_at).not.toBeNull();
  expect(rows[0].contact_access_granted_at).not.toBeNull();
  expect(rows[0].contact_access_expires_at).not.toBeNull();
  expect(rows[1].delivery_status).toBe('pending');

  caretaker.close();
  outsider.close();
});

test('authorized history, acknowledgement and alert-scoped contact are enforced', async () => {
  const path = `/api/alerts?travellerId=${state.traveller.user.id}`;
  const visible = await api(state.caretakerOne.accessToken, 'get', path);
  expect(visible.status).toBe(200);
  expect(visible.body.items[0].id).toBe(state.alertId);
  expect(visible.body.items[0].deliveryStatus).toBe('notified');
  await api(state.outsider.accessToken, 'get', path).expect(404);

  const acknowledged = await api(
    state.caretakerOne.accessToken,
    'post',
    `/api/alerts/${state.alertId}/acknowledge`,
  ).send({});
  expect(acknowledged.status).toBe(200);
  expect(acknowledged.body.duplicate).toBe(false);
  expect(acknowledged.body.alert.acknowledgedAt).not.toBeNull();
  const repeated = await api(
    state.caretakerOne.accessToken,
    'post',
    `/api/alerts/${state.alertId}/acknowledge`,
  ).send({});
  expect(repeated.body.duplicate).toBe(true);
  await api(
    state.outsider.accessToken,
    'post',
    `/api/alerts/${state.alertId}/acknowledge`,
  ).send({}).expect(404);

  const contact = await api(
    state.caretakerOne.accessToken,
    'get',
    `/api/alerts/${state.alertId}/contact`,
  );
  expect(contact.status).toBe(200);
  expect(contact.body.contact.phoneNumber).toBe('+9779812345699');
  await api(
    state.outsider.accessToken,
    'get',
    `/api/alerts/${state.alertId}/contact`,
  ).expect(404);
});

test('all supported assistance types enforce journey context and preserve sharing', async () => {
  for (const [index, type] of ['lost', 'cannot_find_destination'].entries()) {
    const created = await createAlert(
      type,
      `90000000-0000-4000-8000-00000000001${index}`,
    );
    expect(created.status).toBe(201);
    expect(created.body.alert).toEqual(expect.objectContaining({
      journeyId: null,
      alertType: type,
    }));
  }
  for (const [index, type] of ['delay', 'missed_stop'].entries()) {
    const rejected = await createAlert(
      type,
      `90000000-0000-4000-8000-00000000002${index}`,
      true,
    );
    expect(rejected.status).toBe(409);
    expect(rejected.body.code).toBe('ALERT_JOURNEY_REQUIRED');
  }

  const home = await api(state.traveller.accessToken, 'post', '/api/destinations')
    .send({ name: 'home' });
  const destination = await api(state.traveller.accessToken, 'post', '/api/destinations')
    .send({ name: 'Phase 9 Alert Centre' });
  const [route] = await getPool().execute(
    `INSERT INTO routes
       (traveller_id, origin_place_id, destination_place_id, route_type,
        display_name, estimated_minutes, transport_summary, verification_status,
        verification_source, verified_at, created_by_user_id, active)
     VALUES (?, ?, ?, 'easiest', 'Isolated Phase 9 route', 15, 'Fixture bus',
             'verified', 'Automated isolated fixture', UTC_TIMESTAMP(6), ?, TRUE)`,
    [state.traveller.user.id, home.body.destination.id,
      destination.body.destination.id, state.traveller.user.id],
  );
  const [step] = await getPool().execute(
    `INSERT INTO route_steps
       (route_id, sequence_no, step_type, instruction_en, instruction_ne)
     VALUES (?, 1, 'walk', 'Walk to the safety test stop',
             'सुरक्षा परीक्षण बिसौनीसम्म हिँड्नुहोस्')`,
    [route.insertId],
  );
  const started = await api(state.traveller.accessToken, 'post', '/api/journeys').send({
    routeId: String(route.insertId),
    shareProgress: false,
    idempotencyKey: '90000000-0000-4000-8000-000000000030',
  });
  expect(started.status).toBe(201);

  for (const [index, type] of ['delay', 'missed_stop'].entries()) {
    const created = await createAlert(
      type,
      `90000000-0000-4000-8000-00000000004${index}`,
      true,
      false,
    );
    expect(created.status).toBe(201);
    expect(created.body.alert).toEqual(expect.objectContaining({
      journeyId: started.body.journey.id,
      alertType: type,
      lastStep: {
        en: 'Walk to the safety test stop',
        ne: 'सुरक्षा परीक्षण बिसौनीसम्म हिँड्नुहोस्',
      },
    }));
    await api(
      state.caretakerTwo.accessToken,
      'get',
      `/api/alerts/${created.body.alert.id}/contact`,
    ).expect(404);
  }
  const [consents] = await getPool().execute(
    'SELECT COUNT(*) AS count FROM journey_sharing_consents WHERE journey_id = ?',
    [started.body.journey.id],
  );
  expect(consents[0].count).toBe(0);
  expect(step.insertId).toBeGreaterThan(0);
});

test('link revocation removes history, contact and realtime access', async () => {
  const socket = await openSocket(state.caretakerOne.accessToken);
  const scope = { travellerId: state.traveller.user.id };
  expect(await socketAcknowledge(socket, 'alerts:subscribe', scope))
    .toEqual({ success: true });
  await api(
    state.traveller.accessToken,
    'post',
    `/api/links/${state.linkOne}/unlink`,
  ).send({}).expect(200);
  const revoked = await new Promise((resolve) => socket.once('alerts:revoked', resolve));
  expect(revoked).toEqual(scope);
  expect(await socketAcknowledge(socket, 'alerts:subscribe', scope))
    .toEqual({ success: false, code: 'ALERT_ACCESS_FORBIDDEN' });
  await api(
    state.caretakerOne.accessToken,
    'get',
    `/api/alerts?travellerId=${state.traveller.user.id}`,
  ).expect(404);
  await api(
    state.caretakerOne.accessToken,
    'get',
    `/api/alerts/${state.alertId}/contact`,
  ).expect(404);
  socket.close();
});

test('an assistance request is not accepted without an available caretaker', async () => {
  const traveller = await register('traveller', 'unlinked-traveller');
  const rejected = await api(traveller.accessToken, 'post', '/api/alerts').send({
    alertType: 'help_request',
    includeCurrentStep: false,
    shareContact: true,
    idempotencyKey: '90000000-0000-4000-8000-000000000099',
  });
  expect(rejected.status).toBe(409);
  expect(rejected.body.code).toBe('ALERT_NO_ACTIVE_CARETAKER');
});
