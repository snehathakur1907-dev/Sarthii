const mockCheckDatabaseReadiness = jest.fn();

jest.mock('../../src/config/env', () => ({
  nodeEnv: 'test', host: '127.0.0.1', port: 3000, corsOrigins: [],
}));
jest.mock('../../src/services/database-readiness.service', () => ({
  checkDatabaseReadiness: mockCheckDatabaseReadiness,
}));

const request = require('supertest');
const AppError = require('../../src/utils/app-error');
const app = require('../../src/app');

beforeEach(() => {
  mockCheckDatabaseReadiness.mockResolvedValue(undefined);
});

test('readiness returns exact HTTP 200 JSON with security headers', async () => {
  const response = await request(app).get('/api/ready');
  expect(response.status).toBe(200);
  expect(response.body).toEqual({
    success: true,
    message: 'Sarthi API is ready',
    status: 'ready',
  });
  expect(response.headers['content-security-policy']).toBeDefined();
  expect(response.headers['x-powered-by']).toBeUndefined();
});

test('database failure returns safe HTTP 503 while liveness remains healthy', async () => {
  mockCheckDatabaseReadiness.mockRejectedValue(new AppError(
    503, 'Database unavailable', 'DATABASE_UNAVAILABLE',
  ));

  const readiness = await request(app).get('/api/ready');
  expect(readiness.status).toBe(503);
  expect(readiness.body).toEqual({
    success: false,
    message: 'Database unavailable',
    code: 'DATABASE_UNAVAILABLE',
  });
  expect(JSON.stringify(readiness.body)).not.toMatch(/password|stack|ECONNREFUSED|127\.0\.0\.1/i);
  expect(readiness.headers['content-security-policy']).toBeDefined();

  const liveness = await request(app).get('/api/health');
  expect(liveness.status).toBe(200);
  expect(liveness.body).toEqual({
    success: true,
    message: 'Sarthi API is running',
    status: 'healthy',
  });
});

test('concurrent readiness requests are checked independently', async () => {
  let releaseChecks;
  const checksMayFinish = new Promise((resolve) => { releaseChecks = resolve; });
  mockCheckDatabaseReadiness.mockReturnValue(checksMayFinish);

  const responsesPromise = Promise.all([
    request(app).get('/api/ready'),
    request(app).get('/api/ready'),
  ]);
  for (let attempt = 0; attempt < 10 && mockCheckDatabaseReadiness.mock.calls.length < 2; attempt += 1) {
    await new Promise((resolve) => setImmediate(resolve));
  }
  releaseChecks();

  expect(mockCheckDatabaseReadiness).toHaveBeenCalledTimes(2);
  const responses = await responsesPromise;
  expect(responses.map((response) => response.status)).toEqual([200, 200]);
});
