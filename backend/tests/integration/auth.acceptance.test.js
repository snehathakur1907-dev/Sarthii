const jwt = require('jsonwebtoken');
const crypto = require('node:crypto');
const request = require('supertest');
const { closePool, getPool } = require('../../src/config/database-pool');
const { loadAuthConfig } = require('../../src/config/auth');

jest.mock('../../src/services/email.service', () => ({
  sendPasswordResetOtp: jest.fn().mockResolvedValue({ providerId: 'test-message-id' }),
}));
const { sendPasswordResetOtp } = require('../../src/services/email.service');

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
  await pool.query('DELETE FROM password_reset_requests');
  await pool.query('DELETE FROM auth_refresh_sessions');
  await pool.query('DELETE FROM user_preferences');
  await pool.query('DELETE FROM users');
});

afterEach(() => {
  sendPasswordResetOtp.mockReset();
  sendPasswordResetOtp.mockResolvedValue({ providerId: 'test-message-id' });
  jest.restoreAllMocks();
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
  [{ password: 'short12' }, 'PASSWORD_TOO_SHORT'],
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

test.each(['traveller', 'caretaker'])('resets a %s password, consumes authorization, and revokes sessions', async (role) => {
  const email = nextEmail(`reset-${role}`);
  const created = await register({ role, email });
  jest.spyOn(crypto, 'randomInt').mockReturnValue(123456);
  const requested = await request(app).post('/api/auth/password-reset/request').send({
    role,
    email,
    locale: role === 'traveller' ? 'en' : 'ne',
  });
  expect(requested.status).toBe(202);
  expect(requested.body).not.toHaveProperty('emailDispatched');
  expect(sendPasswordResetOtp).toHaveBeenCalledWith(expect.objectContaining({
    toEmail: email,
    otp: '123456',
  }));

  const verified = await request(app).post('/api/auth/password-reset/verify').send({
    role,
    email,
    otp: '123456',
  });
  expect(verified.status).toBe(200);
  expect(verified.body.resetAuthorization).toMatch(/^[A-Za-z0-9_-]{43}$/);

  const newPassword = 'another calm secure passphrase';
  const completed = await request(app).post('/api/auth/password-reset/complete').send({
    resetAuthorization: verified.body.resetAuthorization,
    newPassword,
  });
  expect(completed.status).toBe(200);
  const replay = await request(app).post('/api/auth/password-reset/complete').send({
    resetAuthorization: verified.body.resetAuthorization,
    newPassword: 'yet another secure passphrase',
  });
  expect(replay.status).toBe(401);

  const oldSession = await request(app).get('/api/auth/me')
    .set('Authorization', `Bearer ${created.body.accessToken}`);
  expect(oldSession.status).toBe(401);
  expect((await request(app).post('/api/auth/login').send({ identifier: email, password })).status).toBe(401);
  expect((await request(app).post('/api/auth/login').send({ identifier: email, password: newPassword })).status).toBe(200);
});

test('resend invalidates the previous OTP and enforces the cooldown', async () => {
  const email = nextEmail('resend');
  await register({ email });
  jest.spyOn(crypto, 'randomInt')
    .mockReturnValueOnce(111111)
    .mockReturnValueOnce(999999)
    .mockReturnValueOnce(222222);
  const body = { role: 'traveller', email, locale: 'en' };
  expect((await request(app).post('/api/auth/password-reset/request').send(body)).status).toBe(202);
  const early = await request(app).post('/api/auth/password-reset/resend').send(body);
  expect(early.status).toBe(429);
  expect(early.body.code).toBe('PASSWORD_RESET_COOLDOWN');
  expect(Number(early.headers['retry-after'])).toBeGreaterThan(0);
  await getPool().execute(
    `UPDATE password_reset_requests SET created_at = UTC_TIMESTAMP(6) - INTERVAL 61 SECOND
      WHERE identifier_hash = (SELECT identifier_hash FROM (SELECT identifier_hash FROM password_reset_requests ORDER BY id DESC LIMIT 1) x)`,
  );
  expect((await request(app).post('/api/auth/password-reset/resend').send(body)).status).toBe(202);
  expect((await request(app).post('/api/auth/password-reset/verify').send({
    role: 'traveller', email, otp: '111111',
  })).status).toBe(422);
  expect((await request(app).post('/api/auth/password-reset/verify').send({
    role: 'traveller', email, otp: '222222',
  })).status).toBe(200);
});

test('legacy future timestamps do not cause an hours-long recovery lockout', async () => {
  const email = nextEmail('legacy-timezone');
  await register({ email });
  jest.spyOn(crypto, 'randomInt')
    .mockReturnValueOnce(123123)
    .mockReturnValueOnce(456456);
  const body = { role: 'traveller', email, locale: 'en' };
  expect((await request(app).post('/api/auth/password-reset/request').send(body)).status).toBe(202);
  await getPool().execute(
    `UPDATE password_reset_requests SET created_at = UTC_TIMESTAMP(6) + INTERVAL 5 HOUR
      WHERE id = (SELECT id FROM (SELECT id FROM password_reset_requests ORDER BY id DESC LIMIT 1) x)`,
  );

  const retry = await request(app).post('/api/auth/password-reset/resend').send(body);
  expect(retry.status).toBe(202);
});

test('expires OTPs and blocks the fifth incorrect verification attempt', async () => {
  const email = nextEmail('attempts');
  await register({ email });
  jest.spyOn(crypto, 'randomInt').mockReturnValue(333333);
  await request(app).post('/api/auth/password-reset/request').send({ role: 'traveller', email, locale: 'en' });
  for (let attempt = 1; attempt <= 5; attempt += 1) {
    const response = await request(app).post('/api/auth/password-reset/verify').send({
      role: 'traveller', email, otp: '000000',
    });
    expect(response.status).toBe(attempt === 5 ? 429 : 422);
    if (attempt === 5) expect(response.body.code).toBe('PASSWORD_RESET_ATTEMPTS_EXCEEDED');
  }

  const expiredEmail = nextEmail('expired');
  await register({ email: expiredEmail });
  jest.spyOn(crypto, 'randomInt').mockReturnValue(444444);
  await request(app).post('/api/auth/password-reset/request').send({ role: 'traveller', email: expiredEmail, locale: 'en' });
  await getPool().execute(
    `UPDATE password_reset_requests SET otp_expires_at = UTC_TIMESTAMP(6) - INTERVAL 1 SECOND
      WHERE id = (SELECT id FROM (SELECT id FROM password_reset_requests ORDER BY id DESC LIMIT 1) x)`,
  );
  const expired = await request(app).post('/api/auth/password-reset/verify').send({
    role: 'traveller', email: expiredEmail, otp: '444444',
  });
  expect(expired.status).toBe(422);
  expect(expired.body.code).toBe('PASSWORD_RESET_CODE_EXPIRED');
});

test('keeps unknown accounts generic and makes provider failures unusable', async () => {
  const unknown = await request(app).post('/api/auth/password-reset/request').send({
    role: 'traveller', email: nextEmail('unknown'), locale: 'en',
  });
  expect(unknown.status).toBe(202);
  expect(sendPasswordResetOtp).not.toHaveBeenCalled();

  const email = nextEmail('provider-failure');
  await register({ email });
  jest.spyOn(crypto, 'randomInt').mockReturnValue(555555);
  sendPasswordResetOtp.mockRejectedValueOnce(new Error('provider rejected'));
  const failed = await request(app).post('/api/auth/password-reset/request').send({
    role: 'traveller', email, locale: 'en',
  });
  expect(failed.status).toBe(202);
  expect(failed.body.message).toContain('If the account');
  const verify = await request(app).post('/api/auth/password-reset/verify').send({
    role: 'traveller', email, otp: '555555',
  });
  expect(verify.status).toBe(422);
  const [rows] = await getPool().execute(
    'SELECT email_status, otp_hash FROM password_reset_requests ORDER BY id DESC LIMIT 1',
  );
  expect(rows[0].email_status).toBe('failed');
  expect(rows[0].otp_hash).toBeNull();
});

test('wrong-role recovery cannot invalidate the matching account OTP', async () => {
  const email = nextEmail('role-isolation');
  await register({ role: 'traveller', email });
  jest.spyOn(crypto, 'randomInt').mockReturnValueOnce(666666).mockReturnValueOnce(777777);
  await request(app).post('/api/auth/password-reset/request').send({
    role: 'traveller', email, locale: 'en',
  });
  await request(app).post('/api/auth/password-reset/request').send({
    role: 'caretaker', email, locale: 'en',
  });
  const verified = await request(app).post('/api/auth/password-reset/verify').send({
    role: 'traveller', email, otp: '666666',
  });
  expect(verified.status).toBe(200);
});
