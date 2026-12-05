const { withTransaction } = require('../database');
const repository = require('../repositories/location.repository');
const AppError = require('../utils/app-error');

function iso(value) {
  if (!value) return null;
  return value instanceof Date ? value.toISOString() : `${String(value).replace(' ', 'T').slice(0, 23)}Z`;
}

function response(row) {
  if (!row || row.latitude === null) return null;
  return {
    journeyId: String(row.journey_id),
    latitude: Number(row.latitude), longitude: Number(row.longitude),
    accuracyMetres: Number(row.accuracy_metres),
    source: row.navigation_mode === 'simulation' ? 'simulation' : 'live_gps',
    observedAt: iso(row.observed_at), receivedAt: iso(row.received_at),
  };
}

async function submitSimulation(auth, journeyId, stepIndex) {
  if (auth.role !== 'traveller') throw new AppError(403, 'Operation is not permitted', 'ROLE_FORBIDDEN');
  return withTransaction(async (connection) => {
    const row = await repository.simulationStep(journeyId, auth.userId, stepIndex, connection);
    if (!row) throw new AppError(403, 'Simulation update is not permitted', 'SIMULATION_FORBIDDEN');
    await repository.upsertSimulation(row, connection);
    return response({ ...row, navigation_mode: 'simulation', accuracy_metres: 0,
      observed_at: new Date(), received_at: new Date() });
  });
}

async function submit(auth, journeyId, input) {
  if (auth.role !== 'traveller') throw new AppError(403, 'Operation is not permitted', 'ROLE_FORBIDDEN');
  const observed = new Date(input.observedAt);
  if (observed.getTime() > Date.now() + 5 * 60 * 1000 || observed.getTime() < Date.now() - 24 * 60 * 60 * 1000) {
    throw new AppError(422, 'Location timestamp is invalid', 'VALIDATION_ERROR');
  }
  return withTransaction(async (connection) => {
    const scope = await repository.lockSubmissionScope(journeyId, auth.userId, connection);
    if (!scope) throw new AppError(403, 'Location sharing is not active', 'LOCATION_SHARING_FORBIDDEN');
    await repository.upsertLatest(journeyId, { ...input, observedAt: observed }, connection);
    return response(await repository.findForTraveller(journeyId, auth.userId, connection));
  });
}

async function current(auth, travellerId) {
  if (auth.role !== 'caretaker') throw new AppError(403, 'Operation is not permitted', 'ROLE_FORBIDDEN');
  return withTransaction(async (connection) => {
    const row = await repository.findAuthorizedCurrent(travellerId, auth.userId, connection);
    if (!row) throw new AppError(403, 'Live location is not shared', 'LOCATION_ACCESS_FORBIDDEN');
    return { journeyId: row.journey_id ? String(row.journey_id) : null, location: response(row) };
  });
}

async function authorized(auth, travellerId) {
  try { return await current(auth, travellerId); } catch { return null; }
}

module.exports = { authorized, current, submit, submitSimulation };
