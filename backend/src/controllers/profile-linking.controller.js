const { recordInvalidLinkCode } = require('../middleware/link-rate-limit.middleware');
const service = require('../services/profile-linking.service');
const { sendSuccess } = require('../utils/api-response');

async function getProfile(request, response) {
  const profile = await service.getProfile(request.auth.userId);
  return sendSuccess(response, 200, 'Profile retrieved', { profile });
}

async function updateProfile(request, response) {
  const profile = await service.updateProfile(
    request.auth.userId,
    request.validatedBody,
  );
  return sendSuccess(response, 200, 'Profile updated', { profile });
}

async function getPreferences(request, response) {
  const preferences = await service.getPreferences(request.auth.userId);
  return sendSuccess(response, 200, 'Preferences retrieved', { preferences });
}

async function updatePreferences(request, response) {
  const preferences = await service.updatePreferences(
    request.auth.userId,
    request.validatedBody,
  );
  return sendSuccess(response, 200, 'Preferences updated', { preferences });
}

async function generateLinkCode(request, response) {
  const linkCode = await service.generateLinkCode(request.auth.userId);
  return sendSuccess(response, 201, 'Link code created', { linkCode });
}

async function createConnectionRequest(request, response) {
  try {
    const linkRequest = await service.createConnectionRequest(
      request.auth.userId,
      request.validatedBody.code,
    );
    return sendSuccess(response, 201, 'Connection request created', {
      linkRequest,
    });
  } catch (error) {
    if (error?.code === 'LINK_CODE_INVALID') {
      recordInvalidLinkCode(request.linkRateContext);
    }
    throw error;
  }
}

async function listPendingRequests(request, response) {
  const result = await service.listPendingRequests(
    request.auth,
    request.validatedQuery,
  );
  return sendSuccess(response, 200, 'Pending connection requests retrieved', result);
}

async function approveRequest(request, response) {
  const link = await service.decideRequest(
    request.validatedParams.requestId,
    request.auth.userId,
    'approved',
  );
  return sendSuccess(response, 200, 'Connection request approved', { link });
}

async function declineRequest(request, response) {
  const linkRequest = await service.decideRequest(
    request.validatedParams.requestId,
    request.auth.userId,
    'declined',
  );
  return sendSuccess(response, 200, 'Connection request declined', { linkRequest });
}

async function cancelRequest(request, response) {
  const linkRequest = await service.cancelRequest(
    request.validatedParams.requestId,
    request.auth.userId,
  );
  return sendSuccess(response, 200, 'Connection request cancelled', { linkRequest });
}

async function listLinks(request, response) {
  const result = await service.listLinks(request.auth, request.validatedQuery);
  return sendSuccess(response, 200, 'Linked accounts retrieved', result);
}

async function getCaretakerContact(request, response) {
  const contact = await service.getCaretakerContact(
    request.auth.userId,
    request.validatedParams.otherId,
  );
  return sendSuccess(response, 200, 'Linked caretaker contact retrieved', {
    contact,
  });
}

async function unlink(request, response) {
  const link = await service.unlink(
    request.validatedParams.linkId,
    request.auth.userId,
  );
  return sendSuccess(response, 200, 'Accounts unlinked', { link });
}

module.exports = {
  approveRequest,
  cancelRequest,
  createConnectionRequest,
  declineRequest,
  generateLinkCode,
  getCaretakerContact,
  getPreferences,
  getProfile,
  listLinks,
  listPendingRequests,
  unlink,
  updatePreferences,
  updateProfile,
};
