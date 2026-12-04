const express = require('express');
const controller = require('../controllers/profile-linking.controller');
const { authenticate, requireRole } = require('../middleware/auth.middleware');
const {
  linkCodeGenerationRateLimit,
  linkCodeSubmissionRateLimit,
} = require('../middleware/link-rate-limit.middleware');
const noStore = require('../middleware/no-store.middleware');
const { validateEmptyBody } = require('../validators/auth.validator');
const {
  validateLinkId,
  validateLinkRequest,
  validateOtherId,
  validatePagination,
  validatePreferencesUpdate,
  validateProfileUpdate,
  validateRequestId,
} = require('../validators/profile-linking.validator');

const router = express.Router();

// Scope shared middleware so unrelated /api routes can continue to the next
// router instead of being treated as protected profile/linking requests.
router.use(['/profile', '/links'], noStore, authenticate);

router.get('/profile', controller.getProfile);
router.patch('/profile', validateProfileUpdate, controller.updateProfile);
router.get('/profile/preferences', controller.getPreferences);
router.patch(
  '/profile/preferences',
  validatePreferencesUpdate,
  controller.updatePreferences,
);

router.post(
  '/links/codes',
  requireRole('traveller'),
  validateEmptyBody,
  linkCodeGenerationRateLimit,
  controller.generateLinkCode,
);
router.post(
  '/links/requests',
  requireRole('caretaker'),
  linkCodeSubmissionRateLimit,
  validateLinkRequest,
  controller.createConnectionRequest,
);
router.get(
  '/links/requests/pending',
  validatePagination,
  controller.listPendingRequests,
);
router.post(
  '/links/requests/:requestId/approve',
  requireRole('traveller'),
  validateRequestId,
  validateEmptyBody,
  controller.approveRequest,
);
router.post(
  '/links/requests/:requestId/decline',
  requireRole('traveller'),
  validateRequestId,
  validateEmptyBody,
  controller.declineRequest,
);
router.post(
  '/links/requests/:requestId/cancel',
  requireRole('caretaker'),
  validateRequestId,
  validateEmptyBody,
  controller.cancelRequest,
);
router.get('/links', validatePagination, controller.listLinks);
router.get(
  '/links/:otherId/contact',
  requireRole('traveller'),
  validateOtherId,
  controller.getCaretakerContact,
);
router.post(
  '/links/:linkId/unlink',
  validateLinkId,
  validateEmptyBody,
  controller.unlink,
);

module.exports = router;
