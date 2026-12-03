import 'saved_place.dart';

/// The kinds of route J01 offers (Figma: Easiest, Fastest, Less walking).
enum RouteKind { easiest, fastest, lessWalking, walking, walkingBus }

enum JourneyNavigationMode { realGps, simulation }

/// What one journey step asks the traveller to do. A complete route walks
/// to a stop, boards, may ride and change buses, gets off (repeated for each
/// bus), then walks to the destination. A walking-only route is just the
/// last step.
enum StepKind {
  walkToStop,
  board,

  /// Stay on the bus (only while on a bus; when route data supplies it).
  ride,

  /// Get off one bus and onto the next (R04 "Change at …"); still on a bus.
  transfer,
  getOff,
  walkToDestination,
}

/// One instruction of a route, in the words the traveller will see. The
/// text comes from route data (verified routes later); the app never makes
/// up directions.
class JourneyStep {
  const JourneyStep({
    required this.kind,
    required this.instruction,
    this.position,
  });

  final StepKind kind;
  final String instruction;
  final GeoPoint? position;
}

/// Why a route cannot be started.
enum RouteIssue {
  /// No steps at all.
  noSteps,

  /// A step has no instruction.
  emptyInstruction,

  /// A bus is boarded but never left, or left without boarding.
  unmatchedBus,

  /// The last step does not reach the destination (Figma's alternative
  /// routes stop before the final walk; conflict C5).
  doesNotArrive,
}

/// One way to reach a saved place. Summary figures are optional: screens
/// show a figure only when the route data supplies it.
class TravelRoute {
  const TravelRoute({
    required this.id,
    required this.placeId,
    required this.kind,
    required this.steps,
    this.durationMinutes,
    this.busCount,
    this.transferCount,
    this.walkMinutes,
    this.isPractice = false,
    this.geometry = const [],
    this.originMode = PlaceOriginMode.savedPlace,
  });

  final String id;
  final String placeId;
  final RouteKind kind;
  final List<JourneyStep> steps;
  final int? durationMinutes;
  final int? busCount;
  final int? transferCount;
  final int? walkMinutes;

  /// Practice data, not real directions; screens say so.
  final bool isPractice;
  final List<GeoPoint> geometry;
  final PlaceOriginMode originMode;

  /// Problems that stop this route from being started, in order.
  List<RouteIssue> get issues {
    if (steps.isEmpty) return const [RouteIssue.noSteps];
    final found = <RouteIssue>[];
    if (steps.any((s) => s.instruction.trim().isEmpty)) {
      found.add(RouteIssue.emptyInstruction);
    }
    var onBus = false;
    var busOk = true;
    for (final step in steps) {
      switch (step.kind) {
        case StepKind.board:
          if (onBus) busOk = false;
          onBus = true;
        case StepKind.ride:
        case StepKind.transfer:
          if (!onBus) busOk = false;
        case StepKind.getOff:
          if (!onBus) busOk = false;
          onBus = false;
        case StepKind.walkToStop:
        case StepKind.walkToDestination:
          if (onBus) busOk = false;
      }
    }
    if (!busOk || onBus) found.add(RouteIssue.unmatchedBus);
    if (steps.last.kind != StepKind.walkToDestination) {
      found.add(RouteIssue.doesNotArrive);
    }
    return found;
  }

  /// Only a complete route can be started.
  bool get isComplete => issues.isEmpty;
}

/// What the journey screens start from: the destination and the chosen
/// route. Only a complete route can be started (`JourneyState.start`).
class JourneyPlan {
  const JourneyPlan({
    required this.place,
    required this.route,
    required this.destinationName,
    this.navigationMode = JourneyNavigationMode.realGps,
  });

  final SavedPlace place;
  final TravelRoute route;

  /// The place's name as the traveller saw it when starting, kept in the
  /// journey updates and trip record.
  final String destinationName;
  final JourneyNavigationMode navigationMode;

  /// Practice journeys are made up; they are never saved as trips or sent
  /// to a caretaker (FD39).
  bool get isPractice => route.isPractice;
}
