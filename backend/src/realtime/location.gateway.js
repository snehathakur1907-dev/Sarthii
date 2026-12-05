const { Server } = require('socket.io');
const authRepository = require('../repositories/auth.repository');
const alertService = require('../services/alert.service');
const destinationService = require('../services/destination-route.service');
const journeyService = require('../services/journey.service');
const locationService = require('../services/location.service');
const { verifyAccessToken } = require('../services/token.service');

let activeServer;

function authenticate(socket, next) {
  Promise.resolve().then(async () => {
    const token = socket.handshake.auth?.token;
    if (typeof token !== 'string') throw new Error('unauthorized');
    const payload = verifyAccessToken(token);
    const session = await authRepository.findActiveSessionUser(payload.sid, payload.sub);
    if (!session || session.role !== payload.role) throw new Error('unauthorized');
    socket.data.auth = {
      userId: String(session.user_id), role: session.role,
      sessionId: String(session.session_id), expiresAt: payload.exp * 1000,
    };
    next();
  }).catch(() => next(new Error('unauthorized')));
}

async function sessionIsActive(socket) {
  const auth = socket.data.auth;
  if (!auth || Date.now() >= auth.expiresAt) return false;
  const session = await authRepository.findActiveSessionUser(auth.sessionId, auth.userId);
  return Boolean(session && session.role === auth.role);
}

function locationInput(value) {
  if (!value || typeof value !== 'object') return null;
  const { journeyId, latitude, longitude, accuracyMetres, observedAt } = value;
  if (typeof journeyId !== 'string' || !/^[1-9]\d*$/.test(journeyId) ||
      typeof latitude !== 'number' || latitude < -90 || latitude > 90 ||
      typeof longitude !== 'number' || longitude < -180 || longitude > 180 ||
      typeof accuracyMetres !== 'number' || accuracyMetres < 0 ||
      typeof observedAt !== 'string' || !Number.isFinite(Date.parse(observedAt))) return null;
  return { journeyId, latitude, longitude, accuracyMetres, observedAt };
}

async function distribute(io, location) {
  const sockets = await io.fetchSockets();
  await Promise.all(sockets.map(async (socket) => {
    if (socket.data.auth?.role !== 'caretaker' || !socket.data.travellerId) return;
    if (!await sessionIsActive(socket)) {
      socket.emit('session:expired');
      socket.disconnect(true);
      return;
    }
    const scope = await locationService.authorized(socket.data.auth, socket.data.travellerId);
    if (scope?.journeyId === location.journeyId) socket.emit('location:update', location);
    else if (!scope) {
      socket.data.travellerId = null;
      socket.emit('location:revoked');
    }
  }));
}

async function revalidateSubscriptions(io) {
  const sockets = await io.fetchSockets();
  await Promise.all(sockets.map(async (socket) => {
    if (!await sessionIsActive(socket)) {
      socket.emit('session:expired');
      socket.disconnect(true);
      return;
    }
    if (socket.data.auth?.role !== 'caretaker') return;
    if (socket.data.travellerId) {
      const scope = await locationService.authorized(
        socket.data.auth,
        socket.data.travellerId,
      );
      if (!scope) {
        socket.data.travellerId = null;
        socket.emit('location:revoked');
      }
    }
    const alertTravellers = socket.data.alertTravellers;
    if (alertTravellers instanceof Set) {
      for (const travellerId of [...alertTravellers]) {
        if (!await alertService.authorizeSubscription(socket.data.auth, travellerId)) {
          alertTravellers.delete(travellerId);
          socket.emit('alerts:revoked', { travellerId });
        }
      }
    }
    for (const field of ['destinationTravellers', 'journeyTravellers']) {
      const subscriptions = socket.data[field];
      if (!(subscriptions instanceof Set)) continue;
      for (const travellerId of [...subscriptions]) {
        if (!await destinationService.authorizeSubscription(socket.data.auth, travellerId)) {
          subscriptions.delete(travellerId);
          socket.emit(
            field === 'destinationTravellers' ? 'destinations:revoked' : 'journey:revoked',
            { travellerId },
          );
        }
      }
    }
  }));
}

async function notifyDestinationsChanged(travellerId) {
  const io = activeServer;
  if (!io) return;
  const sockets = await io.fetchSockets();
  await Promise.all(sockets.map(async (socket) => {
    if (!socket.data.destinationTravellers?.has(String(travellerId))) return;
    if (!await sessionIsActive(socket) ||
        !await destinationService.authorizeSubscription(socket.data.auth, travellerId)) return;
    socket.emit('destinations:changed', { travellerId: String(travellerId) });
  }));
}

async function notifyJourneyChanged(journey) {
  const io = activeServer;
  if (!io || !journey) return;
  const sockets = await io.fetchSockets();
  await Promise.all(sockets.map(async (socket) => {
    if (!socket.data.journeyTravellers?.has(String(journey.travellerId))) return;
    if (!await sessionIsActive(socket) ||
        !await journeyService.authorizeUpdate(
          socket.data.auth, journey.travellerId, journey.id,
        )) return;
    socket.emit('journey:changed', {
      travellerId: String(journey.travellerId),
      journeyId: String(journey.id),
    });
  }));
}

async function deliverToSocket(socket, alert, recipient) {
  return new Promise((resolve) => {
    socket.timeout(1500).emit('alert:new', alert, async (error, result) => {
      if (!error && result?.success === true) {
        try {
          await alertService.markNotified(alert.id, recipient.link_id);
          resolve(true);
          return;
        } catch {}
      }
      resolve(false);
    });
  });
}

async function deliverAlert(alert) {
  const io = activeServer;
  if (!io) return false;
  const sockets = await io.fetchSockets();
  const results = await Promise.all(sockets.map(async (socket) => {
    if (!await sessionIsActive(socket) || socket.data.auth?.role !== 'caretaker') {
      return false;
    }
    if (!socket.data.alertTravellers?.has(alert.travellerId)) return false;
    const recipient = await alertService.authorizedRecipient(
      alert.id,
      socket.data.auth.userId,
    );
    if (!recipient || String(recipient.traveller_id) !== alert.travellerId) {
      return false;
    }
    return deliverToSocket(socket, alert, recipient);
  }));
  return results.some(Boolean);
}

function attachRealtime(httpServer, corsOrigins = []) {
  const io = new Server(httpServer, {
    cors: { origin: corsOrigins.length === 0 ? false : corsOrigins, credentials: false },
    transports: ['websocket'], maxHttpBufferSize: 16 * 1024,
  });
  io.use(authenticate);
  const authorizationTimer = setInterval(() => {
    revalidateSubscriptions(io).catch(() => {});
  }, 1000);
  authorizationTimer.unref();
  io.engine.once('close', () => clearInterval(authorizationTimer));
  io.on('connection', (socket) => {
    socket.data.alertTravellers = new Set();
    socket.data.destinationTravellers = new Set();
    socket.data.journeyTravellers = new Set();
    const subscribeToTraveller = (field, failureCode) => async (
      value, acknowledge = () => {},
    ) => {
      try {
        if (!await sessionIsActive(socket)) throw new Error('unauthorized');
        const travellerId = value?.travellerId;
        if (typeof travellerId !== 'string' || !/^[1-9]\d*$/.test(travellerId) ||
            !await destinationService.authorizeSubscription(socket.data.auth, travellerId)) {
          throw new Error('forbidden');
        }
        socket.data[field].add(travellerId);
        acknowledge({ success: true });
      } catch {
        acknowledge({ success: false, code: failureCode });
      }
    };
    socket.on('destinations:subscribe', subscribeToTraveller(
      'destinationTravellers', 'DESTINATION_ACCESS_FORBIDDEN',
    ));
    socket.on('journey:subscribe', subscribeToTraveller(
      'journeyTravellers', 'JOURNEY_ACCESS_FORBIDDEN',
    ));
    socket.on('alerts:subscribe', async (value, acknowledge = () => {}) => {
      try {
        if (!await sessionIsActive(socket)) throw new Error('unauthorized');
        const travellerId = value?.travellerId;
        if (typeof travellerId !== 'string' || !/^[1-9]\d*$/.test(travellerId) ||
            !await alertService.authorizeSubscription(socket.data.auth, travellerId)) {
          throw new Error('forbidden');
        }
        socket.data.alertTravellers.add(travellerId);
        acknowledge({ success: true });
      } catch {
        acknowledge({ success: false, code: 'ALERT_ACCESS_FORBIDDEN' });
      }
    });
    socket.on('location:subscribe', async (value, acknowledge = () => {}) => {
      try {
        if (!await sessionIsActive(socket)) throw new Error('unauthorized');
        const travellerId = value?.travellerId;
        if (socket.data.auth.role !== 'caretaker' || typeof travellerId !== 'string' || !/^[1-9]\d*$/.test(travellerId)) throw new Error('forbidden');
        const scope = await locationService.current(socket.data.auth, travellerId);
        socket.data.travellerId = travellerId;
        acknowledge({ success: true, ...scope });
      } catch { acknowledge({ success: false, code: 'LOCATION_ACCESS_FORBIDDEN' }); }
    });
    socket.on('location:update', async (value, acknowledge = () => {}) => {
      try {
        if (!await sessionIsActive(socket)) throw new Error('unauthorized');
        const input = locationInput(value);
        if (!input) throw new Error('invalid');
        const location = await locationService.submit(
          socket.data.auth, input.journeyId, input,
        );
        acknowledge({ success: true, location });
        await distribute(io, location);
      } catch { acknowledge({ success: false, code: 'LOCATION_UPDATE_REJECTED' }); }
    });
    socket.on('simulation:update', async (value, acknowledge = () => {}) => {
      try {
        if (!await sessionIsActive(socket) || typeof value?.journeyId !== 'string' ||
            !Number.isInteger(value?.stepIndex)) throw new Error('invalid');
        const location = await locationService.submitSimulation(
          socket.data.auth, value.journeyId, value.stepIndex,
        );
        acknowledge({ success: true, location });
        await distribute(io, location);
      } catch { acknowledge({ success: false, code: 'SIMULATION_UPDATE_REJECTED' }); }
    });
  });
  activeServer = io;
  io.engine.once('close', () => {
    if (activeServer === io) activeServer = null;
  });
  return io;
}

module.exports = {
  attachRealtime,
  deliverAlert,
  notifyDestinationsChanged,
  notifyJourneyChanged,
};
