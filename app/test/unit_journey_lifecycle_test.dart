import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarthi/l10n/generated/app_localizations.dart';
import 'package:sarthi/mock/mock_account_link_service.dart';
import 'package:sarthi/mock/mock_alert_service.dart';
import 'package:sarthi/mock/mock_journey_monitor_service.dart';
import 'package:sarthi/mock/mock_trip_history_service.dart';
import 'package:sarthi/mock/practice_journey.dart';
import 'package:sarthi/models/journey_snapshot.dart';
import 'package:sarthi/models/linked_caretaker.dart';
import 'package:sarthi/models/saved_place.dart';
import 'package:sarthi/models/signed_in_account.dart';
import 'package:sarthi/models/travel_route.dart';
import 'package:sarthi/models/trip_record.dart';
import 'package:sarthi/models/user_role.dart';
import 'package:sarthi/providers/journey_state.dart';
import 'package:sarthi/providers/session_state.dart';
import 'package:sarthi/services/journey_monitor_service.dart';
import 'package:sarthi/services/journey_reporter.dart';
import 'package:sarthi/services/trip_history_service.dart';

import 'fixtures/route_fixtures.dart';

const asha = SignedInAccount(id: 't1', role: UserRole.traveller, name: 'A');
const place = SavedPlace(id: 't1-centre', kind: PlaceKind.centre);

/// One shared set of mocks, wired as in the app, with test-fixture links.
class World {
  World()
    : links = MockAccountLinkService.byTraveller(
        const {
          't1': [
            LinkedCaretaker(id: 'c1', name: 'One'),
            LinkedCaretaker(id: 'c2', name: 'Two'),
          ],
        },
        travellerNames: const {'t1': 'A'},
      ) {
    journeys = MockJourneyMonitorService(links: links);
    alerts = MockAlertService(links: links);
    trips = MockTripHistoryService(links: links);
    session = SessionState()..signIn(asha);
    state = JourneyState(
      session,
      reporter: JourneyReporter(
        journeys: journeys,
        alerts: alerts,
        trips: trips,
      ),
      clock: () => now,
    );
  }

  final MockAccountLinkService links;
  late final MockJourneyMonitorService journeys;
  late final MockAlertService alerts;
  late final MockTripHistoryService trips;
  late final SessionState session;
  late final JourneyState state;
  DateTime now = DateTime(2026, 11, 27, 8);

  JourneyPlan plan(TravelRoute route) =>
      JourneyPlan(place: place, route: route, destinationName: 'Centre');

  Future<JourneySnapshot?> seen([String caretaker = 'c1']) async {
    await pumpEventQueue();
    return journeys.currentJourney(caretakerId: caretaker, travellerId: 't1');
  }

  Future<int> alertCount() async {
    await pumpEventQueue();
    return (await alerts.alerts(caretakerId: 'c1', travellerId: 't1')).length;
  }

  Future<List<TripRecord>> ownTrips() async {
    await pumpEventQueue();
    return trips.recentTrips('t1');
  }
}

void main() {
  test(
    'start, steps and back are shared with every linked caretaker',
    () async {
      final w = World();
      expect(w.state.start(w.plan(withChange('p'))), isTrue);
      var snap = await w.seen();
      expect(snap!.status, JourneyStatus.active);
      expect(snap.currentStep, 0);
      expect(snap.toName, 'Centre');
      expect(snap.updatedAt, w.now);
      expect((await w.seen('c2'))!.id, snap.id);

      w.now = w.now.add(const Duration(minutes: 3));
      w.state.advance(0);
      snap = await w.seen();
      expect((snap!.currentStep, snap.updatedAt), (1, w.now));
      w.state.back();
      expect((await w.seen())!.currentStep, 0);
    },
  );

  test('only one journey at a time', () {
    final w = World();
    expect(w.state.start(w.plan(easiest('p'))), isTrue);
    expect(w.state.start(w.plan(withChange('p'))), isFalse);
    expect(w.state.plan!.route.id, 'easy');
  });

  test('pause keeps the step; nothing moves while paused', () async {
    final w = World();
    w.state.start(w.plan(easiest('p')));
    w.state.advance(0);
    expect(w.state.pause(), isTrue);
    expect(w.state.pause(), isFalse);
    expect(w.state.advance(1), isFalse);
    expect((await w.seen())!.status, JourneyStatus.paused);
    expect(w.state.resume(), isTrue);
    expect(w.state.step, 1);
    expect((await w.seen())!.status, JourneyStatus.active);
  });

  test(
    'Bus is late: boarding only, one alert, then back to the step',
    () async {
      final w = World();
      w.state.start(w.plan(easiest('p')));
      expect(w.state.reportDelay(), isFalse, reason: 'walking step');
      w.state.advance(0);
      expect(w.state.reportDelay(), isTrue);
      expect(w.state.reportDelay(), isFalse, reason: 'second tap');
      expect((await w.seen())!.status, JourneyStatus.delayed);
      expect(await w.alertCount(), 1);
      expect(w.state.keepWaiting(), isTrue);
      expect(w.state.phase, JourneyPhase.waiting);
      expect(w.state.busArrived(), isTrue);
      expect((w.state.phase, w.state.step), (JourneyPhase.active, 1));
    },
  );

  test('sharing off hides the journey and its alerts at once', () async {
    final w = World();
    w.state.start(w.plan(easiest('p')));
    w.state.advance(0);
    w.state.setSharing(false);
    expect(await w.seen(), isNull);
    w.state.reportDelay();
    w.state.busArrived();
    w.state.advance(1);
    expect(await w.seen(), isNull);
    expect(await w.alertCount(), 0);
    expect(w.state.isActive, isTrue, reason: 'the journey goes on');
    expect(await w.links.linkedCaretakers('t1'), hasLength(2));

    w.state.setSharing(true);
    expect((await w.seen())!.currentStep, 2);
    w.state.endJourney();
    // Sharing was off for part of the trip: only the traveller sees it.
    expect((await w.ownTrips()).single.shared, isFalse);
    expect(
      await w.trips.tripsForCaretaker(caretakerId: 'c1', travellerId: 't1'),
      isEmpty,
    );
  });

  test('ending early: shared as ended, recorded once', () async {
    final w = World();
    w.state.start(w.plan(easiest('p')));
    final started = w.now;
    w.now = w.now.add(const Duration(minutes: 9));
    expect(w.state.endJourney(), isTrue);
    expect(w.state.endJourney(), isFalse);
    expect((await w.seen())!.status, JourneyStatus.ended);
    final trip = (await w.ownTrips()).single;
    expect(trip.outcome, TripOutcome.endedEarly);
    expect((trip.startedAt, trip.endedAt), (started, w.now));
    expect(trip.placeId, 't1-centre');
    expect(trip.shared, isTrue);
  });

  test('arrival: shared as arrived, recorded once for both roles', () async {
    final w = World();
    w.state.start(w.plan(easiest('p')));
    for (var i = 0; i < 4; i++) {
      w.state.advance(i);
    }
    w.state.advance(3);
    expect((await w.seen())!.status, JourneyStatus.arrived);
    expect(w.state.endJourney(), isFalse);
    expect((await w.ownTrips()).single.outcome, TripOutcome.arrived);
    expect(
      await w.trips.tripsForCaretaker(caretakerId: 'c2', travellerId: 't1'),
      hasLength(1),
    );
    // A recorded trip id cannot be recorded twice.
    expect(await w.trips.record('t1', (await w.ownTrips()).single), isFalse);
  });

  test('unlinking mid-journey stops that caretaker only', () async {
    final w = World();
    w.state.start(w.plan(easiest('p')));
    await w.links.unlink(account: asha, otherId: 'c1');
    w.state.advance(0);
    await pumpEventQueue();
    await expectLater(
      w.journeys.currentJourney(caretakerId: 'c1', travellerId: 't1'),
      throwsA(isA<JourneyAccessDeniedException>()),
    );
    expect((await w.seen('c2'))!.currentStep, 1);
    w.state.endJourney();
    await pumpEventQueue();
    await expectLater(
      w.trips.tripsForCaretaker(caretakerId: 'c1', travellerId: 't1'),
      throwsA(isA<TripsAccessDeniedException>()),
    );
    expect(await w.ownTrips(), hasLength(1));
  });

  test('practice journeys report nothing', () async {
    final w = World();
    w.state.start(practiceJourney(lookupAppLocalizations(const Locale('en'))));
    w.state.advance(0);
    w.state.reportDelay();
    w.state.busArrived();
    w.state.pause();
    w.state.resume();
    w.state.endJourney();
    expect(await w.seen(), isNull);
    expect(await w.alertCount(), 0);
    expect(await w.ownTrips(), isEmpty);
  });

  test('signing out ends an unfinished journey and records it', () async {
    final w = World();
    w.state.start(w.plan(easiest('p')));
    w.session.signOut();
    expect(w.state.isActive, isFalse);
    expect((await w.ownTrips()).single.outcome, TripOutcome.endedEarly);
  });
}
