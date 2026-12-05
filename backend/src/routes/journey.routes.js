const express = require('express');
const controller = require('../controllers/journey.controller');
const { authenticate, requireRole } = require('../middleware/auth.middleware');
const noStore = require('../middleware/no-store.middleware');
const {
  validateEvent, validateHistory, validateJourneyId, validateScope,
  validateSharing, validateStart,
} = require('../validators/journey.validator');

const router = express.Router();
router.use('/journeys', noStore, authenticate);
router.post('/journeys', requireRole('traveller'), validateStart, controller.start);
router.get('/journeys/current', validateScope, controller.current);
router.get('/journeys/history', validateHistory, controller.history);
router.post(
  '/journeys/:journeyId/events', requireRole('traveller'), validateJourneyId,
  validateEvent, controller.event,
);
router.patch(
  '/journeys/:journeyId/sharing', requireRole('traveller'), validateJourneyId,
  validateSharing, controller.sharing,
);
module.exports = router;
