const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const env = require('./config/env');

const app = express();

app.use(helmet());
app.use(cors({ origin: env.corsOrigins.length > 0 ? env.corsOrigins : false }));
app.use(express.json({ limit: '100kb' }));

// Simple check that the API is running. Does not touch the database.
app.get('/api/health', (req, res) => {
  res.json({ status: 'ok' });
});

// Feature routes go in src/routes and are registered here, for example:
// app.use('/api/auth', require('./routes/authRoutes'));

app.use((req, res) => {
  res.status(404).json({ error: 'Not found' });
});

// eslint-disable-next-line no-unused-vars
app.use((err, req, res, next) => {
  console.error(err);
  res.status(500).json({ error: 'Internal server error' });
});

module.exports = app;
