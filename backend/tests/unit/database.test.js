jest.mock('../../src/config/load-env', () => ({}));

const { loadDatabaseConfig } = require('../../src/config/database');

const required = {
  DB_USER: 'sarthi_app',
  DB_PASSWORD: 'synthetic-test-password',
};

test('uses safe non-sensitive defaults', () => {
  expect(loadDatabaseConfig(required)).toEqual({
    host: '127.0.0.1',
    port: 3306,
    database: 'sarthi',
    user: 'sarthi_app',
    password: 'synthetic-test-password',
    connectionLimit: 10,
    connectTimeout: 10000,
    tls: null,
  });
});

test('accepts validated external database settings', () => {
  expect(loadDatabaseConfig({
    DB_HOST: 'db.internal',
    DB_PORT: '3307',
    DB_NAME: 'sarthi_test',
    DB_USER: 'sarthi_app',
    DB_PASSWORD: ' synthetic password ',
    DB_CONNECTION_LIMIT: '7',
    DB_CONNECT_TIMEOUT: '4500',
  })).toEqual({
    host: 'db.internal',
    port: 3307,
    database: 'sarthi_test',
    user: 'sarthi_app',
    password: ' synthetic password ',
    connectionLimit: 7,
    connectTimeout: 4500,
    tls: null,
  });
});

test('requires verified TLS for production and decodes a provider CA', () => {
  const ca = '-----BEGIN CERTIFICATE-----\nsynthetic\n-----END CERTIFICATE-----';
  const config = loadDatabaseConfig({
    ...required,
    NODE_ENV: 'production',
    DB_SSL_MODE: 'verify_ca',
    DB_SSL_CA_BASE64: Buffer.from(ca).toString('base64'),
  });
  expect(config.tls).toEqual({ rejectUnauthorized: true, ca, mode: 'verify_ca' });
});

test.each(['disabled', 'required'])(
  'rejects %s database TLS in production',
  (mode) => {
    expect(() => loadDatabaseConfig({
      ...required,
      NODE_ENV: 'production',
      DB_SSL_MODE: mode,
    })).toThrow('Production database connections require certificate verification.');
  },
);

test.each([
  [{ ...required, DB_USER: undefined }, 'DB_USER is required.'],
  [{ ...required, DB_PASSWORD: undefined }, 'DB_PASSWORD is required.'],
  [{ ...required, DB_PASSWORD: '   ' }, 'DB_PASSWORD is required.'],
])('rejects missing required runtime credentials', (environment, message) => {
  expect(() => loadDatabaseConfig(environment)).toThrow(message);
});

test.each(['root', ' ROOT ', 'migration_admin'])('rejects inappropriate runtime user %s', (user) => {
  expect(() => loadDatabaseConfig({ ...required, DB_USER: user }))
    .toThrow('DB_USER must be the restricted sarthi_app account.');
});

test.each(['0', '65536', 'abc', '3306.5', '-1'])('rejects invalid DB_PORT %s', (port) => {
  expect(() => loadDatabaseConfig({ ...required, DB_PORT: port })).toThrow('Invalid DB_PORT');
});

test.each(['0', '101', 'abc', '1.5'])('rejects invalid DB_CONNECTION_LIMIT %s', (limit) => {
  expect(() => loadDatabaseConfig({ ...required, DB_CONNECTION_LIMIT: limit }))
    .toThrow('Invalid DB_CONNECTION_LIMIT');
});

test.each(['0', '120001', 'abc', '1.5'])('rejects invalid DB_CONNECT_TIMEOUT %s', (timeout) => {
  expect(() => loadDatabaseConfig({ ...required, DB_CONNECT_TIMEOUT: timeout }))
    .toThrow('Invalid DB_CONNECT_TIMEOUT');
});

test('rejects invalid host and database name without exposing the password', () => {
  const secret = 'do-not-expose-this-password';
  for (const environment of [
    { ...required, DB_PASSWORD: secret, DB_HOST: 'bad host' },
    { ...required, DB_PASSWORD: secret, DB_NAME: 'bad-name' },
  ]) {
    try {
      loadDatabaseConfig(environment);
      throw new Error('Expected configuration rejection.');
    } catch (error) {
      expect(error.message).not.toContain(secret);
    }
  }
});
