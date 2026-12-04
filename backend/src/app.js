const express = require('express');
const { applySecurity } = require('./middleware/security.middleware');
const authRoutes = require('./routes/auth.routes');
const alertRoutes = require('./routes/alert.routes');
const destinationRouteRoutes = require('./routes/destination-route.routes');
const profileLinkingRoutes = require('./routes/profile-linking.routes');
const healthRoutes = require('./routes/health.routes');
const journeyRoutes = require('./routes/journey.routes');
const locationRoutes = require('./routes/location.routes');
const mapTileRoutes = require('./routes/map-tile.routes');
const readinessRoutes = require('./routes/readiness.routes');
const notFound = require('./middleware/not-found.middleware');
const errorHandler = require('./middleware/error.middleware');

const app = express();

if (require('./config/env').nodeEnv === 'production') app.set('trust proxy', 1);

applySecurity(app);
app.use(express.json({ limit: '100kb' }));
app.use('/api/auth', authRoutes);
app.use('/api', alertRoutes);
app.use('/api', profileLinkingRoutes);
app.use('/api', destinationRouteRoutes);
app.use('/api', journeyRoutes);
app.use('/api', locationRoutes);
app.use('/api', mapTileRoutes);
app.use('/api', healthRoutes);
app.use('/api', readinessRoutes);
app.use(notFound);
app.use(errorHandler);

module.exports = app;
