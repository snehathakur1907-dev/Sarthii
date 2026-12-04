const { parsePhoneNumberFromString } = require('libphonenumber-js/max');
const AppError = require('../utils/app-error');
const { validateNewPassword } = require('../services/password.service');
const { validateRefreshTokenFormat } = require('../services/token.service');

function validationError(message = 'Request fields are invalid') {
  return new AppError(422, message, 'VALIDATION_ERROR');
}

function assertBody(body, allowedFields) {
  if (!body || typeof body !== 'object' || Array.isArray(body)) {
    throw validationError('JSON request body is required');
  }
  const unknown = Object.keys(body).filter((key) => !allowedFields.includes(key));
  if (unknown.length > 0) {
    throw validationError('Request contains unsupported fields');
  }
}

function normalizeEmail(value) {
  if (typeof value !== 'string') throw validationError('Email is invalid');
  const email = value.trim().toLocaleLowerCase('en-US');
  if (
    email.length === 0 ||
    email.length > 254 ||
    !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)
  ) {
    throw validationError('Email is invalid');
  }
  return email;
}

function normalizeMobile(value) {
  if (typeof value !== 'string') throw validationError('Mobile number is invalid');
  const mobile = value.trim();
  if (!/^\+[1-9]\d{1,14}$/.test(mobile)) {
    throw validationError('Mobile number must use valid E.164 format');
  }
  const parsed = parsePhoneNumberFromString(mobile);
  if (!parsed || !parsed.isValid() || parsed.number !== mobile) {
    throw validationError('Mobile number must use valid E.164 format');
  }
  return mobile;
}

function normalizeDisplayName(value) {
  if (typeof value !== 'string') throw validationError('Display name is required');
  const displayName = value.trim();
  if (
    Array.from(displayName).length < 1 ||
    Array.from(displayName).length > 100 ||
    /[\u0000-\u001f\u007f]/.test(displayName)
  ) {
    throw validationError('Display name is invalid');
  }
  return displayName;
}

function normalizeDeviceLabel(value) {
  if (value === undefined) return null;
  if (typeof value !== 'string') throw validationError('Device label is invalid');
  const label = value.trim();
  if (
    Array.from(label).length < 1 ||
    Array.from(label).length > 120 ||
    /[\u0000-\u001f\u007f]/.test(label)
  ) {
    throw validationError('Device label is invalid');
  }
  return label;
}

function validateLoginPassword(value) {
  if (
    typeof value !== 'string' ||
    value.length === 0 ||
    Buffer.byteLength(value, 'utf8') > 72
  ) {
    throw validationError('Login credentials are invalid');
  }
  return value;
}

function validateRegistration(body) {
  assertBody(body, [
    'role',
    'displayName',
    'email',
    'mobile',
    'password',
    'deviceLabel',
  ]);
  if (!['traveller', 'caretaker'].includes(body.role)) {
    throw validationError('Role must be traveller or caretaker');
  }
  const email = body.email === undefined ? null : normalizeEmail(body.email);
  const mobile = body.mobile === undefined ? null : normalizeMobile(body.mobile);
  if (!email && !mobile) {
    throw validationError('Email or mobile number is required');
  }
  return {
    role: body.role,
    displayName: normalizeDisplayName(body.displayName),
    email,
    mobile,
    password: validateNewPassword(body.password),
    deviceLabel: normalizeDeviceLabel(body.deviceLabel),
  };
}

function validateLogin(body) {
  assertBody(body, ['identifier', 'password', 'deviceLabel']);
  if (typeof body.identifier !== 'string') {
    throw validationError('Login credentials are invalid');
  }
  const rawIdentifier = body.identifier.trim();
  const isMobile = rawIdentifier.startsWith('+');
  return {
    identifierType: isMobile ? 'mobile' : 'email',
    identifier: isMobile
      ? normalizeMobile(rawIdentifier)
      : normalizeEmail(rawIdentifier),
    password: validateLoginPassword(body.password),
    deviceLabel: normalizeDeviceLabel(body.deviceLabel),
  };
}

function validateRefresh(body) {
  assertBody(body, ['refreshToken']);
  return { refreshToken: validateRefreshTokenFormat(body.refreshToken) };
}

function validatePasswordResetRequest(body) {
  assertBody(body, ['role', 'email', 'locale']);
  if (!['traveller', 'caretaker'].includes(body.role)) {
    throw validationError('Role must be traveller or caretaker');
  }
  if (!['en', 'ne'].includes(body.locale)) {
    throw validationError('Locale must be en or ne');
  }
  return { role: body.role, email: normalizeEmail(body.email), locale: body.locale };
}

function validatePasswordResetVerification(body) {
  assertBody(body, ['role', 'email', 'otp']);
  if (!['traveller', 'caretaker'].includes(body.role)) {
    throw validationError('Role must be traveller or caretaker');
  }
  if (typeof body.otp !== 'string' || !/^\d{6}$/.test(body.otp)) {
    throw validationError('Code must contain six digits');
  }
  return { role: body.role, email: normalizeEmail(body.email), otp: body.otp };
}

function validatePasswordResetCompletion(body) {
  assertBody(body, ['resetAuthorization', 'newPassword']);
  if (typeof body.resetAuthorization !== 'string' ||
      !/^[A-Za-z0-9_-]{43}$/.test(body.resetAuthorization)) {
    throw validationError('Reset authorization is invalid');
  }
  return {
    resetAuthorization: body.resetAuthorization,
    newPassword: validateNewPassword(body.newPassword),
  };
}

function validateEmptyBody(body) {
  if (body === undefined) return {};
  if (
    !body ||
    typeof body !== 'object' ||
    Array.isArray(body) ||
    Object.keys(body).length > 0
  ) {
    throw validationError('Request body must be empty');
  }
  return {};
}

function validationMiddleware(validator) {
  return (request, _response, next) => {
    try {
      request.validatedBody = Object.freeze(validator(request.body));
      next();
    } catch (error) {
      next(error);
    }
  };
}

module.exports = {
  normalizeEmail,
  normalizeMobile,
  validateLogin: validationMiddleware(validateLogin),
  validatePasswordResetCompletion: validationMiddleware(validatePasswordResetCompletion),
  validatePasswordResetRequest: validationMiddleware(validatePasswordResetRequest),
  validatePasswordResetVerification: validationMiddleware(validatePasswordResetVerification),
  validateEmptyBody: validationMiddleware(validateEmptyBody),
  validateRefresh: validationMiddleware(validateRefresh),
  validateRegistration: validationMiddleware(validateRegistration),
};
