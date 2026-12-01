const base = require('./jest.config.cjs');

module.exports = {
  ...base,
  testMatch: ['<rootDir>/tests/integration/auth.acceptance.test.js'],
  testPathIgnorePatterns: [],
  collectCoverage: false,
};
