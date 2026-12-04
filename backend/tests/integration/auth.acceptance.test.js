const jwt = require('jsonwebtoken');
const request = require('supertest');
const { closePool, getPool } = require('../../src/config/database-pool');
const { loadAuthConfig } = require('../../src/config/auth');

if (process.env.NODE_ENV !== 'test' || process.env.DB_NAME !== 'sarthi_auth_test') {
  throw new Error('Authentication acceptance tests require sarthi_auth_test.');
}

const app = require('../../src/app');
const password = 'calm river window garden';
let sequence = 0;

function nextEmail(label = 'person') {
  sequence += 1;
  return `${label}.${sequence}@auth-test.sarthi.invalid`;
}

function registerBody(overrides = {}) {
  return {
    role: 'traveller',
    displayName: 'Authentication Test Person',
    email: nextEmail(),
    password,
    deviceLabel: 'Jest acceptance test',
    ...overrides,
  };
}

function expectNoStore(response) {
  expect(response.headers['cache-control']).toContain('no-store');
  expect(response.headers.pragma).toBe('no-cache');
}

function expectSafeUser(user, role) {
  expect(user).toEqual(expect.objectContaining({
    id: expect.stringMatching(/^[1-9]\d*$/),
    role,
    displayName: expect.any(String),
    accountStatus: 'active',
    contactVerified: false,
    verifiedAt: null,
  }));
  expect(user).not.toHaveProperty('password_hash');
  expect(user).not.toHaveProperty('token_hash');
}

async function register(overrides = {}) {
  return request(app).post('/api/auth/register').send(registerBody(overrides));
}

beforeAll(async () => {
  const pool = getPool();
  const [database] = await pool.query('SELECT DATABASE() AS name');
  expect(database[0].name).toBe('sarthi_auth_test');
  await pool.query('DELETE FROM auth_refresh_sessions');
  await pool.query('DELETE FROM user_preferences');
  await pool.query('DELETE FROM users');
});

afterAll(async () => {
  await closePool();
});

test('registers traveller and caretaker accounts with safe persisted responses', async () => {
  const travellerEmail = nextEmail('traveller').toUpperCase();
  const traveller = await register({ email: `  ${travellerEmail}  ` });
  expect(traveller.status).toBe(201);
  expect(traveller.body.success).toBe(true);
  expect(traveller.body.message).toBe('Account created');
  expect(traveller.body.tokenType).toBe('Bearer');
  expect(traveller.body.accessTokenExpiresIn).toBe(900);
  expectSafeUser(traveller.body.user, 'traveller');
  expect(traveller.body.user.email).toBe(travellerEmail.toLowerCase());
  expectNoStore(traveller);

  const caretaker = await register({
    role: 'caretaker',
    email: undefined,
    mobile: '+9779812345601',
    displayName: 'Test Caretaker',
  });
  expect(caretaker.status).toBe(201);
  expectSafeUser(caretaker.body.user, 'caretaker');
  expect(caretaker.body.user.mobile).toBe('+9779812345601');

  const [rows] = await getPool().execute(
    `SELECT u.role, u.email, u.phone_e164, u.account_status,
            p.locale, COUNT(s.id) AS session_count
       FROM users u
       JOIN user_preferences p ON p.user_id = u.id
       JOIN auth_refresh_sessions s ON s.user_id = u.id
      WHERE u.id IN (?, ?)
      GROUP BY u.id, u.role, u.email, u.phone_e164, u.account_status, p.locale
      ORDER BY u.role`,
    [traveller.body.user.id, caretaker.body.user.id],
  );
  expect(rows).toHaveLength(2);
  expect(rows.every((row) => row.account_status === 'active')).toBe(true);
  expect(rows.every((row) => row.locale === 'en')).toBe(true);
  expect(rows.every((row) => Number(row.session_count) === 1)).toBe(true);
});

test.each([
  [{ role: 'helper' }, 'VALIDATION_ERROR'],
  [{ email: 'not-an-email' }, 'VALIDATION_ERROR'],
  [{ email: undefined, mobile: '9812345678' }, 'VALIDATION_ERROR'],
  [{ password: 'too short' }, 'PASSWORD_TOO_SHORT'],
  [{ password: 'x'.repeat(73) }, 'PASSWORD_TOO_LONG'],
  [{ password: 'password123456789' }, 'PASSWORD_COMPROMISED'],
  [{ accountStatus: 'active' }, 'VALIDATION_ERROR'],
])('rejects invalid registration without weakening the contract: %j', async (override, code) => {
  const response = await register(override);
  expect(response.status).toBe(422);
  expect(response.body).toEqual(expect.objectContaining({ success: false, code }));
  expectNoStore(response);
});

test('rejects duplicate normalized email and mobile identifiers', async () => {
  const email = nextEmail('duplicate');
  const mobile = '+9779812345602';
  expect((await register({ email, mobile })).status).toBe(201);
  for (const body of [
    { email: email.toUpperCase(), mobile: undefined },
    { email: nextEmail('other'), mobile },
  ]) {
    const response = await register(body);
    expect(response.status).toBe(409);
    expect(response.body.code).toBe('ACCOUNT_IDENTIFIER_EXISTS');
  }
});

test('logs in with normalized email and returns the persisted role and user', async () => {
  const email = nextEmail('login');
  const created = await register({ role: 'caretaker', email });
  expect(created.status).toBe(201);
  const response = await request(app).post('/api/auth/login').send({
    identifier: `  ${email.toUpperCase()}  `,
    password,
  });
  expect(response.status).toBe(200);
  expect(response.body.message).toBe('Login successful');
  expectSafeUser(response.body.user, 'caretaker');
  expect(response.body.user.id).toBe(created.body.user.id);
  expectNoStore(response);
});

test('keeps failed login responses generic', async () => {
  const email = nextEmail('failure');
  await register({ email });
  for (const body of [
    { identifier: email, password: 'wrong but long enough' },
    { identifier: nextEmail('missing'), password },
  ]) {
    const response = await request(app).post('/api/auth/login').send(body);
    expect(response.status).toBe(401);
    expect(response.body).toEqual({
      success: false,
      message: 'Email/mobile number or password is incorrect',
      code: 'AUTHENTICATION_FAILED',
    });
    expectNoStore(response);
  }
});

test('requires a valid active access-token session for /me', async () => {
  const created = await register({ email: nextEmail('me') });
  const valid = await request(app)
    .get('/api/auth/me')
    .set('Authorization', `Bearer ${created.body.accessToken}`);
  expect(valid.status).toBe(200);
  expect(valid.body.user.id).toBe(created.body.user.id);
  expectSafeUser(valid.body.user, 'traveller');
  expectNoStore(valid);

  const missing = await request(app).get('/api/auth/me');
  expect(missing.status).toBe(401);
  expect(missing.body.code).toBe('ACCESS_TOKEN_INVALID');

  const payload = jwt.decode(created.body.accessToken);
  const config = loadAuthConfig();
  const expired = jwt.sign(
    { role: payload.role, sid: payload.sid },
    config.accessTokenSecret,
    {
      algorithm: config.algorithm,
      audience: config.audience,
      issuer: config.issuer,
      subject: payload.sub,
      jwtid: 'expired-auth-acceptance-token',
      expiresIn: -1,
    },
  );
  const expiredResponse = await request(app)
    .get('/api/auth/me')
    .set('Authorization', `Bearer ${expired}`);
  expect(expiredResponse.status).toBe(401);
  expect(expiredResponse.body.code).toBe('ACCESS_TOKEN_INVALID');
});

test('rotates refresh tokens and reuse revokes the family', async () => {
  const created = await register({ email: nextEmail('rotation') });
  const rotated = await request(app).post('/api/auth/refresh').send({
    refreshToken: created.body.refreshToken,
  });
  expect(rotated.status).toBe(200);
  expect(rotated.body.refreshToken).not.toBe(created.body.refreshToken);
  expect(rotated.body.user.id).toBe(created.body.user.id);

  const reused = await request(app).post('/api/auth/refresh').send({
    refreshToken: created.body.refreshToken,
  });
  expect(reused.status).toBe(401);
  expect(reused.body.code).toBe('REFRESH_TOKEN_INVALID');

  const revokedNewToken = await request(app)
    .get('/api/auth/me')
    .set('Authorization', `Bearer ${rotated.body.accessToken}`);
  expect(revokedNewToken.status).toBe(401);
});

test('concurrent refresh reuse allows at most one rotation and revokes the family', async () => {
  const created = await register({ email: nextEmail('concurrent') });
  const responses = await Promise.all([
    request(app).post('/api/auth/refresh').send({ refreshToken: created.body.refreshToken }),
    request(app).post('/api/auth/refresh').send({ refreshToken: created.body.refreshToken }),
  ]);
  expect(responses.map((response) => response.status).sort()).toEqual([200, 401]);
  const winner = responses.find((response) => response.status === 200);
  const me = await request(app)
    .get('/api/auth/me')
    .set('Authorization', `Bearer ${winner.body.accessToken}`);
  expect(me.status).toBe(401);
});

test('logout revokes the current family and rejects the old access token', async () => {
  const created = await register({ email: nextEmail('logout') });
  const logout = await request(app)
    .post('/api/auth/logout')
    .set('Authorization', `Bearer ${created.body.accessToken}`)
    .send({});
  expect(logout.status).toBe(200);
  expect(logout.body).toEqual({ success: true, message: 'Current session logged out' });
  expectNoStore(logout);
  const me = await request(app)
    .get('/api/auth/me')
    .set('Authorization', `Bearer ${created.body.accessToken}`);
  expect(me.status).toBe(401);
});

test('logout-all revokes every session belonging to the account only', async () => {
  const email = nextEmail('logout-all');
  const first = await register({ email });
  const second = await request(app).post('/api/auth/login').send({ identifier: email, password });
  const other = await register({ email: nextEmail('other-account') });
  const response = await request(app)
    .post('/api/auth/logout-all')
    .set('Authorization', `Bearer ${second.body.accessToken}`)
    .send({});
  expect(response.status).toBe(200);
  for (const token of [first.body.accessToken, second.body.accessToken]) {
    const me = await request(app).get('/api/auth/me').set('Authorization', `Bearer ${token}`);
    expect(me.status).toBe(401);
  }
  const otherMe = await request(app)
    .get('/api/auth/me')
    .set('Authorization', `Bearer ${other.body.accessToken}`);
  expect(otherMe.status).toBe(200);
});

test('login rate limiting returns Retry-After after five identifier failures', async () => {
  const email = nextEmail('rate-limit');
  await register({ email });
  for (let attempt = 0; attempt < 5; attempt += 1) {
    const failure = await request(app).post('/api/auth/login').send({
      identifier: email,
      password: 'wrong but long enough',
    });
    expect(failure.status).toBe(401);
  }
  const limited = await request(app).post('/api/auth/login').send({
    identifier: email,
    password,
  });
  expect(limited.status).toBe(429);
  expect(limited.body.code).toBe('LOGIN_RATE_LIMITED');
  expect(Number(limited.headers['retry-after'])).toBeGreaterThan(0);
  expectNoStore(limited);
});
