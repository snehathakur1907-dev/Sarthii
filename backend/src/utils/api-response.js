function sendSuccess(response, statusCode, message, data = {}) {
  return response.status(statusCode).json({ success: true, message, ...data });
}

function sendError(response, statusCode, message, code) {
  return response.status(statusCode).json({ success: false, message, code });
}

module.exports = { sendSuccess, sendError };
