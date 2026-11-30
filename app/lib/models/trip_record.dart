/// How a finished trip ended.
enum TripOutcome { arrived, endedEarly }

/// One finished trip of a traveller, as recorded by journeys (3G). Holds
/// only what Y01/Y02 show: place names, times and outcome; no route,
/// coordinates or steps. [fromName] may be empty: journeys know where they
/// go, not where they started.
class TripRecord {
  const TripRecord({
    required this.id,
    required this.fromName,
    required this.toName,
    required this.startedAt,
    required this.outcome,
    this.endedAt,
    this.placeId,
    this.shared = true,
  });

  final String id;
  final String fromName;
  final String toName;
  final DateTime startedAt;
  final DateTime? endedAt;
  final TripOutcome outcome;

  /// The traveller's saved place the trip went to, when there is one; used
  /// to repeat the trip.
  final String? placeId;

  /// False when the traveller turned journey sharing off during the trip;
  /// then only the traveller sees it in their history (FD40).
  final bool shared;
}
