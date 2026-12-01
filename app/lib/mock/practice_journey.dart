import '../l10n/generated/app_localizations.dart';
import '../models/saved_place.dart';
import '../models/travel_route.dart';

/// PRACTICE DATA ONLY (FD39): a made-up journey for learning the journey
/// screens. Its wording is generic, with no real roads, stops, times or
/// directions, and every screen says it is practice. It is never offered as
/// a route to a saved place, never saved as a trip and never sent to a
/// caretaker.
const practicePlaceId = 'practice';

JourneyPlan practiceJourney(AppLocalizations l10n) => JourneyPlan(
  place: const SavedPlace(id: practicePlaceId, kind: PlaceKind.other),
  destinationName: l10n.practicePlace,
  route: TravelRoute(
    id: 'practice-route',
    placeId: practicePlaceId,
    kind: RouteKind.easiest,
    isPractice: true,
    steps: [
      JourneyStep(
        kind: StepKind.walkToStop,
        instruction: l10n.practiceStepWalk,
      ),
      JourneyStep(kind: StepKind.board, instruction: l10n.practiceStepBoard),
      JourneyStep(kind: StepKind.ride, instruction: l10n.practiceStepRide),
      JourneyStep(kind: StepKind.getOff, instruction: l10n.practiceStepGetOff),
      JourneyStep(
        kind: StepKind.walkToDestination,
        instruction: l10n.practiceStepWalkToPlace,
      ),
    ],
  ),
);
