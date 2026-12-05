const dotenv = require('dotenv');
const path = require('path');

jest.mock('dotenv', () => ({ config: jest.fn() }));

const keys = ['NODE_ENV', 'HOST', 'PORT', 'CORS_ORIGINS', 'ALLOW_UNVERIFIED_REGISTRATION'];
const original = Object.fromEntries(keys.map((key) => [key, process.env[key]]));

function loadConfig(values = {}) {
  for (const key of keys) delete process.env[key];
  Object.assign(process.env, values);
  let config;
  jest.isolateModules(() => { config = require('../../src/config/env'); });
  return config;
}

afterEach(() => {
  for (const key of keys) {
    if (original[key] === undefined) delete process.env[key];
    else process.env[key] = original[key];
  }
});

test('uses safe local development defaults without reading .env', () => {
  expect(loadConfig()).toEqual({
    nodeEnv: 'development', host: '127.0.0.1', port: 3000, corsOrigins: [],
    allowUnverifiedRegistration: false,
  });
  expect(dotenv.config).toHaveBeenCalledWith({
    path: path.resolve(__dirname, '../../.env'), quiet: true, override: false,
  });
});

test('allows unverified registration only with an explicit "true" value', () => {
  expect(loadConfig({ ALLOW_UNVERIFIED_REGISTRATION: 'true' }).allowUnverifiedRegistration).toBe(true);
  expect(loadConfig({ ALLOW_UNVERIFIED_REGISTRATION: 'false' }).allowUnverifiedRegistration).toBe(false);
});

test.each(['TRUE', 'yes', '1', ''])('rejects invalid ALLOW_UNVERIFIED_REGISTRATION %s', (value) => {
  expect(() => loadConfig({ ALLOW_UNVERIFIED_REGISTRATION: value }))
    .toThrow('Invalid ALLOW_UNVERIFIED_REGISTRATION');
});

test('external values override defaults', () => {
  expect(loadConfig({ NODE_ENV: 'test', HOST: 'localhost', PORT: '3101' })).toMatchObject({
    nodeEnv: 'test', host: 'localhost', port: 3101,
  });
});

test.each(['0', '65536', 'abc', '3000.5', '-1'])('rejects invalid port %s', (port) => {
  expect(() => loadConfig({ PORT: port })).toThrow('Invalid PORT');
});

test('rejects invalid NODE_ENV and non-loopback local host', () => {
  expect(() => loadConfig({ NODE_ENV: 'staging' })).toThrow('Invalid NODE_ENV');
  expect(() => loadConfig({ HOST: '0.0.0.0' })).toThrow('loopback');
});

test('production requires explicit host and port', () => {
  expect(() => loadConfig({ NODE_ENV: 'production' })).toThrow('explicit HOST and PORT');
  expect(loadConfig({ NODE_ENV: 'production', HOST: '0.0.0.0', PORT: '8080' })).toMatchObject({
    host: '0.0.0.0', port: 8080,
  });
});

test('valid CORS origins are deduplicated', () => {
  expect(loadConfig({ CORS_ORIGINS: 'http://localhost:4200, http://localhost:4200' }).corsOrigins)
    .toEqual(['http://localhost:4200']);
});

test.each(['not-a-url', 'http://localhost:4200/', 'file:///tmp/test'])('rejects invalid origin %s', (origin) => {
  expect(() => loadConfig({ CORS_ORIGINS: origin })).toThrow('Invalid CORS_ORIGINS');
});

test('production permits HTTPS origins and rejects HTTP', () => {
  const production = { NODE_ENV: 'production', HOST: '0.0.0.0', PORT: '8080' };
  expect(loadConfig({ ...production, CORS_ORIGINS: 'https://example.com' }).corsOrigins)
    .toEqual(['https://example.com']);
  expect(() => loadConfig({ ...production, CORS_ORIGINS: 'http://example.com' }))
    .toThrow('Invalid CORS_ORIGINS');
});
