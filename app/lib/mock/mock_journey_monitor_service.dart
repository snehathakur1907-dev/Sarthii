import '../models/journey_snapshot.dart';
import '../services/journey_monitor_service.dart';
import '../services/linked_traveller_service.dart';
import 'link_check.dart';

/// TEMPORARY in-memory journey snapshots, per traveller id (FD8).
///
/// Empty by default. The traveller's journey screens publish to it while
/// sharing is on (3G.3); no position or progress is invented. Tests pass
/// [journeys] as fixtures.
class MockJourneyMonitorService implements JourneyMonitorService {
  MockJourneyMonitorService({
    Map<String, JourneySnapshot> journeys = const {},
    this.links,
  }) : _journeys = Map.of(journeys);

  /// Caretaker → traveller links, asked on every call.
  final LinkedTravellerService? links;
  final Map<String, JourneySnapshot> _journeys;

  @override
  Future<JourneySnapshot?> currentJourney({
    required String caretakerId,
    required String travellerId,
    String? journeyId,
  }) async {
    if (!await isLinked(links, caretakerId, travellerId)) {
      throw const JourneyAccessDeniedException();
    }
    final journey = _journeys[travellerId];
    return journeyId == null || journey?.id == journeyId ? journey : null;
  }

  @override
  Future<void> publish(String travellerId, JourneySnapshot snapshot) async =>
      _journeys[travellerId] = snapshot;

  @override
  Future<void> withdraw(String travellerId) async =>
      _journeys.remove(travellerId);
}
