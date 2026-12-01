const path = require('path');
const dotenv = require('dotenv');

const envPath = path.resolve(__dirname, '../../.env');

// External process variables retain precedence over the local backend file.
dotenv.config({ path: envPath, quiet: true, override: false });

module.exports = { envPath };
