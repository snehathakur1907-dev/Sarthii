import 'package:sarthi/models/travel_route.dart';
import 'package:sarthi/models/saved_place.dart';

// TEST FIXTURES ONLY: generic practice wording with no real stops, roads or
// timings. The app's own route mock is empty (FD38).

const walk = JourneyStep(
  kind: StepKind.walkToStop,
  instruction: 'Walk to your bus stop',
);
const board = JourneyStep(
  kind: StepKind.board,
  instruction: 'Get on the blue bus',
);
const getOff = JourneyStep(
  kind: StepKind.getOff,
  instruction: 'Get off at your stop',
);
const arrive = JourneyStep(
  kind: StepKind.walkToDestination,
  instruction: 'Walk to the Centre',
);

TravelRoute easiest(String placeId, {bool practice = false}) => TravelRoute(
  id: 'easy',
  placeId: placeId,
  kind: RouteKind.easiest,
  steps: const [
    JourneyStep(
      kind: StepKind.walkToStop,
      instruction: 'Walk to your bus stop',
      position: GeoPoint(27.7172, 85.3240),
    ),
    JourneyStep(
      kind: StepKind.board,
      instruction: 'Get on the blue bus',
      position: GeoPoint(27.7178, 85.3246),
    ),
    JourneyStep(
      kind: StepKind.getOff,
      instruction: 'Get off at your stop',
      position: GeoPoint(27.7184, 85.3252),
    ),
    JourneyStep(
      kind: StepKind.walkToDestination,
      instruction: 'Walk to the Centre',
      position: GeoPoint(27.7190, 85.3260),
    ),
  ],
  durationMinutes: 35,
  busCount: 1,
  walkMinutes: 5,
  isPractice: practice,
  geometry: const [
    GeoPoint(27.7172, 85.3240),
    GeoPoint(27.7178, 85.3246),
    GeoPoint(27.7184, 85.3252),
    GeoPoint(27.7190, 85.3260),
  ],
);

/// Like Figma's alternative routes: it stops after the second bus (C5).
TravelRoute incompleteFastest(String placeId) => TravelRoute(
  id: 'fast',
  placeId: placeId,
  kind: RouteKind.fastest,
  steps: const [walk, board, getOff, board],
  durationMinutes: 28,
  busCount: 2,
  transferCount: 1,
);

/// No figures supplied; a walking-only route.
TravelRoute walkingOnly(String placeId) => TravelRoute(
  id: 'walk',
  placeId: placeId,
  kind: RouteKind.lessWalking,
  steps: const [arrive],
);

const ride = JourneyStep(
  kind: StepKind.ride,
  instruction: 'Stay on the bus and count the stops',
);
const change = JourneyStep(
  kind: StepKind.transfer,
  instruction: 'Get off and wait for the next bus',
);

/// Every step kind once: walk, board, ride, change, get off, walk.
TravelRoute withChange(String placeId) => TravelRoute(
  id: 'change',
  placeId: placeId,
  kind: RouteKind.fastest,
  steps: const [walk, board, ride, change, getOff, arrive],
  busCount: 2,
  transferCount: 1,
);
