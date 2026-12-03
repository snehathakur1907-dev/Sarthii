const express = require('express');
const { applySecurity } = require('./middleware/security.middleware');
const authRoutes = require('./routes/auth.routes');
const destinationRouteRoutes = require('./routes/destination-route.routes');
const profileLinkingRoutes = require('./routes/profile-linking.routes');
const healthRoutes = require('./routes/health.routes');
const readinessRoutes = require('./routes/readiness.routes');
const notFound = require('./middleware/not-found.middleware');
const errorHandler = require('./middleware/error.middleware');

const app = express();

applySecurity(app);
app.use(express.json({ limit: '100kb' }));
app.use('/api/auth', authRoutes);
app.use('/api', profileLinkingRoutes);
app.use('/api', destinationRouteRoutes);
app.use('/api', healthRoutes);
app.use('/api', readinessRoutes);
app.use(notFound);
app.use(errorHandler);

module.exports = app;
