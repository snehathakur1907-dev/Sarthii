const AppError = require('../../src/utils/app-error');
const {
  checkDatabaseReadiness,
  DEFAULT_READINESS_TIMEOUT_MS,
} = require('../../src/services/database-readiness.service');

function createHarness() {
  const connection = {
    query: jest.fn().mockResolvedValue([[{ connection_test: 1 }], []]),
    release: jest.fn(),
  };
  const pool = { getConnection: jest.fn().mockResolvedValue(connection) };
  return { connection, pool };
}

function expectUnavailable(error, secret = '') {
  expect(error).toBeInstanceOf(AppError);
  expect(error).toMatchObject({
    statusCode: 503,
    message: 'Database unavailable',
    code: 'DATABASE_UNAVAILABLE',
    isOperational: true,
  });
  expect(error.message).not.toContain(secret);
}

test('performs a bounded successful readiness query and releases the connection', async () => {
  const { connection, pool } = createHarness();
  await expect(checkDatabaseReadiness({ pool })).resolves.toBeUndefined();
  expect(connection.query).toHaveBeenCalledWith({
    sql: 'SELECT 1 AS connection_test',
    timeout: expect.any(Number),
  });
  expect(connection.query.mock.calls[0][0].timeout).toBeLessThanOrEqual(DEFAULT_READINESS_TIMEOUT_MS);
  expect(connection.release).toHaveBeenCalledTimes(1);
});

test('sanitizes a failed connection acquisition', async () => {
  const secret = 'private-driver-authentication-error';
  const pool = { getConnection: jest.fn().mockRejectedValue(new Error(secret)) };
  try {
    await checkDatabaseReadiness({ pool });
    throw new Error('Expected readiness failure.');
  } catch (error) {
    expectUnavailable(error, secret);
  }
});

test('sanitizes a failed readiness query and releases the connection', async () => {
  const secret = 'private-query-error';
  const { connection, pool } = createHarness();
  connection.query.mockRejectedValue(new Error(secret));
  try {
    await checkDatabaseReadiness({ pool });
    throw new Error('Expected readiness failure.');
  } catch (error) {
    expectUnavailable(error, secret);
  }
  expect(connection.release).toHaveBeenCalledTimes(1);
});

test('rejects an unexpected readiness result and releases the connection', async () => {
  const { connection, pool } = createHarness();
  connection.query.mockResolvedValue([[{ connection_test: 0 }], []]);
  await expect(checkDatabaseReadiness({ pool })).rejects.toMatchObject({
    statusCode: 503,
    code: 'DATABASE_UNAVAILABLE',
  });
  expect(connection.release).toHaveBeenCalledTimes(1);
});

test('bounds acquisition time and releases a connection that arrives late', async () => {
  let resolveConnection;
  const connection = { release: jest.fn() };
  const pool = {
    getConnection: jest.fn(() => new Promise((resolve) => { resolveConnection = resolve; })),
  };

  await expect(checkDatabaseReadiness({ pool, timeoutMs: 5 })).rejects.toMatchObject({
    statusCode: 503,
    code: 'DATABASE_UNAVAILABLE',
  });
  resolveConnection(connection);
  await new Promise((resolve) => setImmediate(resolve));
  expect(connection.release).toHaveBeenCalledTimes(1);
});
