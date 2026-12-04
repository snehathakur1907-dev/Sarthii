module.exports = {
  testEnvironment: 'node',
  testMatch: ['<rootDir>/tests/**/*.test.js'],
  testPathIgnorePatterns: [
    '/auth\.acceptance\.test\.js$',
    '/features\.acceptance\.test\.js$',
    '/journeys\.acceptance\.test\.js$',
    '/locations\.acceptance\.test\.js$',
    '/alerts\.acceptance\.test\.js$',
  ],
  clearMocks: true,
  collectCoverageFrom: ['src/**/*.js', '!src/server.js'],
  coverageDirectory: 'coverage',
};
