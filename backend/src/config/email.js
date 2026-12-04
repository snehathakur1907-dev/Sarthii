require('./load-env');

function loadEmailConfig(environment = process.env) {
  const provider = environment.EMAIL_PROVIDER;
  const apiKey = environment.BREVO_API_KEY;
  const fromEmail = environment.EMAIL_FROM;
  const fromName = environment.EMAIL_FROM_NAME;
  if (provider !== 'brevo') {
    throw new Error('EMAIL_PROVIDER must be brevo for password recovery.');
  }
  if (!apiKey || apiKey.startsWith('REPLACE_')) {
    throw new Error('BREVO_API_KEY is not configured.');
  }
  if (!fromEmail || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(fromEmail)) {
    throw new Error('EMAIL_FROM must be a valid sender email address.');
  }
  if (!fromName || fromName.length > 100) {
    throw new Error('EMAIL_FROM_NAME must be configured.');
  }
  const timeoutMs = Number(environment.EMAIL_REQUEST_TIMEOUT_MS ?? 8000);
  if (!Number.isInteger(timeoutMs) || timeoutMs < 1000 || timeoutMs > 30000) {
    throw new Error('EMAIL_REQUEST_TIMEOUT_MS must be between 1000 and 30000.');
  }
  return Object.freeze({ provider, apiKey, fromEmail, fromName, timeoutMs });
}

module.exports = { loadEmailConfig };
