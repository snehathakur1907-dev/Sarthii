const express = require('express');
const controller = require('../controllers/alert.controller');
const { authenticate, requireRole } = require('../middleware/auth.middleware');
const noStore = require('../middleware/no-store.middleware');
const { validateEmptyBody } = require('../validators/auth.validator');
const {
  validateAlertId,
  validateCreate,
  validateList,
} = require('../validators/alert.validator');

const router = express.Router();
router.use('/alerts', noStore, authenticate);
router.post('/alerts', requireRole('traveller'), validateCreate, controller.create);
router.get('/alerts', requireRole('caretaker'), validateList, controller.list);
router.post(
  '/alerts/:alertId/acknowledge',
  requireRole('caretaker'),
  validateAlertId,
  validateEmptyBody,
  controller.acknowledge,
);
router.get(
  '/alerts/:alertId/contact',
  requireRole('caretaker'),
  validateAlertId,
  controller.contact,
);

module.exports = router;
