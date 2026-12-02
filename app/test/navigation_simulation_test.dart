import 'package:flutter_test/flutter_test.dart';
import 'package:sarthi/models/saved_place.dart';
import 'package:sarthi/models/signed_in_account.dart';
import 'package:sarthi/models/travel_route.dart';
import 'package:sarthi/models/user_role.dart';
import 'package:sarthi/providers/journey_state.dart';
import 'package:sarthi/providers/session_state.dart';
import 'package:sarthi/services/journey_lifecycle_service.dart';

class _Lifecycle implements JourneyLifecycleService {
  JourneyPlan? plan;

  @override
  Future<RestoredJourney> start({
    required JourneyPlan plan,
    required bool sharing,
    required String idempotencyKey,
  }) async {
    this.plan = plan;
    return RestoredJourney(
      id: '42',
      plan: plan,
      currentStep: 0,
      status: JourneyLifecycleStatus.active,
      sharing: sharing,
      startedAt: DateTime(2026, 11, 30),
    );
  }

  @override
  Future<void> recordEvent({
    required String journeyId,
    required String eventType,
    int? stepIndex,
    required String idempotencyKey,
  }) async {}

  @override
  Future<RestoredJourney?> restoreCurrent() async => null;

  @override
  Future<void> setSharing(String journeyId, bool enabled) async {}
}

void main() {
  test(
    'simulation sends server waypoints after start and accepted progress',
    () async {
      final session = SessionState()
        ..signIn(
          const SignedInAccount(
            id: '5',
            role: UserRole.traveller,
            name: 'Traveller',
          ),
        );
      final updates = <(String, int)>[];
      final lifecycle = _Lifecycle();
      final state = JourneyState(
        session,
        lifecycle: lifecycle,
        simulationProgress: (journeyId, step) async {
          updates.add((journeyId, step));
        },
      );
      final route = TravelRoute(
        id: '9',
        placeId: '7',
        kind: RouteKind.walking,
        steps: const [
          JourneyStep(
            kind: StepKind.walkToStop,
            instruction: 'Walk straight.',
            position: GeoPoint(27.717245, 85.323960),
          ),
          JourneyStep(
            kind: StepKind.walkToDestination,
            instruction: 'You have arrived.',
            position: GeoPoint(27.719000, 85.326000),
          ),
        ],
      );
      final started = state.start(
        JourneyPlan(
          place: const SavedPlace(
            id: '7',
            kind: PlaceKind.work,
            name: 'Demo Work',
          ),
          route: route,
          destinationName: 'Demo Work',
          navigationMode: JourneyNavigationMode.simulation,
        ),
      );
      expect(started, isTrue);
      await state.synchronize();
      expect(updates, [('42', 0)]);

      expect(state.advance(0), isTrue);
      await state.synchronize();
      expect(updates, [('42', 0), ('42', 1)]);
      state.dispose();
      session.dispose();
    },
  );
}
