const mockCreatePool = jest.fn();
const mockLoadDatabaseConfig = jest.fn();

jest.mock('mysql2/promise', () => ({ createPool: mockCreatePool }));
jest.mock('../../src/config/database', () => ({ loadDatabaseConfig: mockLoadDatabaseConfig }));

const { getPool, withConnection, closePool } = require('../../src/config/database-pool');

const config = {
  host: 'db.internal',
  port: 3307,
  database: 'sarthi',
  user: 'sarthi_app',
  password: 'synthetic-test-password',
  connectionLimit: 7,
  connectTimeout: 4500,
  tls: {
    rejectUnauthorized: true,
    ca: '-----BEGIN CERTIFICATE-----\nsynthetic\n-----END CERTIFICATE-----',
    mode: 'verify_ca',
  },
};

let mockPool;

beforeEach(() => {
  mockPool = {
    getConnection: jest.fn(),
    end: jest.fn().mockResolvedValue(undefined),
  };
  mockLoadDatabaseConfig.mockReturnValue(config);
  mockCreatePool.mockReturnValue(mockPool);
});

afterEach(async () => {
  try {
    await closePool();
  } catch {
    // Individual tests assert sanitized shutdown failures.
  }
  jest.clearAllMocks();
});

test('does not create a pool when the module is imported', () => {
  expect(mockCreatePool).not.toHaveBeenCalled();
  expect(mockLoadDatabaseConfig).not.toHaveBeenCalled();
});

test('creates one lazy pool with the validated configuration', () => {
  expect(getPool()).toBe(mockPool);
  expect(mockCreatePool).toHaveBeenCalledWith({
    host: 'db.internal',
    port: 3307,
    database: 'sarthi',
    user: 'sarthi_app',
    password: 'synthetic-test-password',
    waitForConnections: true,
    connectionLimit: 7,
    queueLimit: 0,
    connectTimeout: 4500,
    ssl: {
      rejectUnauthorized: true,
      ca: '-----BEGIN CERTIFICATE-----\nsynthetic\n-----END CERTIFICATE-----',
      checkServerIdentity: expect.any(Function),
    },
    charset: 'utf8mb4',
    timezone: 'Z',
  });
});

test('reuses the same pool instance', () => {
  expect(getPool()).toBe(getPool());
  expect(mockCreatePool).toHaveBeenCalledTimes(1);
});

test('acquires and always releases a connection', async () => {
  const connection = {
    query: jest.fn().mockResolvedValue(undefined),
    release: jest.fn(),
  };
  mockPool.getConnection.mockResolvedValue(connection);
  await expect(withConnection(async (received) => {
    expect(received).toBe(connection);
    return 'result';
  })).resolves.toBe('result');
  expect(connection.query).toHaveBeenCalledWith("SET time_zone = '+00:00'");
  expect(connection.release).toHaveBeenCalledTimes(1);
});

test('releases a connection when an operation fails', async () => {
  const connection = {
    query: jest.fn().mockResolvedValue(undefined),
    release: jest.fn(),
  };
  mockPool.getConnection.mockResolvedValue(connection);
  await expect(withConnection(async () => { throw new Error('operation failed'); }))
    .rejects.toThrow('operation failed');
  expect(connection.release).toHaveBeenCalledTimes(1);
});

test('releases and sanitizes a connection whose UTC setup fails', async () => {
  const connection = {
    query: jest.fn().mockRejectedValue(new Error(config.password)),
    release: jest.fn(),
  };
  mockPool.getConnection.mockResolvedValue(connection);

  await expect(withConnection(() => {})).rejects.toThrow(
    'Database connection acquisition failed.',
  );
  expect(connection.release).toHaveBeenCalledTimes(1);
});

test('rejects a missing operation before acquiring a connection', async () => {
  await expect(withConnection()).rejects.toThrow('A database operation function is required.');
  expect(mockCreatePool).not.toHaveBeenCalled();
});

test('sanitizes pool initialization and acquisition failures', async () => {
  const logger = jest.spyOn(console, 'error').mockImplementation(() => {});
  try {
    mockCreatePool.mockImplementationOnce(() => { throw new Error(config.password); });
    try {
      getPool();
      throw new Error('Expected pool initialization failure.');
    } catch (error) {
      expect(error.message).toBe('Database pool initialization failed.');
      expect(error.message).not.toContain(config.password);
    }

    mockPool.getConnection.mockRejectedValueOnce(new Error(config.password));
    try {
      await withConnection(() => {});
      throw new Error('Expected connection acquisition failure.');
    } catch (error) {
      expect(error.message).toBe('Database connection acquisition failed.');
      expect(error.message).not.toContain(config.password);
    }
    expect(logger).not.toHaveBeenCalled();
  } finally {
    logger.mockRestore();
  }
});

test('shuts down safely and permits later lazy recreation', async () => {
  getPool();
  await expect(closePool()).resolves.toBe(true);
  expect(mockPool.end).toHaveBeenCalledTimes(1);
  await expect(closePool()).resolves.toBe(false);

  const replacementPool = { getConnection: jest.fn(), end: jest.fn() };
  mockCreatePool.mockReturnValue(replacementPool);
  expect(getPool()).toBe(replacementPool);
});

test('sanitizes shutdown failures and clears the failed pool', async () => {
  getPool();
  mockPool.end.mockRejectedValueOnce(new Error(config.password));
  await expect(closePool()).rejects.toThrow('Database pool shutdown failed.');
  await expect(closePool()).resolves.toBe(false);
});
