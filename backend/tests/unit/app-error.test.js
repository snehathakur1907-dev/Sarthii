const AppError = require('../../src/utils/app-error');

test('keeps a valid expected error safe and machine-readable', () => {
  const error = new AppError(422, 'Please check the request', 'VALIDATION_ERROR');
  expect(error).toBeInstanceOf(Error);
  expect(error).toMatchObject({ statusCode: 422, message: 'Please check the request',
    code: 'VALIDATION_ERROR', isOperational: true });
});

test.each([399, 600, 400.5, '404'])('normalizes invalid status %s', (status) => {
  expect(new AppError(status, 'private details', 'BAD_REQUEST')).toMatchObject({
    statusCode: 500, message: 'Internal server error', code: 'INTERNAL_SERVER_ERROR',
    isOperational: false,
  });
});

test('normalizes missing message and unstable code', () => {
  expect(new AppError(400, '', 'INVALID_JSON').isOperational).toBe(false);
  expect(new AppError(400, 'Bad request', 'bad-code').code).toBe('INTERNAL_SERVER_ERROR');
});
