const express = require('express');
const authController = require('../controllers/auth.controller');
const { authenticate } = require('../middleware/auth.middleware');
const { loginRateLimit } = require('../middleware/auth-rate-limit.middleware');
const noStore = require('../middleware/no-store.middleware');
const {
  validateEmptyBody,
  validateLogin,
  validatePasswordResetCompletion,
  validatePasswordResetRequest,
  validatePasswordResetVerification,
  validateRefresh,
  validateRegistration,
} = require('../validators/auth.validator');

const router = express.Router();

router.use(noStore);
router.post('/register', validateRegistration, authController.register);
router.post('/login', loginRateLimit, validateLogin, authController.login);
router.post('/refresh', validateRefresh, authController.refresh);
router.post(
  '/password-reset/request',
  validatePasswordResetRequest,
  authController.requestPasswordReset,
);
router.post(
  '/password-reset/resend',
  validatePasswordResetRequest,
  authController.resendPasswordReset,
);
router.post(
  '/password-reset/verify',
  validatePasswordResetVerification,
  authController.verifyPasswordReset,
);
router.post(
  '/password-reset/complete',
  validatePasswordResetCompletion,
  authController.completePasswordReset,
);
router.post('/logout', authenticate, validateEmptyBody, authController.logoutCurrent);
router.post('/logout-all', authenticate, validateEmptyBody, authController.logoutAll);
router.get('/me', authenticate, authController.getMe);

module.exports = router;
