const request = require('supertest');
const { closePool, getPool } = require('../../src/config/database-pool');

if (process.env.NODE_ENV !== 'test' || process.env.DB_NAME !== 'sarthi_auth_test') {
  throw new Error('Feature acceptance tests require sarthi_auth_test.');
}

const app = require('../../src/app');
const password = 'calm river window garden';
const state = {};

function authenticated(token, method, path) {
  return request(app)[method](path).set('Authorization', `Bearer ${token}`);
}

async function register(role, label) {
  const response = await request(app).post('/api/auth/register').send({
    role,
    displayName: `${label} ${role}`,
    email: `${label}.${role}@features.sarthi.invalid`,
    password,
    deviceLabel: 'Feature acceptance test',
  });
  expect(response.status).toBe(201);
  return response.body;
}

beforeAll(async () => {
  const [database] = await getPool().query('SELECT DATABASE() AS name');
  expect(database[0].name).toBe('sarthi_auth_test');
  state.traveller = await register('traveller', 'primary');
  state.caretaker = await register('caretaker', 'primary');
  state.otherCaretaker = await register('caretaker', 'other');
});

afterAll(async () => closePool());

test('profile and supported preferences round-trip with validation and persistence', async () => {
  const token = state.traveller.accessToken;
  const profile = await authenticated(token, 'get', '/api/profile');
  expect(profile.status).toBe(200);
  expect(profile.body.profile.id).toBe(state.traveller.user.id);
  expect(profile.headers['cache-control']).toContain('no-store');

  const updated = await authenticated(token, 'patch', '/api/profile')
    .send({ displayName: 'Updated Traveller' });
  expect(updated.status).toBe(200);
  expect(updated.body.profile.displayName).toBe('Updated Traveller');

  const preferences = await authenticated(token, 'patch', '/api/profile/preferences')
    .send({ locale: 'ne', largeTextEnabled: true, smsUpdatesEnabled: true });
  expect(preferences.status).toBe(200);
  expect(preferences.body.preferences).toEqual(expect.objectContaining({
    locale: 'ne',
    largeTextEnabled: true,
    smsUpdatesEnabled: true,
  }));

  const invalid = await authenticated(token, 'patch', '/api/profile')
    .send({ role: 'caretaker' });
  expect(invalid.status).toBe(422);
  expect(invalid.body.code).toBe('VALIDATION_ERROR');

  const [rows] = await getPool().execute(
    `SELECT u.display_name, p.locale, p.large_text_enabled, p.sms_updates_enabled
       FROM users u JOIN user_preferences p ON p.user_id = u.id WHERE u.id = ?`,
    [state.traveller.user.id],
  );
  expect(rows[0]).toEqual(expect.objectContaining({
    display_name: 'Updated Traveller',
    locale: 'ne',
    large_text_enabled: 1,
    sms_updates_enabled: 1,
  }));
});

test('link code is normalized, single-use, requested, approved and paginated', async () => {
  const code = await authenticated(
    state.traveller.accessToken,
    'post',
    '/api/links/codes',
  ).send({});
  expect(code.status).toBe(201);
  expect(code.body.linkCode.code).toMatch(/^SAR-[0-9A-HJKMNP-TV-Z]{4}-[0-9A-HJKMNP-TV-Z]{4}$/);

  const accessibleCode = code.body.linkCode.code.toLowerCase().replaceAll('-', ' ');
  const created = await authenticated(
    state.caretaker.accessToken,
    'post',
    '/api/links/requests',
  ).send({ code: accessibleCode });
  expect(created.status).toBe(201);
  expect(created.body.linkRequest.linkingGrantsJourneySharing).toBe(false);
  state.linkRequestId = created.body.linkRequest.id;

  const reused = await authenticated(
    state.otherCaretaker.accessToken,
    'post',
    '/api/links/requests',
  ).send({ code: code.body.linkCode.code });
  expect(reused.status).toBe(400);
  expect(reused.body.code).toBe('LINK_CODE_INVALID');

  const incoming = await authenticated(
    state.traveller.accessToken,
    'get',
    '/api/links/requests/pending?limit=1',
  );
  expect(incoming.status).toBe(200);
  expect(incoming.body.items[0].id).toBe(state.linkRequestId);

  const approved = await authenticated(
    state.traveller.accessToken,
    'post',
    `/api/links/requests/${state.linkRequestId}/approve`,
  ).send({});
  expect(approved.status).toBe(200);
  state.linkId = approved.body.link.id;

  for (const session of [state.traveller, state.caretaker]) {
    const links = await authenticated(session.accessToken, 'get', '/api/links');
    expect(links.status).toBe(200);
    expect(links.body.items).toHaveLength(1);
    expect(links.body.items[0].linkingGrantsJourneySharing).toBe(false);
  }
});

test('link request role and ownership boundaries do not disclose records', async () => {
  const wrongRole = await authenticated(
    state.caretaker.accessToken,
    'post',
    '/api/links/codes',
  ).send({});
  expect(wrongRole.status).toBe(403);
  expect(wrongRole.body.code).toBe('ROLE_FORBIDDEN');

  const hidden = await authenticated(
    state.otherCaretaker.accessToken,
    'post',
    `/api/links/${state.linkId}/unlink`,
  ).send({});
  expect(hidden.status).toBe(404);
  expect(hidden.body.code).toBe('LINK_NOT_FOUND');
});

test('link requests can be cancelled or declined and expired codes stay invalid', async () => {
  const traveller = await register('traveller', 'decision');
  const caretaker = await register('caretaker', 'decision');

  const cancelledCode = await authenticated(
    traveller.accessToken,
    'post',
    '/api/links/codes',
  ).send({});
  const cancelledRequest = await authenticated(
    caretaker.accessToken,
    'post',
    '/api/links/requests',
  ).send({ code: cancelledCode.body.linkCode.code });
  const cancelled = await authenticated(
    caretaker.accessToken,
    'post',
    `/api/links/requests/${cancelledRequest.body.linkRequest.id}/cancel`,
  ).send({});
  expect(cancelled.status).toBe(200);
  expect(cancelled.body.linkRequest.status).toBe('cancelled');

  const declinedCode = await authenticated(
    traveller.accessToken,
    'post',
    '/api/links/codes',
  ).send({});
  const declinedRequest = await authenticated(
    caretaker.accessToken,
    'post',
    '/api/links/requests',
  ).send({ code: declinedCode.body.linkCode.code });
  const declined = await authenticated(
    traveller.accessToken,
    'post',
    `/api/links/requests/${declinedRequest.body.linkRequest.id}/decline`,
  ).send({});
  expect(declined.status).toBe(200);
  expect(declined.body.linkRequest.status).toBe('declined');

  const expiredCode = await authenticated(
    traveller.accessToken,
    'post',
    '/api/links/codes',
  ).send({});
  await getPool().execute(
    `UPDATE link_codes
        SET created_at = UTC_TIMESTAMP(6) - INTERVAL 20 MINUTE,
            expires_at = UTC_TIMESTAMP(6) - INTERVAL 1 SECOND
      WHERE traveller_id = ? AND consumed_at IS NULL AND revoked_at IS NULL`,
    [traveller.user.id],
  );
  const expired = await authenticated(
    caretaker.accessToken,
    'post',
    '/api/links/requests',
  ).send({ code: expiredCode.body.linkCode.code });
  expect(expired.status).toBe(400);
  expect(expired.body.code).toBe('LINK_CODE_INVALID');
});

test('linking rate limits keep stable codes and Retry-After', async () => {
  const traveller = await register('traveller', 'limited');
  const caretaker = await register('caretaker', 'limited');

  for (let attempt = 0; attempt < 5; attempt += 1) {
    const generated = await authenticated(
      traveller.accessToken,
      'post',
      '/api/links/codes',
    ).send({});
    expect(generated.status).toBe(201);
  }
  const generationLimited = await authenticated(
    traveller.accessToken,
    'post',
    '/api/links/codes',
  ).send({});
  expect(generationLimited.status).toBe(429);
  expect(generationLimited.body.code).toBe('LINK_CODE_GENERATION_RATE_LIMITED');
  expect(generationLimited.headers['retry-after']).toMatch(/^\d+$/);

  for (let attempt = 0; attempt < 5; attempt += 1) {
    const invalid = await authenticated(
      caretaker.accessToken,
      'post',
      '/api/links/requests',
    ).send({ code: 'SAR-0000-0000' });
    expect(invalid.status).toBe(400);
  }
  const submissionLimited = await authenticated(
    caretaker.accessToken,
    'post',
    '/api/links/requests',
  ).send({ code: 'SAR-0000-0000' });
  expect(submissionLimited.status).toBe(429);
  expect(submissionLimited.body.code).toBe('LINK_CODE_SUBMISSION_RATE_LIMITED');
  expect(submissionLimited.headers['retry-after']).toMatch(/^\d+$/);
});

test('destinations enforce owner/link scope and persist changes', async () => {
  const invalid = await authenticated(
    state.traveller.accessToken,
    'post',
    '/api/destinations',
  ).send({ name: '' });
  expect(invalid.status).toBe(422);
  expect(invalid.body.code).toBe('VALIDATION_ERROR');

  const origin = await authenticated(
    state.traveller.accessToken,
    'post',
    '/api/destinations',
  ).send({ name: 'Home' });
  expect(origin.status).toBe(201);
  state.originId = origin.body.destination.id;

  const destination = await authenticated(
    state.caretaker.accessToken,
    'post',
    '/api/destinations',
  ).send({ travellerId: state.traveller.user.id, name: 'Library', address: 'Centre' });
  expect(destination.status).toBe(201);
  state.destinationId = destination.body.destination.id;

  const list = await authenticated(
    state.traveller.accessToken,
    'get',
    '/api/destinations?limit=20',
  );
  expect(list.status).toBe(200);
  expect(list.body.items.map((item) => item.id)).toEqual(
    expect.arrayContaining([state.originId, state.destinationId]),
  );

  const updated = await authenticated(
    state.caretaker.accessToken,
    'patch',
    `/api/destinations/${state.destinationId}`,
  ).send({ name: 'Community Library' });
  expect(updated.status).toBe(200);
  expect(updated.body.destination.name).toBe('Community Library');

  const denied = await authenticated(
    state.otherCaretaker.accessToken,
    'get',
    `/api/destinations?travellerId=${state.traveller.user.id}`,
  );
  expect(denied.status).toBe(404);
  expect(denied.body.code).toBe('TRAVELLER_SCOPE_NOT_FOUND');
});

test('destination search, removal and traveller request cancellation persist', async () => {
  const temporary = await authenticated(
    state.caretaker.accessToken,
    'post',
    '/api/destinations',
  ).send({ travellerId: state.traveller.user.id, name: 'Temporary Pharmacy' });
  expect(temporary.status).toBe(201);

  const search = await authenticated(
    state.traveller.accessToken,
    'get',
    '/api/destinations/search?q=pharm&limit=1',
  );
  expect(search.status).toBe(200);
  expect(search.body.items.map((item) => item.id)).toContain(
    temporary.body.destination.id,
  );

  const removed = await authenticated(
    state.caretaker.accessToken,
    'post',
    `/api/destinations/${temporary.body.destination.id}/remove`,
  ).send({});
  expect(removed.status).toBe(200);
  expect(removed.body.destination.status).toBe('removed');

  const placeRequest = await authenticated(
    state.traveller.accessToken,
    'post',
    '/api/destination-requests',
  ).send({
    travellerCaretakerLinkId: state.linkId,
    requestText: 'Please add a pharmacy',
  });
  expect(placeRequest.status).toBe(201);
  const cancelled = await authenticated(
    state.traveller.accessToken,
    'post',
    `/api/destination-requests/${placeRequest.body.placeRequest.id}/cancel`,
  ).send({});
  expect(cancelled.status).toBe(200);
  expect(cancelled.body.placeRequest.status).toBe('cancelled');

  const [rows] = await getPool().execute(
    `SELECT p.active, pr.status, pr.cancellation_reason
       FROM places p JOIN place_requests pr ON pr.id = ?
      WHERE p.id = ?`,
    [placeRequest.body.placeRequest.id, temporary.body.destination.id],
  );
  expect(rows[0]).toEqual({
    active: 0,
    status: 'cancelled',
    cancellation_reason: 'traveller_cancelled',
  });
});

test('targeted request fulfilment is transactional under concurrency', async () => {
  const created = await authenticated(
    state.traveller.accessToken,
    'post',
    '/api/destination-requests',
  ).send({
    travellerCaretakerLinkId: state.linkId,
    requestText: 'Please add the community centre',
  });
  expect(created.status).toBe(201);
  state.placeRequestId = created.body.placeRequest.id;

  const hidden = await authenticated(
    state.otherCaretaker.accessToken,
    'post',
    `/api/destination-requests/${state.placeRequestId}/fulfill`,
  ).send({ name: 'Wrong caretaker place' });
  expect(hidden.status).toBe(404);

  const responses = await Promise.all([
    authenticated(
      state.caretaker.accessToken,
      'post',
      `/api/destination-requests/${state.placeRequestId}/fulfill`,
    ).send({ name: 'Community Centre' }),
    authenticated(
      state.caretaker.accessToken,
      'post',
      `/api/destination-requests/${state.placeRequestId}/fulfill`,
    ).send({ name: 'Duplicate Centre' }),
  ]);
  expect(responses.map((response) => response.status).sort()).toEqual([200, 409]);
  const winner = responses.find((response) => response.status === 200);
  state.fulfilledDestinationId = winner.body.destination.id;
  const [rows] = await getPool().execute(
    'SELECT COUNT(*) AS count FROM places WHERE id IN (?, ?) AND active = TRUE',
    [state.fulfilledDestinationId, state.destinationId],
  );
  expect(Number(rows[0].count)).toBe(2);
});

test('route discovery hides drafts and returns only verified ordered details', async () => {
  const pool = getPool();
  const [draft] = await pool.execute(
    `INSERT INTO routes
      (traveller_id, origin_place_id, destination_place_id, route_type,
       display_name, version, verification_status, created_by_user_id, active)
     VALUES (?, ?, ?, 'fastest', 'Hidden draft', 1, 'draft', ?, TRUE)`,
    [state.traveller.user.id, state.originId, state.destinationId, state.traveller.user.id],
  );
  const [verified] = await pool.execute(
    `INSERT INTO routes
      (traveller_id, origin_place_id, destination_place_id, route_type,
       display_name, estimated_minutes, version, verification_status,
       verification_source, verified_at, created_by_user_id, active)
     VALUES (?, ?, ?, 'easiest', 'Reviewed route', 20, 1, 'verified',
             'Feature acceptance fixture', UTC_TIMESTAMP(6), ?, TRUE)`,
    [state.traveller.user.id, state.originId, state.destinationId, state.traveller.user.id],
  );
  await pool.execute(
    `INSERT INTO route_steps
      (route_id, sequence_no, step_type, instruction_en, instruction_ne)
     VALUES (?, 1, 'walk', 'Walk to the familiar stop.', 'परिचित बिसौनीसम्म हिँड्नुहोस्।'),
            (?, 2, 'arrive', 'You have arrived.', 'तपाईं आइपुग्नुभयो।')`,
    [verified.insertId, verified.insertId],
  );

  const options = await authenticated(
    state.traveller.accessToken,
    'get',
    `/api/routes?originPlaceId=${state.originId}&destinationPlaceId=${state.destinationId}`,
  );
  expect(options.status).toBe(200);
  expect(options.body.items).toHaveLength(1);
  expect(options.body.items[0].id).toBe(String(verified.insertId));
  expect(options.body.items[0].verificationStatus).toBe('verified');

  const hiddenDraft = await authenticated(
    state.traveller.accessToken,
    'get',
    `/api/routes/${draft.insertId}`,
  );
  expect(hiddenDraft.status).toBe(404);
  expect(hiddenDraft.body.code).toBe('ROUTE_NOT_AVAILABLE');

  const details = await authenticated(
    state.caretaker.accessToken,
    'get',
    `/api/routes/${verified.insertId}`,
  );
  expect(details.status).toBe(200);
  expect(details.body.route.steps.map((step) => step.sequence)).toEqual([1, 2]);
});

test('unlink atomically revokes destination access and pending requests', async () => {
  const pending = await authenticated(
    state.traveller.accessToken,
    'post',
    '/api/destination-requests',
  ).send({ travellerCaretakerLinkId: state.linkId, requestText: 'Add a final place' });
  expect(pending.status).toBe(201);

  const unlinked = await authenticated(
    state.caretaker.accessToken,
    'post',
    `/api/links/${state.linkId}/unlink`,
  ).send({});
  expect(unlinked.status).toBe(200);
  expect(unlinked.body.link.cancelledPlaceRequestCount).toBe(1);
  expect(unlinked.body.link.linkingGrantsJourneySharing).toBe(false);

  const denied = await authenticated(
    state.caretaker.accessToken,
    'get',
    `/api/destinations?travellerId=${state.traveller.user.id}`,
  );
  expect(denied.status).toBe(404);

  const [rows] = await getPool().execute(
    'SELECT status, cancellation_reason FROM place_requests WHERE id = ?',
    [pending.body.placeRequest.id],
  );
  expect(rows[0]).toEqual({ status: 'cancelled', cancellation_reason: 'link_unlinked' });
});
