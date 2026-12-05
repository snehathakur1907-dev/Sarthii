const { withTransaction } = require('../database');
const repository = require('../repositories/alert.repository');
const AppError = require('../utils/app-error');

const journeyRequiredTypes = new Set(['delay', 'missed_stop']);

function iso(value) {
  if (!value) return null;
  if (value instanceof Date) return value.toISOString();
  return `${String(value).replace(' ', 'T').slice(0, 23)}Z`;
}

function response(row) {
  return {
    id: String(row.id),
    travellerId: String(row.created_by_traveller_id),
    journeyId: row.journey_id === null ? null : String(row.journey_id),
    alertType: row.alert_type,
    status: row.status,
    raisedAt: iso(row.created_at),
    resolvedAt: iso(row.resolved_at),
    deliveryStatus: row.delivery_status ?? 'pending',
    notifiedAt: iso(row.notified_at),
    acknowledgedAt: iso(row.acknowledged_at),
    lastStep: row.route_step_id === null
      ? null
      : { en: row.instruction_en, ne: row.instruction_ne },
  };
}

async function create(travellerId, input) {
  return withTransaction(async (connection) => {
    if (!await repository.lockTraveller(travellerId, connection)) {
      throw new AppError(403, 'Operation is not permitted', 'ROLE_FORBIDDEN');
    }
    const duplicateKey = await repository.findByIdempotency(
      travellerId,
      input.idempotencyKey,
      connection,
    );
    if (duplicateKey) {
      const alert = await repository.findForTraveller(
        duplicateKey.id,
        travellerId,
        connection,
      );
      return { alert: response(alert), duplicate: true };
    }

    const journey = await repository.findCurrentJourney(travellerId, connection);
    if (!journey && journeyRequiredTypes.has(input.alertType)) {
      throw new AppError(
        409,
        'This assistance type requires an active journey',
        'ALERT_JOURNEY_REQUIRED',
      );
    }
    const links = await repository.listActiveLinks(travellerId, connection);
    if (links.length === 0) {
      throw new AppError(
        409,
        'No active caretaker is available',
        'ALERT_NO_ACTIVE_CARETAKER',
      );
    }
    const journeyId = journey?.id ?? null;
    const recent = await repository.findRecentDuplicate(
      travellerId,
      journeyId,
      input.alertType,
      connection,
    );
    if (recent) {
      const alert = await repository.findForTraveller(
        recent.id,
        travellerId,
        connection,
      );
      return { alert: response(alert), duplicate: true };
    }
    const alertId = await repository.createAlert({
      travellerId,
      journeyId,
      routeStepId: journey && input.includeCurrentStep
        ? journey.current_route_step_id
        : null,
      alertType: input.alertType,
      idempotencyKey: input.idempotencyKey,
    }, connection);
    await repository.createRecipients(
      alertId,
      travellerId,
      links,
      input.shareContact,
      connection,
    );
    const alert = await repository.findForTraveller(alertId, travellerId, connection);
    return { alert: response(alert), duplicate: false };
  });
}

async function list(auth, input) {
  if (auth.role !== 'caretaker') {
    throw new AppError(403, 'Operation is not permitted', 'ROLE_FORBIDDEN');
  }
  return withTransaction(async (connection) => {
    if (!await repository.findActiveLink(
      input.travellerId,
      auth.userId,
      connection,
    )) {
      throw new AppError(404, 'Traveller scope not found', 'TRAVELLER_SCOPE_NOT_FOUND');
    }
    const rows = await repository.listForCaretaker(
      auth.userId,
      input.travellerId,
      input.beforeId,
      input.limit + 1,
      connection,
    );
    const visible = rows.slice(0, input.limit);
    return {
      items: visible.map(response),
      nextBeforeId: rows.length > input.limit
        ? String(visible.at(-1).id)
        : null,
    };
  });
}

async function acknowledge(auth, alertId) {
  if (auth.role !== 'caretaker') {
    throw new AppError(403, 'Operation is not permitted', 'ROLE_FORBIDDEN');
  }
  return withTransaction(async (connection) => {
    const recipient = await repository.lockRecipient(
      alertId,
      auth.userId,
      connection,
    );
    if (!recipient) {
      throw new AppError(404, 'Alert not found', 'ALERT_NOT_FOUND');
    }
    const duplicate = recipient.acknowledged_at !== null;
    if (!duplicate) {
      await repository.acknowledge(
        alertId,
        recipient.traveller_caretaker_link_id,
        connection,
      );
    }
    const alert = await repository.findForCaretaker(
      alertId,
      auth.userId,
      connection,
    );
    return { alert: response(alert), duplicate };
  });
}

async function contact(auth, alertId) {
  if (auth.role !== 'caretaker') {
    throw new AppError(403, 'Operation is not permitted', 'ROLE_FORBIDDEN');
  }
  return withTransaction(async (connection) => {
    const row = await repository.findContact(alertId, auth.userId, connection);
    if (!row) {
      throw new AppError(404, 'Alert contact not available', 'ALERT_CONTACT_NOT_AVAILABLE');
    }
    return { phoneNumber: row.phone_e164 };
  });
}

async function authorizeSubscription(auth, travellerId) {
  if (auth.role !== 'caretaker') return false;
  return Boolean(await repository.findActiveLink(travellerId, auth.userId));
}

async function authorizedRecipient(alertId, caretakerId) {
  return repository.findAuthorizedRecipient(alertId, caretakerId);
}

async function markNotified(alertId, linkId) {
  return repository.markNotified(alertId, linkId);
}

module.exports = {
  acknowledge,
  authorizeSubscription,
  authorizedRecipient,
  contact,
  create,
  list,
  markNotified,
};
