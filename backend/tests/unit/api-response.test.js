const { sendSuccess, sendError } = require('../../src/utils/api-response');
const { getHealth } = require('../../src/controllers/health.controller');

function mockResponse() {
  const response = { status: jest.fn(), json: jest.fn() };
  response.status.mockReturnValue(response);
  response.json.mockReturnValue(response);
  return response;
}

test('sends a successful response with only supplied fields', () => {
  const response = mockResponse();
  sendSuccess(response, 201, 'Created', { id: 12 });
  expect(response.status).toHaveBeenCalledWith(201);
  expect(response.json).toHaveBeenCalledWith({ success: true, message: 'Created', id: 12 });
});

test('sends a stable error response', () => {
  const response = mockResponse();
  sendError(response, 404, 'Endpoint not found', 'NOT_FOUND');
  expect(response.status).toHaveBeenCalledWith(404);
  expect(response.json).toHaveBeenCalledWith({ success: false, message: 'Endpoint not found', code: 'NOT_FOUND' });
});

test('keeps the exact health response contract', () => {
  const response = mockResponse();
  getHealth({}, response);
  expect(response.status).toHaveBeenCalledWith(200);
  expect(response.json).toHaveBeenCalledWith({
    success: true, message: 'Sarthi API is running', status: 'healthy',
  });
});
