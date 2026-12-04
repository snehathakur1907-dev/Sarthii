require('./load-env');

function parseInteger(value, name, defaultValue, minimum, maximum) {
  const rawValue = value ?? String(defaultValue);
  const parsedValue = Number(rawValue);
  if (!/^\d+$/.test(rawValue) || !Number.isInteger(parsedValue) ||
      parsedValue < minimum || parsedValue > maximum) {
    throw new Error(`Invalid ${name}: use an integer from ${minimum} to ${maximum}.`);
  }
  return parsedValue;
}

function requireValue(value, name) {
  if (typeof value !== 'string' || value.trim() === '') {
    throw new Error(`${name} is required.`);
  }
  return value.trim();
}

function requirePassword(value) {
  if (typeof value !== 'string' || value.trim() === '') {
    throw new Error('DB_PASSWORD is required.');
  }
  return value;
}

function loadTlsConfig(environment) {
  const mode = environment.DB_SSL_MODE ?? 'disabled';
  if (!['disabled', 'required', 'verify_ca', 'verify_identity'].includes(mode)) {
    throw new Error(
      'Invalid DB_SSL_MODE: use disabled, required, verify_ca, or verify_identity.',
    );
  }
  const production = environment.NODE_ENV === 'production';
  if (production && !['verify_ca', 'verify_identity'].includes(mode)) {
    throw new Error('Production database connections require certificate verification.');
  }
  if (mode === 'disabled') return null;

  const encodedCa = environment.DB_SSL_CA_BASE64;
  if (['verify_ca', 'verify_identity'].includes(mode) && !encodedCa) {
    throw new Error('DB_SSL_CA_BASE64 is required when database TLS is verified.');
  }
  let ca;
  if (encodedCa) {
    try {
      ca = Buffer.from(encodedCa, 'base64').toString('utf8');
    } catch {
      throw new Error('DB_SSL_CA_BASE64 must contain a base64-encoded PEM certificate.');
    }
    if (!ca.includes('-----BEGIN CERTIFICATE-----')) {
      throw new Error('DB_SSL_CA_BASE64 must contain a base64-encoded PEM certificate.');
    }
  }

  return Object.freeze({
    rejectUnauthorized: ['verify_ca', 'verify_identity'].includes(mode),
    ...(ca ? { ca } : {}),
    mode,
  });
}

function loadDatabaseConfig(environment = process.env) {
  const host = requireValue(environment.DB_HOST ?? '127.0.0.1', 'DB_HOST');
  if (/\s|\//.test(host)) throw new Error('Invalid DB_HOST.');

  const database = requireValue(environment.DB_NAME ?? 'sarthi', 'DB_NAME');
  if (!/^[A-Za-z0-9_]+$/.test(database)) throw new Error('Invalid DB_NAME.');

  const user = requireValue(environment.DB_USER, 'DB_USER');
  if (user !== 'sarthi_app') {
    throw new Error('DB_USER must be the restricted sarthi_app account.');
  }

  const password = requirePassword(environment.DB_PASSWORD);

  return Object.freeze({
    host,
    port: parseInteger(environment.DB_PORT, 'DB_PORT', 3306, 1, 65535),
    database,
    user,
    password,
    connectionLimit: parseInteger(
      environment.DB_CONNECTION_LIMIT, 'DB_CONNECTION_LIMIT', 10, 1, 100,
    ),
    connectTimeout: parseInteger(
      environment.DB_CONNECT_TIMEOUT, 'DB_CONNECT_TIMEOUT', 10000, 1, 120000,
    ),
    tls: loadTlsConfig(environment),
  });
}

module.exports = { loadDatabaseConfig };
