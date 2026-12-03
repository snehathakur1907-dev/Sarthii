jest.mock('../../src/config/database-pool', () => ({
  withConnection: jest.fn(),
  closePool: jest.fn(),
}));

const { verifyDatabase } = require('../../scripts/verify-database');

function createConnection() {
  return {
    query: jest.fn()
      .mockResolvedValueOnce([[{ connection_test: 1, connection_id: 42 }], []])
      .mockResolvedValueOnce([[
        {
          database_name: 'sarthi',
          current_user_name: 'sarthi_app@127.0.0.1',
          server_version: '9.5.0',
        },
      ], []])
      .mockResolvedValueOnce([[
        { character_set_name: 'utf8mb4', collation_name: 'utf8mb4_0900_ai_ci' },
      ], []])
      .mockResolvedValueOnce([[
        { 'Grants for sarthi_app@127.0.0.1': 'GRANT USAGE ON *.* TO `sarthi_app`@`127.0.0.1`' },
        { 'Grants for sarthi_app@127.0.0.1': 'GRANT SELECT, INSERT, UPDATE, DELETE ON `sarthi`.* TO `sarthi_app`@`127.0.0.1`' },
      ], []])
      .mockResolvedValueOnce([[{ table_count: 0 }], []]),
  };
}

test('reports successful read-only verification and pool reuse', async () => {
  const firstConnection = createConnection();
  const reusedConnection = {
    query: jest.fn().mockResolvedValue([[{ connection_id: 42 }], []]),
  };
  const withConnection = jest.fn()
    .mockImplementationOnce((operation) => operation(firstConnection))
    .mockImplementationOnce((operation) => operation(reusedConnection));
  const closePool = jest.fn().mockResolvedValue(true);
  const write = jest.fn();

  await expect(verifyDatabase({ withConnection, closePool, write })).resolves.toBe(true);
  expect(withConnection).toHaveBeenCalledTimes(2);
  expect(closePool).toHaveBeenCalledTimes(1);
  expect(write).toHaveBeenCalledWith('Connection release and pool reuse: PASS');
  expect(write).toHaveBeenCalledWith('Pool shutdown: PASS');
});

test('sanitizes verification failures and still shuts down the pool', async () => {
  const privateError = 'private-driver-password-and-host-details';
  const withConnection = jest.fn().mockRejectedValue(new Error(privateError));
  const closePool = jest.fn().mockResolvedValue(true);
  const write = jest.fn();

  await expect(verifyDatabase({ withConnection, closePool, write })).resolves.toBe(false);
  expect(write).toHaveBeenCalledWith('Database verification: FAIL');
  expect(write).toHaveBeenCalledWith('Pool shutdown: PASS');
  expect(write.mock.calls.flat().join(' ')).not.toContain(privateError);
});

test('fails when pool shutdown does not complete successfully', async () => {
  const firstConnection = createConnection();
  const reusedConnection = {
    query: jest.fn().mockResolvedValue([[{ connection_id: 42 }], []]),
  };
  const withConnection = jest.fn()
    .mockImplementationOnce((operation) => operation(firstConnection))
    .mockImplementationOnce((operation) => operation(reusedConnection));
  const closePool = jest.fn().mockResolvedValue(false);
  const write = jest.fn();

  await expect(verifyDatabase({ withConnection, closePool, write })).resolves.toBe(false);
  expect(write).toHaveBeenCalledWith('Pool shutdown: FAIL');
});
