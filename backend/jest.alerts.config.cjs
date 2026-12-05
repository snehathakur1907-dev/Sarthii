const base = require('./jest.config.cjs');

module.exports = {
  ...base,
  testMatch: ['**/tests/integration/alerts.acceptance.test.js'],
  testPathIgnorePatterns: [],
  collectCoverage: false,
};
