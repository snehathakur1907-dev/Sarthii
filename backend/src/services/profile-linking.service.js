const crypto = require('node:crypto');
const { loadLinkingConfig } = require('../config/linking');
const { DatabaseAccessError, withTransaction } = require('../database');
const repository = require('../repositories/profile-linking.repository');
const locationRepository = require('../repositories/location.repository');
const AppError = require('../utils/app-error');

function dateToIso(value) {
  if (!value) return null;
  if (value instanceof Date) return value.toISOString();
  return `${String(value).replace(' ', 'T').slice(0, 23)}Z`;
}

function profileResponse(row) {
  return {
    id: String(row.id),
    role: row.role,
    displayName: row.display_name,
    email: row.email,
    mobile: row.phone_e164,
    accountStatus: row.account_status,
    activatedAt: dateToIso(row.activated_at),
    contactVerified: row.verified_at !== null,
    verifiedAt: dateToIso(row.verified_at),
  };
}

function preferenceResponse(row) {
  return {
    locale: row.locale,
    largeTextEnabled: Boolean(row.large_text_enabled),
    audioGuidanceEnabled: Boolean(row.audio_guidance_enabled),
    smsUpdatesEnabled: Boolean(row.sms_updates_enabled),
  };
}

function relationshipResponse(row) {
  return {
    id: String(row.id),
    status: 'active',
    approvedAt: dateToIso(row.approved_at),
    traveller: {
      id: String(row.traveller_id),
      displayName: row.traveller_name,
      role: 'traveller',
    },
    caretaker: {
      id: String(row.caretaker_id),
      displayName: row.caretaker_name,
      role: 'caretaker',
    },
    linkingGrantsJourneySharing: false,
    linkingGrantsLocationSharing: false,
  };
}

function paginated(rows, limit, mapper) {
  const hasMore = rows.length > limit;
  const visibleRows = hasMore ? rows.slice(0, limit) : rows;
  return {
    items: visibleRows.map(mapper),
    nextAfterId: hasMore ? String(visibleRows.at(-1).id) : null,
  };
}

const LINK_CODE_ATTEMPTS = 10;

function linkCodeInvalid() {
  return new AppError(400, 'Link code is invalid', 'LINK_CODE_INVALID');
}

function normalizeLinkCode(rawCode) {
  if (rawCode.length < 1 || rawCode.length > 64) throw linkCodeInvalid();
  const stripped = rawCode.replace(/[-\s]/g, '').toUpperCase();
  // The six digits alone are accepted too ("482913" = "SAR-482913").
  const compact = stripped.startsWith('SAR') ? stripped : `SAR${stripped}`;
  const config = loadLinkingConfig();
  const pattern = new RegExp(
    `^SAR[${config.alphabet}]{${config.randomLength}}$`,
  );
  if (!pattern.test(compact)) throw linkCodeInvalid();
  return compact;
}

function formatLinkCode(compact) {
  return `SAR-${compact.slice(3)}`;
}

function hashLinkCode(compact) {
  const config = loadLinkingConfig();
  return crypto.createHmac('sha256', config.hmacSecret).update(compact).digest();
}

function generateCompactLinkCode() {
  const config = loadLinkingConfig();
  let random = '';
  for (let index = 0; index < config.randomLength; index += 1) {
    random += config.alphabet[crypto.randomInt(config.alphabet.length)];
  }
  return `SAR${random}`;
}

async function getProfile(userId) {
  const profile = await repository.findProfile(userId);
  if (!profile) {
    throw new AppError(404, 'Profile not found', 'PROFILE_NOT_FOUND');
  }
  return profileResponse(profile);
}

async function updateProfile(userId, input) {
  await repository.updateDisplayName(userId, input.displayName);
  return getProfile(userId);
}

async function getPreferences(userId) {
  const preferences = await repository.findPreferences(userId);
  if (!preferences) {
    throw new AppError(404, 'Preferences not found', 'PREFERENCES_NOT_FOUND');
  }
  return preferenceResponse(preferences);
}

async function updatePreferences(userId, input) {
  await repository.updatePreferences(userId, input);
  return getPreferences(userId);
}

async function generateLinkCode(travellerId) {
  const config = loadLinkingConfig();
  return withTransaction(async (connection) => {
    const traveller = await repository.lockActiveUser(
      travellerId,
      'traveller',
      connection,
    );
    if (!traveller) {
      throw new AppError(403, 'Operation is not permitted', 'ROLE_FORBIDDEN');
    }

    await repository.revokeUnusedLinkCodes(travellerId, connection);
    // Six digits give fewer possible codes, so allow a few more retries on
    // the rare clash with an earlier code.
    for (let attempt = 0; attempt < LINK_CODE_ATTEMPTS; attempt += 1) {
      const compact = generateCompactLinkCode();
      try {
        const row = await repository.createLinkCode(
          travellerId,
          hashLinkCode(compact),
          connection,
        );
        return {
          code: formatLinkCode(compact),
          expiresAt: dateToIso(row.expires_at),
          expiresInSeconds: config.lifetimeMinutes * 60,
        };
      } catch (error) {
        if (
          !(error instanceof DatabaseAccessError) ||
          error.code !== 'DATABASE_CONFLICT' ||
          attempt === LINK_CODE_ATTEMPTS - 1
        ) {
          throw error;
        }
      }
    }
    throw new Error('Link-code generation failed.');
  });
}

async function createConnectionRequest(caretakerId, rawCode) {
  const compact = normalizeLinkCode(rawCode);
  try {
    return await withTransaction(async (connection) => {
      const caretaker = await repository.lockActiveUser(
        caretakerId,
        'caretaker',
        connection,
      );
      if (!caretaker) {
        throw new AppError(403, 'Operation is not permitted', 'ROLE_FORBIDDEN');
      }

      const code = await repository.findLinkCodeForUpdate(
        hashLinkCode(compact),
        connection,
      );
      if (
        !code ||
        code.consumed_at !== null ||
        code.revoked_at !== null ||
        Number(code.expired) === 1 ||
        code.traveller_role !== 'traveller' ||
        code.traveller_status !== 'active' ||
        String(code.traveller_id) === String(caretakerId)
      ) {
        throw linkCodeInvalid();
      }

      const link = await repository.findLinkForPairForUpdate(
        code.traveller_id,
        caretakerId,
        connection,
      );
      if (link && Boolean(link.active)) {
        throw new AppError(
          409,
          'Accounts are already linked',
          'LINK_ALREADY_ACTIVE',
        );
      }
      const pending = await repository.findPendingRequestForPairForUpdate(
        code.traveller_id,
        caretakerId,
        connection,
      );
      if (pending) {
        throw new AppError(
          409,
          'A connection request is already pending',
          'LINK_REQUEST_ALREADY_PENDING',
        );
      }

      const requestId = await repository.createLinkRequest(
        code.id,
        code.traveller_id,
        caretakerId,
        connection,
      );
      const consumed = await repository.consumeLinkCode(code.id, connection);
      if (consumed.affectedRows !== 1) throw linkCodeInvalid();

      return {
        id: String(requestId),
        status: 'pending',
        traveller: {
          id: String(code.traveller_id),
          displayName: code.traveller_name,
          role: 'traveller',
        },
        linkingGrantsJourneySharing: false,
        linkingGrantsLocationSharing: false,
      };
    });
  } catch (error) {
    if (error instanceof DatabaseAccessError && error.code === 'DATABASE_CONFLICT') {
      throw new AppError(
        409,
        'A connection request already exists',
        'LINK_REQUEST_CONFLICT',
      );
    }
    throw error;
  }
}

async function decideRequest(requestId, travellerId, decision) {
  return withTransaction(async (connection) => {
    const request = await repository.findRequestForDecisionForUpdate(
      requestId,
      travellerId,
      'traveller',
      connection,
    );
    if (!request) {
      throw new AppError(404, 'Connection request not found', 'LINK_REQUEST_NOT_FOUND');
    }
    if (request.status !== 'pending') {
      throw new AppError(
        409,
        'Connection request is no longer pending',
        'LINK_REQUEST_NOT_PENDING',
      );
    }

    if (decision === 'declined') {
      const result = await repository.declineRequest(requestId, travellerId, connection);
      if (result.affectedRows !== 1) {
        throw new AppError(409, 'Connection request changed', 'LINK_REQUEST_CONFLICT');
      }
      return { id: String(requestId), status: 'declined' };
    }

    const existingLink = await repository.findLinkForPairForUpdate(
      request.traveller_id,
      request.caretaker_id,
      connection,
    );
    if (existingLink && Boolean(existingLink.active)) {
      throw new AppError(409, 'Accounts are already linked', 'LINK_ALREADY_ACTIVE');
    }

    const approved = await repository.approveRequest(requestId, travellerId, connection);
    if (approved.affectedRows !== 1) {
      throw new AppError(409, 'Connection request changed', 'LINK_REQUEST_CONFLICT');
    }
    let linkId;
    if (existingLink) {
      const reactivated = await repository.reactivateLink(
        existingLink.id,
        requestId,
        connection,
      );
      if (reactivated.affectedRows !== 1) {
        throw new AppError(409, 'Relationship changed', 'LINK_RELATIONSHIP_CONFLICT');
      }
      linkId = existingLink.id;
    } else {
      linkId = await repository.createLink(request, connection);
    }
    const link = await repository.findLinkById(linkId, connection);
    return relationshipResponse(link);
  });
}

async function cancelRequest(requestId, caretakerId) {
  return withTransaction(async (connection) => {
    const request = await repository.findRequestForDecisionForUpdate(
      requestId,
      caretakerId,
      'caretaker',
      connection,
    );
    if (!request) {
      throw new AppError(404, 'Connection request not found', 'LINK_REQUEST_NOT_FOUND');
    }
    if (request.status !== 'pending') {
      throw new AppError(
        409,
        'Connection request is no longer pending',
        'LINK_REQUEST_NOT_PENDING',
      );
    }
    const result = await repository.cancelRequest(requestId, caretakerId, connection);
    if (result.affectedRows !== 1) {
      throw new AppError(409, 'Connection request changed', 'LINK_REQUEST_CONFLICT');
    }
    return { id: String(requestId), status: 'cancelled' };
  });
}

async function listPendingRequests(auth, pagination) {
  const rows = await repository.listPendingRequests(
    auth.userId,
    auth.role,
    pagination.afterId,
    pagination.limit + 1,
  );
  return paginated(rows, pagination.limit, (row) => ({
    id: String(row.id),
    status: 'pending',
    requestedAt: dateToIso(row.requested_at),
    otherAccount: {
      id: String(row.other_user_id),
      displayName: row.other_display_name,
      role: row.other_role,
    },
    linkingGrantsJourneySharing: false,
    linkingGrantsLocationSharing: false,
  }));
}

async function listLinks(auth, pagination) {
  const rows = await repository.listActiveLinks(
    auth.userId,
    auth.role,
    pagination.afterId,
    pagination.limit + 1,
  );
  return paginated(rows, pagination.limit, (row) => ({
    id: String(row.id),
    status: 'active',
    approvedAt: dateToIso(row.approved_at),
    otherAccount: {
      id: String(row.other_user_id),
      displayName: row.other_display_name,
      role: row.other_role,
    },
    linkingGrantsJourneySharing: false,
    linkingGrantsLocationSharing: false,
  }));
}

async function getCaretakerContact(travellerId, caretakerId) {
  const contact = await repository.findActiveCaretakerContact(
    travellerId,
    caretakerId,
  );
  if (!contact) {
    throw new AppError(404, 'Linked account not found', 'LINK_NOT_FOUND');
  }
  return { phoneNumber: contact.phone_e164 ?? null };
}

async function unlink(linkId, userId) {
  return withTransaction(async (connection) => {
    const link = await repository.findLinkForParticipantForUpdate(
      linkId,
      userId,
      connection,
    );
    if (!link) {
      throw new AppError(404, 'Linked account not found', 'LINK_NOT_FOUND');
    }
    if (!Boolean(link.active)) {
      throw new AppError(409, 'Accounts are already unlinked', 'LINK_NOT_ACTIVE');
    }
    const unlinked = await repository.unlink(linkId, userId, connection);
    if (unlinked.affectedRows !== 1) {
      throw new AppError(409, 'Relationship changed', 'LINK_RELATIONSHIP_CONFLICT');
    }
    const consents = await repository.revokeLinkConsents(
      linkId,
      userId,
      connection,
    );
    await locationRepository.deleteWithoutConsentForLink(linkId, connection);
    const placeRequests = await repository.cancelPendingPlaceRequestsForLink(
      linkId,
      connection,
    );
    return {
      id: String(linkId),
      status: 'unlinked',
      revokedConsentCount: consents.affectedRows,
      cancelledPlaceRequestCount: placeRequests.affectedRows,
      linkingGrantsJourneySharing: false,
      linkingGrantsLocationSharing: false,
    };
  });
}

module.exports = {
  cancelRequest,
  createConnectionRequest,
  decideRequest,
  generateLinkCode,
  getCaretakerContact,
  getPreferences,
  getProfile,
  listLinks,
  listPendingRequests,
  normalizeLinkCode,
  unlink,
  updatePreferences,
  updateProfile,
};
