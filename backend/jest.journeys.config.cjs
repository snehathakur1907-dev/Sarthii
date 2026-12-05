const base = require('./jest.config.cjs');

module.exports = {
  ...base,
  testMatch: ['**/tests/integration/journeys.acceptance.test.js'],
  testPathIgnorePatterns: [],
  collectCoverage: false,
};
