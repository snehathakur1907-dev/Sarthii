import '../models/caretaker_alert.dart';
import '../models/journey_snapshot.dart';
import '../models/trip_record.dart';
import 'alert_service.dart';
import 'journey_monitor_service.dart';
import 'trip_history_service.dart';

/// Sends a real journey's events to the existing shared services: journey
/// updates (C06/C08), traveller-raised alerts and the trip record. It holds
/// no data of its own. `JourneyState` never calls it for practice journeys
/// and only publishes or raises alerts while sharing is on (FD40). A
/// failed send never stops the traveller's journey.
class JourneyReporter {
  const JourneyReporter({
    required this.journeys,
    required this.alerts,
    required this.trips,
  });

  final JourneyMonitorService journeys;
  final AlertService alerts;
  final TripHistoryService trips;

  /// True when the service accepted the update.
  Future<bool> publish(String travellerId, JourneySnapshot snapshot) =>
      _quietly(() => journeys.publish(travellerId, snapshot));

  Future<bool> withdraw(String travellerId) =>
      _quietly(() => journeys.withdraw(travellerId));

  Future<bool> raiseDelay(String travellerId, String lastStep) => _quietly(
    () => alerts.raise(
      travellerId: travellerId,
      kind: AlertKind.runningLate,
      lastStep: lastStep,
    ),
  );

  Future<bool> record(String travellerId, TripRecord trip) =>
      _quietly(() => trips.record(travellerId, trip));

  static Future<bool> _quietly(Future<Object?> Function() send) async {
    try {
      await send();
      return true;
    } on Exception {
      // The traveller keeps travelling; the backend phase adds retries.
      return false;
    }
  }
}
