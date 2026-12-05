const express = require('express');
const controller = require('../controllers/destination-route.controller');
const { authenticate, requireRole } = require('../middleware/auth.middleware');
const noStore = require('../middleware/no-store.middleware');
const { validateEmptyBody } = require('../validators/auth.validator');
const {
  validateDestinationCreate,
  validateDestinationId,
  validateDestinationList,
  validateDestinationSearch,
  validateDestinationUpdate,
  validateFulfilment,
  validatePlaceRequestCreate,
  validatePlaceRequestId,
  validatePlaceRequestList,
  validateRouteId,
  validateRouteList,
  validateRoutePreview,
  validateCurrentOrigin,
} = require('../validators/destination-route.validator');

const router = express.Router();

// Scope shared middleware so health, readiness and unknown /api paths are not
// intercepted by this feature router.
router.use(
  ['/destinations', '/destination-requests', '/routes'],
  noStore,
  authenticate,
);

router.post('/destinations', validateDestinationCreate, controller.createDestination);
router.get('/destinations', validateDestinationList, controller.listDestinations);
router.get(
  '/destinations/search',
  validateDestinationSearch,
  controller.searchDestinations,
);
router.patch(
  '/destinations/:destinationId',
  validateDestinationId,
  validateDestinationUpdate,
  controller.updateDestination,
);
router.post(
  '/destinations/:destinationId/remove',
  validateDestinationId,
  validateEmptyBody,
  controller.removeDestination,
);

router.post(
  '/destination-requests',
  requireRole('traveller'),
  validatePlaceRequestCreate,
  controller.createPlaceRequest,
);
router.get(
  '/destination-requests',
  validatePlaceRequestList,
  controller.listPlaceRequests,
);
router.post(
  '/destination-requests/:placeRequestId/cancel',
  requireRole('traveller'),
  validatePlaceRequestId,
  validateEmptyBody,
  controller.cancelPlaceRequest,
);
router.post(
  '/destination-requests/:placeRequestId/fulfill',
  requireRole('caretaker'),
  validatePlaceRequestId,
  validateFulfilment,
  controller.fulfilPlaceRequest,
);

router.get('/routes', validateRouteList, controller.listRouteOptions);
router.post('/routes/preview', requireRole('caretaker'), validateRoutePreview, controller.previewRoute);
router.post(
  '/routes/:routeId/current-origin',
  requireRole('traveller'),
  validateRouteId,
  validateCurrentOrigin,
  controller.resolveCurrentOrigin,
);
router.get('/routes/:routeId', validateRouteId, controller.getRouteDetails);

module.exports = router;
