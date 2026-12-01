const base = require('./jest.config.cjs');

module.exports = {
  ...base,
  testMatch: ['**/tests/integration/features.acceptance.test.js'],
  testPathIgnorePatterns: [],
  collectCoverage: false,
};
