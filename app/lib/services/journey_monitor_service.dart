import '../models/journey_snapshot.dart';

/// Thrown when a caretaker asks about a traveller not linked to them.
class JourneyAccessDeniedException implements Exception {
  const JourneyAccessDeniedException();
}

/// Thrown when journey information cannot be loaded.
class JourneyUnavailableException implements Exception {
  const JourneyUnavailableException();
}

/// The latest shared journey of a linked traveller (C06, C08). The
/// traveller's journey screens publish it while sharing is on and withdraw
/// it when sharing is turned off; caretakers read it with the link checked
/// on every call. No endpoints are assumed here.
abstract interface class JourneyMonitorService {
  /// Null when the traveller is not sharing a journey.
  Future<JourneySnapshot?> currentJourney({
    required String caretakerId,
    required String travellerId,
    String? journeyId,
  });

  /// The traveller's latest journey state (replaces the previous one).
  Future<void> publish(String travellerId, JourneySnapshot snapshot);

  /// Removes the traveller's journey, so caretakers see nothing of it.
  Future<void> withdraw(String travellerId);
}
