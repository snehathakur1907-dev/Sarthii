import '../models/travel_route.dart';

enum JourneyLifecycleStatus { active, paused, delayed, completed, ended }

class RestoredJourney {
  const RestoredJourney({
    required this.id,
    required this.plan,
    required this.currentStep,
    required this.status,
    required this.sharing,
    required this.startedAt,
  });

  final String id;
  final JourneyPlan plan;
  final int currentStep;
  final JourneyLifecycleStatus status;
  final bool sharing;
  final DateTime startedAt;
}

abstract interface class JourneyLifecycleService {
  Future<RestoredJourney> start({
    required JourneyPlan plan,
    required bool sharing,
    required String idempotencyKey,
  });

  Future<RestoredJourney?> restoreCurrent();

  Future<void> recordEvent({
    required String journeyId,
    required String eventType,
    int? stepIndex,
    required String idempotencyKey,
  });

  Future<void> setSharing(String journeyId, bool enabled);
}
