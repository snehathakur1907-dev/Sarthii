const base = require('./jest.config.cjs');

module.exports = {
  ...base,
  testMatch: ['**/tests/integration/locations.acceptance.test.js'],
  testPathIgnorePatterns: [],
  collectCoverage: false,
};
