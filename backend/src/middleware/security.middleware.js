const cors = require('cors');
const helmet = require('helmet');
const config = require('../config/env');

function applySecurity(app) {
  app.disable('x-powered-by');
  app.use(helmet());
  app.use(cors({
    origin(origin, callback) {
      // Native clients and server-to-server requests do not send Origin.
      callback(null, origin && config.corsOrigins.includes(origin) ? origin : false);
    },
  }));
}

module.exports = { applySecurity };
