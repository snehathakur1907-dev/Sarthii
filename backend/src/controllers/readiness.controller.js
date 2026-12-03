const { checkDatabaseReadiness } = require('../services/database-readiness.service');
const { sendSuccess } = require('../utils/api-response');

async function getReadiness(_request, response) {
  await checkDatabaseReadiness();
  sendSuccess(response, 200, 'Sarthi API is ready', { status: 'ready' });
}

module.exports = { getReadiness };
