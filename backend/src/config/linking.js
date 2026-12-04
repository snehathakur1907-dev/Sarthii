require('./load-env');

// Short numeric codes ("SAR-482913") are easy to read aloud and type on a
// number pad; single use, the 10-minute lifetime and rate limits keep them
// safe (DECISIONS.md).
const LINK_CODE_ALPHABET = '0123456789';
const LINK_CODE_RANDOM_LENGTH = 6;
const LINK_CODE_LIFETIME_MINUTES = 10;

function loadLinkingConfig(environment = process.env) {
  const secret = environment.LINK_CODE_HMAC_SECRET;
  if (
    typeof secret !== 'string' ||
    secret.startsWith('REPLACE_') ||
    secret === environment.JWT_ACCESS_SECRET ||
    !/^[A-Za-z0-9_-]+$/.test(secret) ||
    Buffer.from(secret, 'base64url').length < 32
  ) {
    throw new Error(
      'LINK_CODE_HMAC_SECRET must be a separate base64url secret of at least 32 bytes.',
    );
  }

  return Object.freeze({
    hmacSecret: Buffer.from(secret, 'base64url'),
    alphabet: LINK_CODE_ALPHABET,
    randomLength: LINK_CODE_RANDOM_LENGTH,
    lifetimeMinutes: LINK_CODE_LIFETIME_MINUTES,
  });
}

module.exports = {
  LINK_CODE_ALPHABET,
  LINK_CODE_LIFETIME_MINUTES,
  LINK_CODE_RANDOM_LENGTH,
  loadLinkingConfig,
};
