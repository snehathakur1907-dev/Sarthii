const { sendSuccess } = require('../utils/api-response');

function getHealth(_request, response) {
  sendSuccess(response, 200, 'Sarthi API is running', { status: 'healthy' });
}

module.exports = { getHealth };
