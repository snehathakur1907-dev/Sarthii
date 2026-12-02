class AppError extends Error {
  constructor(statusCode, message, code) {
    const validStatus = Number.isInteger(statusCode) && statusCode >= 400 && statusCode <= 599;
    const validMessage = typeof message === 'string' && message.trim().length > 0;
    const validCode = typeof code === 'string' && /^[A-Z][A-Z0-9_]*$/.test(code);
    const safe = validStatus && validMessage && validCode;
    super(safe ? message : 'Internal server error');
    this.name = 'AppError';
    this.statusCode = safe ? statusCode : 500;
    this.code = safe ? code : 'INTERNAL_SERVER_ERROR';
    this.isOperational = safe;
  }
}

module.exports = AppError;
