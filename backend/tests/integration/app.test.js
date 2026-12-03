const express = require('express');
const request = require('supertest');
const AppError = require('../../src/utils/app-error');
const errorHandler = require('../../src/middleware/error.middleware');
const { applySecurity } = require('../../src/middleware/security.middleware');

jest.mock('../../src/config/env', () => ({
  nodeEnv: 'test', host: '127.0.0.1', port: 3000,
  corsOrigins: ['http://localhost:4200'],
}));

const app = require('../../src/app');

test('health responds with exact JSON and security headers', async () => {
  const response = await request(app).get('/api/health');
  expect(response.status).toBe(200);
  expect(response.headers['content-type']).toMatch(/application\/json/);
  expect(response.body).toEqual({ success: true, message: 'Sarthi API is running', status: 'healthy' });
  expect(response.headers['content-security-policy']).toBeDefined();
  expect(response.headers['x-content-type-options']).toBe('nosniff');
  expect(response.headers['x-powered-by']).toBeUndefined();
  expect(response.headers['access-control-allow-origin']).toBeUndefined();
});

test('allows configured browser origin and preflight', async () => {
  const origin = 'http://localhost:4200';
  const response = await request(app).get('/api/health').set('Origin', origin);
  expect(response.status).toBe(200);
  expect(response.headers['access-control-allow-origin']).toBe(origin);
  const preflight = await request(app).options('/api/health')
    .set('Origin', origin).set('Access-Control-Request-Method', 'GET');
  expect(preflight.status).toBe(204);
  expect(preflight.headers['access-control-allow-origin']).toBe(origin);
});

test('does not grant an unapproved browser origin', async () => {
  const response = await request(app).get('/api/health').set('Origin', 'https://unapproved.example');
  expect(response.status).toBe(200);
  expect(response.headers['access-control-allow-origin']).toBeUndefined();
});

test('unknown routes return standardized secure JSON', async () => {
  const response = await request(app).get('/api/unknown');
  expect(response.status).toBe(404);
  expect(response.body).toEqual({ success: false, message: 'Endpoint not found', code: 'NOT_FOUND' });
  expect(response.headers['content-type']).toMatch(/application\/json/);
  expect(response.headers['content-security-policy']).toBeDefined();
  expect(response.headers['x-powered-by']).toBeUndefined();
});

test('malformed JSON returns safe 400 JSON', async () => {
  const response = await request(app).post('/api/health').set('Content-Type', 'application/json').send('{bad');
  expect(response.status).toBe(400);
  expect(response.body).toEqual({ success: false, message: 'Invalid JSON request body', code: 'INVALID_JSON' });
  expect(response.headers['content-security-policy']).toBeDefined();
  expect(JSON.stringify(response.body)).not.toMatch(/stack|SyntaxError|\{bad/);
});

test('oversized JSON returns safe 413 JSON', async () => {
  const response = await request(app).post('/api/health').send({ data: 'x'.repeat(110000) });
  expect(response.status).toBe(413);
  expect(response.body).toEqual({ success: false, message: 'Request body is too large', code: 'PAYLOAD_TOO_LARGE' });
  expect(response.headers['content-security-policy']).toBeDefined();
});

function isolatedErrorApp(error) {
  const harness = express();
  applySecurity(harness);
  harness.get('/failure', async () => { throw error; });
  harness.use(errorHandler);
  return harness;
}

test('expected async AppError retains its safe status and code', async () => {
  const response = await request(isolatedErrorApp(
    new AppError(422, 'Please check the request', 'VALIDATION_ERROR'),
  )).get('/failure');
  expect(response.status).toBe(422);
  expect(response.body).toEqual({ success: false, message: 'Please check the request', code: 'VALIDATION_ERROR' });
  expect(response.headers['content-security-policy']).toBeDefined();
});

test('unexpected async errors expose no internal details', async () => {
  const logger = jest.spyOn(console, 'error').mockImplementation(() => {});
  try {
    const response = await request(isolatedErrorApp(new Error('secret-token-internal'))).get('/failure');
    expect(response.status).toBe(500);
    expect(response.body).toEqual({ success: false, message: 'Internal server error', code: 'INTERNAL_SERVER_ERROR' });
    expect(JSON.stringify(response.body)).not.toMatch(/secret-token|stack/);
    expect(logger).toHaveBeenCalledWith('Unexpected API error (INTERNAL_SERVER_ERROR)');
    expect(response.headers['content-security-policy']).toBeDefined();
  } finally {
    logger.mockRestore();
  }
});
