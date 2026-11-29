const dotenv = require('dotenv');

dotenv.config({ quiet: true });

function toNumber(value, fallback) {
  const parsed = Number.parseInt(value, 10);
  return Number.isNaN(parsed) ? fallback : parsed;
}

const env = {
  nodeEnv: process.env.NODE_ENV || 'development',
  host: process.env.HOST || '127.0.0.1',
  port: toNumber(process.env.PORT, 3000),
  corsOrigins: (process.env.CORS_ORIGINS || '')
    .split(',')
    .map((origin) => origin.trim())
    .filter(Boolean),
  db: {
    host: process.env.DB_HOST || '127.0.0.1',
    port: toNumber(process.env.DB_PORT, 3306),
    name: process.env.DB_NAME || 'sarthi',
    user: process.env.DB_USER || 'sarthi_app',
    password: process.env.DB_PASSWORD || '',
    connectionLimit: toNumber(process.env.DB_CONNECTION_LIMIT, 10),
  },
};

module.exports = env;
