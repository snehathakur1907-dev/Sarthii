const AppError = require('../utils/app-error');

const endpoint = process.env.PEDESTRIAN_ROUTING_URL || 'https://valhalla1.openstreetmap.de/route';

function direction(instruction) {
  const value = instruction.toLowerCase();
  if (value.includes('left')) return 'left';
  if (value.includes('right')) return 'right';
  return 'straight';
}

// Valhalla returns an encoded polyline with six decimal places. Decoding it
// locally avoids adding a routing SDK or exposing a key in the mobile app.
function decodeShape(value) {
  if (typeof value !== 'string') return [];
  const points = [];
  let index = 0;
  let latitude = 0;
  let longitude = 0;
  while (index < value.length) {
    const deltas = [];
    for (let coordinate = 0; coordinate < 2; coordinate += 1) {
      let result = 0;
      let shift = 0;
      let byte;
      do {
        if (index >= value.length) return [];
        byte = value.charCodeAt(index++) - 63;
        result |= (byte & 0x1f) << shift;
        shift += 5;
      } while (byte >= 0x20);
      deltas.push((result & 1) ? ~(result >> 1) : (result >> 1));
    }
    latitude += deltas[0];
    longitude += deltas[1];
    points.push([longitude / 1e6, latitude / 1e6]);
  }
  return points;
}

function card(maneuver, coordinates, offset = 0) {
  const index = Math.min(Number(maneuver.begin_shape_index ?? 0), coordinates.length - 1);
  const point = coordinates[Math.max(0, index)];
  const metres = Math.max(1, Math.round(Number(maneuver.length ?? 0) * 1000));
  const turn = direction(String(maneuver.instruction ?? 'Continue'));
  const en = turn === 'left' ? `Turn left and walk ${metres} metres.`
    : turn === 'right' ? `Turn right and walk ${metres} metres.`
      : `Walk straight for ${metres} metres.`;
  const ne = turn === 'left' ? `बायाँ मोडेर ${metres} मिटर हिँड्नुहोस्।`
    : turn === 'right' ? `दायाँ मोडेर ${metres} मिटर हिँड्नुहोस्।`
      : `${metres} मिटर सीधा हिँड्नुहोस्।`;
  return {
    sequence: offset,
    stepType: 'walk',
    instructionEn: en,
    instructionNe: ne,
    latitude: point[1],
    longitude: point[0],
  };
}

async function walking(origin, destination) {
  const request = {
    locations: [
      { lat: origin.latitude, lon: origin.longitude },
      { lat: destination.latitude, lon: destination.longitude },
    ],
    costing: 'pedestrian',
    units: 'kilometers',
    language: 'en-US',
    shape_format: 'geojson',
  };
  let response;
  try {
    response = await fetch(endpoint, {
      method: 'POST',
      headers: { 'content-type': 'application/json', 'x-client-id': 'com.sarthi.sarthi' },
      body: JSON.stringify(request),
      signal: AbortSignal.timeout(10000),
    });
  } catch {
    throw new AppError(503, 'Walking directions are unavailable', 'ROUTING_UNAVAILABLE');
  }
  if (!response.ok) throw new AppError(422, 'No walking route was found', 'ROUTE_NOT_FOUND');
  const value = await response.json();
  const leg = value?.trip?.legs?.[0];
  const coordinates = Array.isArray(leg?.shape?.coordinates)
    ? leg.shape.coordinates
    : decodeShape(leg?.shape);
  if (!Array.isArray(coordinates) || coordinates.length < 2 || !Array.isArray(leg?.maneuvers)) {
    throw new AppError(503, 'Walking directions are unavailable', 'ROUTING_UNAVAILABLE');
  }
  return {
    geometry: coordinates.map((point) => ({ latitude: Number(point[1]), longitude: Number(point[0]) })),
    distanceMetres: Math.round(Number(value.trip.summary.length) * 1000),
    estimatedMinutes: Math.max(1, Math.ceil(Number(value.trip.summary.time) / 60)),
    steps: leg.maneuvers.filter((item) => Number(item.length) > 0).map((item, index) => card(item, coordinates, index + 1)),
  };
}

async function generate(input) {
  if (input.routeType === 'walking') {
    const route = await walking(input.origin, input.destination);
    route.steps.push({
      sequence: route.steps.length + 1, stepType: 'arrive',
      instructionEn: `You have arrived at ${input.destinationName}.`,
      instructionNe: `तपाईं ${input.destinationName} पुग्नुभयो।`,
      latitude: input.destination.latitude, longitude: input.destination.longitude,
    });
    return route;
  }
  const before = await walking(input.origin, input.boarding);
  const after = await walking(input.exit, input.destination);
  const steps = [...before.steps];
  steps.push({ sequence: steps.length + 1, stepType: 'board', instructionEn: 'Board the bus at the configured boarding point.', instructionNe: 'तोकिएको चढ्ने स्थानमा बस चढ्नुहोस्।', latitude: input.boarding.latitude, longitude: input.boarding.longitude });
  steps.push({ sequence: steps.length + 1, stepType: 'alight', instructionEn: 'Get off at the configured exit point.', instructionNe: 'तोकिएको ओर्लने स्थानमा बसबाट ओर्लनुहोस्।', latitude: input.exit.latitude, longitude: input.exit.longitude });
  for (const step of after.steps) steps.push({ ...step, sequence: steps.length + 1 });
  steps.push({ sequence: steps.length + 1, stepType: 'arrive', instructionEn: `You have arrived at ${input.destinationName}.`, instructionNe: `तपाईं ${input.destinationName} पुग्नुभयो।`, latitude: input.destination.latitude, longitude: input.destination.longitude });
  return {
    geometry: [...before.geometry, { ...input.boarding }, { ...input.exit }, ...after.geometry],
    distanceMetres: before.distanceMetres + after.distanceMetres,
    estimatedMinutes: before.estimatedMinutes + after.estimatedMinutes,
    steps,
  };
}

module.exports = { generate };
