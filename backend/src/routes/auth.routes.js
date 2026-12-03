const express = require('express');
const authController = require('../controllers/auth.controller');
const { authenticate } = require('../middleware/auth.middleware');
const { loginRateLimit } = require('../middleware/auth-rate-limit.middleware');
const noStore = require('../middleware/no-store.middleware');
const {
  validateEmptyBody,
  validateLogin,
  validateRefresh,
  validateRegistration,
} = require('../validators/auth.validator');

const router = express.Router();

router.use(noStore);
router.post('/register', validateRegistration, authController.register);
router.post('/login', loginRateLimit, validateLogin, authController.login);
router.post('/refresh', validateRefresh, authController.refresh);
router.post('/logout', authenticate, validateEmptyBody, authController.logoutCurrent);
router.post('/logout-all', authenticate, validateEmptyBody, authController.logoutAll);
router.get('/me', authenticate, authController.getMe);

module.exports = router;
