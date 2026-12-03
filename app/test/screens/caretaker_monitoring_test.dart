import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:sarthi/mock/mock_alert_service.dart';
import 'package:sarthi/mock/mock_journey_monitor_service.dart';
import 'package:sarthi/mock/mock_account_link_service.dart';
import 'package:sarthi/mock/mock_trip_history_service.dart';
import 'package:sarthi/models/caretaker_alert.dart';
import 'package:sarthi/models/journey_snapshot.dart';
import 'package:sarthi/models/live_location.dart';
import 'package:sarthi/models/saved_place.dart';
import 'package:sarthi/models/travel_route.dart';
import 'package:sarthi/models/linked_traveller.dart';
import 'package:sarthi/models/signed_in_account.dart';
import 'package:sarthi/models/trip_record.dart';
import 'package:sarthi/models/user_role.dart';
import 'package:sarthi/routes/app_route_names.dart';
import 'package:sarthi/screens/caretaker/alerts/alerts_screen.dart';
import 'package:sarthi/screens/caretaker/dashboard/caretaker_dashboard_screen.dart';
import 'package:sarthi/screens/caretaker/journey_history/journey_history_screen.dart';
import 'package:sarthi/services/alert_service.dart';
import 'package:sarthi/services/auth_service.dart';
import 'package:sarthi/services/journey_monitor_service.dart';
import 'package:sarthi/services/live_location_service.dart';
import 'package:sarthi/services/realtime_sync_service.dart';
import 'package:sarthi/services/trip_history_service.dart';

import '../helpers/fake_auth_service.dart';
import '../helpers/fake_realtime_sync_service.dart';
import '../helpers/pump_app.dart';
import '../helpers/pump_sarthi.dart';

// Test fixtures only: the app's own mocks hold no journeys, alerts or
// trips (3G/3H produce them).
const asha = LinkedTraveller(id: 't-asha', name: 'Asha');
const bina = LinkedTraveller(id: 't-bina', name: 'Bina');
const other = LinkedTraveller(id: 't-other', name: 'Other Person');

final now = DateTime.now();

JourneySnapshot journeyFixture({Duration age = const Duration(minutes: 2)}) =>
    JourneySnapshot(
      id: 'j1',
      fromName: 'Home',
      toName: 'Centre',
      steps: const [
        'Walk to the bus stop',
        'Ride the blue bus',
        'Get off at the last stop',
        'Walk to the Centre',
      ],
      currentStep: 1,
      updatedAt: now.subtract(age),
    );

JourneySnapshot simulationJourneyFixture({int currentStep = 0}) =>
    JourneySnapshot(
      id: 'sim-1',
      fromName: 'Demo Home',
      toName: 'Demo Work',
      steps: const ['Walk straight', 'You have arrived'],
      currentStep: currentStep,
      updatedAt: now,
      navigationMode: JourneyNavigationMode.simulation,
      geometry: const [
        GeoPoint(27.717245, 85.323960),
        GeoPoint(27.718000, 85.325000),
        GeoPoint(27.719000, 85.326000),
      ],
      stepPositions: const [
        GeoPoint(27.717245, 85.323960),
        GeoPoint(27.719000, 85.326000),
      ],
    );

List<CaretakerAlert> alertFixtures(String travellerId) => [
  CaretakerAlert(
    id: '$travellerId-help',
    travellerId: travellerId,
    kind: AlertKind.helpRequested,
    raisedAt: now.subtract(const Duration(minutes: 5)),
    note: 'I missed my stop.',
    lastStep: 'Get off at the last stop',
  ),
  CaretakerAlert(
    id: '$travellerId-late',
    travellerId: travellerId,
    kind: AlertKind.runningLate,
    raisedAt: now.subtract(const Duration(hours: 2)),
    acknowledgedAt: now.subtract(const Duration(hours: 1)),
  ),
];

List<TripRecord> tripFixtures(String travellerId) => [
  TripRecord(
    id: '$travellerId-old',
    fromName: 'Centre',
    toName: 'Home',
    startedAt: DateTime(now.year, now.month, now.day - 1, 16),
    endedAt: DateTime(now.year, now.month, now.day - 1, 16, 30),
    outcome: TripOutcome.arrived,
  ),
  TripRecord(
    id: '$travellerId-new',
    fromName: 'Home',
    toName: 'Centre',
    startedAt: DateTime(now.year, now.month, now.day, 8, 5),
    endedAt: DateTime(now.year, now.month, now.day, 8, 40),
    outcome: TripOutcome.arrived,
  ),
];

class World {
  World({
    bool journey = false,
    bool alerts = false,
    bool trips = false,
    Duration journeyAge = const Duration(minutes: 2),
  }) : links = MockAccountLinkService.byCaretaker(const {
         'c1': [asha],
         'c2': [asha, bina],
         'c3': [other],
       }) {
    journeys = MockJourneyMonitorService(
      journeys: {
        if (journey) 't-asha': journeyFixture(age: journeyAge),
        't-other': journeyFixture(),
      },
      links: links,
    );
    this.alerts = MockAlertService(
      alerts: {
        if (alerts) 't-asha': alertFixtures('t-asha'),
        't-other': alertFixtures('t-other'),
      },
      links: links,
    );
    this.trips = MockTripHistoryService(
      trips: {
        if (trips) 't-asha': tripFixtures('t-asha'),
        't-other': tripFixtures('t-other'),
      },
      links: links,
    );
  }

  final MockAccountLinkService links;
  late final MockJourneyMonitorService journeys;
  late final MockAlertService alerts;
  late final MockTripHistoryService trips;
  final auth = FakeAuthService();
}

Finder field(String key) =>
    find.descendant(of: find.byKey(Key(key)), matching: find.byType(TextField));

String path(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(Scaffold).last))
        .routerDelegate
        .currentConfiguration
        .uri
        .path;

void go(WidgetTester tester, String location) =>
    GoRouter.of(tester.element(find.byType(Scaffold).last)).go(location);

Future<void> systemBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

Future<void> signIn(WidgetTester tester) async {
  await tester.enterText(field('sign-in-identifier'), 'care@example.com');
  await tester.enterText(field('sign-in-password'), 'secret pass 123');
  await tapVisible(tester, find.byKey(const Key('sign-in-submit')));
}

SignInSuccess account(String id, UserRole role) =>
    SignInSuccess(SignedInAccount(id: id, role: role, name: 'Care Person'));

Future<World> start(
  WidgetTester tester, {
  World? world,
  String id = 'c1',
  JourneyMonitorService? journeys,
  AlertService? alerts,
  TripHistoryService? trips,
  String language = 'en',
  Size size = figmaPhone,
  double textScale = 1,
  RealtimeSyncService? realtime,
  LiveLocationService? liveLocations,
}) async {
  final w = world ?? World();
  w.auth.signInResult = account(id, UserRole.caretaker);
  await pumpApp(
    tester,
    AppRoutePaths.caretakerSignIn,
    language: language,
    size: size,
    textScale: textScale,
    authService: w.auth,
    accountLinkService: w.links,
    journeyMonitorService: journeys ?? w.journeys,
    alertService: alerts ?? w.alerts,
    tripHistoryService: trips ?? w.trips,
    realtimeSyncService: realtime,
    liveLocationService: liveLocations,
  );
  await signIn(tester);
  return w;
}

/// Journey service whose answer the test can change between reads.
class _ScriptedJourneys extends Fake implements JourneyMonitorService {
  _ScriptedJourneys(this.next);

  FutureOr<JourneySnapshot?> Function() next;
  int reads = 0;
  final requestedJourneyIds = <String?>[];

  @override
  Future<JourneySnapshot?> currentJourney({
    required String caretakerId,
    required String travellerId,
    String? journeyId,
  }) async {
    reads++;
    requestedJourneyIds.add(journeyId);
    return next();
  }
}

class _FakeLiveLocations extends LiveLocationService {
  final _locations = StreamController<LiveLocation?>.broadcast();

  @override
  TrackingStatus get status => TrackingStatus.active;
  @override
  Stream<LiveLocation?> get locations => _locations.stream;

  void emit(LiveLocation location) => _locations.add(location);

  @override
  Future<void> watchTraveller(String travellerId) async {}
  @override
  Future<void> stopWatching() async {}
  @override
  Future<void> startTracking(String journeyId) async {}
  @override
  Future<void> stopTracking() async {}
  @override
  Future<void> updateSimulation(String journeyId, int stepIndex) async {}
  @override
  Future<GeoPoint?> currentPosition() async => null;

  @override
  void dispose() {
    _locations.close();
    super.dispose();
  }
}

/// Alert service whose answer the test can change between independent reads.
class _ScriptedAlerts extends Fake implements AlertService {
  _ScriptedAlerts(this.next);

  FutureOr<List<CaretakerAlert>> Function() next;
  int reads = 0;

  @override
  Future<List<CaretakerAlert>> alerts({
    required String caretakerId,
    required String travellerId,
  }) async {
    reads++;
    return next();
  }
}

class _AlertsThatFail extends MockAlertService {
  _AlertsThatFail(World w)
    : super(alerts: {'t-asha': alertFixtures('t-asha')}, links: w.links);

  @override
  Future<AlertAckResult> acknowledge({
    required String caretakerId,
    required String alertId,
  }) async => const AlertAckUnavailable();
}

class _FlakyTrips extends MockTripHistoryService {
  _FlakyTrips(World w)
    : super(trips: {'t-asha': tripFixtures('t-asha')}, links: w.links);

  int reads = 0;

  @override
  Future<List<TripRecord>> tripsForCaretaker({
    required String caretakerId,
    required String travellerId,
  }) async {
    reads++;
    if (reads == 1) throw const TripsUnavailableException();
    return super.tripsForCaretaker(
      caretakerId: caretakerId,
      travellerId: travellerId,
    );
  }
}

void main() {
  group('C06 status', () {
    testWidgets('a recent journey and a new alert are shown in words', (
      tester,
    ) async {
      await start(tester, world: World(journey: true, alerts: true));
      expect(find.text('On the way to Centre'), findsOneWidget);
      expect(find.text('Now: Ride the blue bus'), findsOneWidget);
      expect(find.byKey(const Key('journey-updated')), findsOneWidget);
      expect(find.textContaining('Last update:'), findsOneWidget);
      expect(find.byKey(const Key('journey-stale')), findsNothing);
      expect(find.text('There is a new alert.'), findsOneWidget);
      await expectAccessibleGuidelines(tester);
    });

    testWidgets('an old journey is marked as possibly out of date', (
      tester,
    ) async {
      await start(
        tester,
        world: World(journey: true, journeyAge: const Duration(minutes: 30)),
      );
      expect(find.byKey(const Key('journey-stale')), findsOneWidget);
      expect(find.textContaining('This may be out of date.'), findsOneWidget);
      expect(find.byKey(const Key('journey-updated')), findsNothing);
    });

    testWidgets('UTC journey timestamps are displayed in device local time', (
      tester,
    ) async {
      final updatedAt = DateTime.now().toUtc().subtract(
        const Duration(minutes: 2),
      );
      final journey = JourneySnapshot(
        id: 'utc-journey',
        fromName: 'Home',
        toName: 'Centre',
        steps: const ['Walk to the Centre'],
        currentStep: 0,
        updatedAt: updatedAt,
      );
      await start(tester, journeys: _ScriptedJourneys(() => journey));

      final expected = DateFormat.Hm('en').format(updatedAt.toLocal());
      expect(find.textContaining(expected), findsOneWidget);
    });

    testWidgets('no journey and only seen alerts show nothing invented', (
      tester,
    ) async {
      final w = World();
      await start(
        tester,
        world: w,
        alerts: MockAlertService(
          alerts: {
            't-asha': [alertFixtures('t-asha').last],
          },
          links: w.links,
        ),
      );
      expect(
        find.text('Asha is not sharing a journey right now.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('new-alert')), findsNothing);
    });

    testWidgets(
      'a valid no-journey response remains visible when alerts are unavailable',
      (tester) async {
        final alerts = _ScriptedAlerts(
          () => throw const AlertsUnavailableException(),
        );
        await start(tester, alerts: alerts);

        expect(find.byKey(const Key('not-on-journey')), findsOneWidget);
        expect(find.byKey(const Key('journey-status-failed')), findsNothing);
        expect(find.byKey(const Key('alerts-status-failed')), findsOneWidget);
        expect(
          find.text(
            'Alerts are not available right now. Journey information is still shown.',
          ),
          findsOneWidget,
        );
        expect(find.byKey(const Key('new-alert')), findsNothing);
        await expectAccessibleGuidelines(tester);
      },
    );

    testWidgets('journey and alert loading complete independently', (
      tester,
    ) async {
      final pendingAlerts = Completer<List<CaretakerAlert>>();
      final alerts = _ScriptedAlerts(() => pendingAlerts.future);
      await start(tester, alerts: alerts);

      expect(find.byKey(const Key('not-on-journey')), findsOneWidget);
      expect(find.byKey(const Key('alerts-status-loading')), findsOneWidget);
      pendingAlerts.complete(const []);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('not-on-journey')), findsOneWidget);
      expect(find.byKey(const Key('alerts-status-loading')), findsNothing);
      expect(find.byKey(const Key('new-alert')), findsNothing);
    });

    testWidgets('alert retry does not reload or hide the journey', (
      tester,
    ) async {
      final journeys = _ScriptedJourneys(journeyFixture);
      var failAlerts = true;
      final alerts = _ScriptedAlerts(() {
        if (failAlerts) throw const AlertsUnavailableException();
        return const [];
      });
      await start(tester, journeys: journeys, alerts: alerts);

      expect(find.text('On the way to Centre'), findsOneWidget);
      expect(find.byKey(const Key('alerts-status-failed')), findsOneWidget);
      expect(journeys.reads, 1);
      expect(alerts.reads, 1);

      failAlerts = false;
      await tapVisible(tester, find.byKey(const Key('alerts-status-retry')));
      expect(find.text('On the way to Centre'), findsOneWidget);
      expect(find.byKey(const Key('alerts-status-failed')), findsNothing);
      expect(journeys.reads, 1);
      expect(alerts.reads, 2);
    });

    testWidgets('a failed journey can be retried without reloading alerts', (
      tester,
    ) async {
      var fail = true;
      final journeys = _ScriptedJourneys(() {
        if (fail) throw const JourneyUnavailableException();
        return null;
      });
      final alerts = _ScriptedAlerts(() => const []);
      await start(tester, journeys: journeys, alerts: alerts);
      expect(find.byKey(const Key('journey-status-failed')), findsOneWidget);
      expect(alerts.reads, 1);
      fail = false;
      await tapVisible(tester, find.byKey(const Key('journey-status-retry')));
      expect(find.byKey(const Key('not-on-journey')), findsOneWidget);
      expect(alerts.reads, 1);
    });

    testWidgets('alert-unavailable state is localized in Nepali', (
      tester,
    ) async {
      final alerts = _ScriptedAlerts(
        () => throw const AlertsUnavailableException(),
      );
      await start(
        tester,
        alerts: alerts,
        language: 'ne',
        size: const Size(320, 640),
        textScale: 2,
      );
      expect(
        find.text(
          'सूचनाहरू अहिले उपलब्ध छैनन्। यात्राको जानकारी अझै देखाइएको छ।',
        ),
        findsOneWidget,
      );
      await expectAccessibleGuidelines(tester);
    });
  });

  group('C08 journey progress', () {
    testWidgets(
      'shows a configured simulation route before a position arrives',
      (tester) async {
        await start(
          tester,
          journeys: _ScriptedJourneys(simulationJourneyFixture),
        );
        await tapVisible(tester, find.byKey(const Key('view-progress')));
        expect(find.byType(FlutterMap), findsOneWidget);
        expect(find.byKey(const Key('journey-location-mode')), findsOneWidget);
        expect(find.text('Simulation'), findsOneWidget);
        expect(
          find.textContaining("not the Traveller's actual location"),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'realtime progress updates route shading and simulation marker',
      (tester) async {
        var latest = simulationJourneyFixture();
        final journeys = _ScriptedJourneys(() => latest);
        final realtime = FakeRealtimeSyncService();
        addTearDown(realtime.close);
        await start(tester, journeys: journeys, realtime: realtime);
        await tapVisible(tester, find.byKey(const Key('view-progress')));

        expect(find.byKey(const Key('remaining-route-layer')), findsOneWidget);
        expect(find.byKey(const Key('completed-route-layer')), findsNothing);
        expect(
          find.byKey(const Key('confirmed-progress-marker')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('simulation-marker')), findsOneWidget);
        expect(realtime.watchedJourneys, contains('t-asha'));

        latest = simulationJourneyFixture(currentStep: 1);
        realtime.journeyChanged('t-asha');
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('completed-route-layer')), findsOneWidget);
        expect(find.byKey(const Key('remaining-route-layer')), findsNothing);
        expect(find.text('Completed · Walk straight'), findsOneWidget);
        expect(find.text('Now · You have arrived'), findsOneWidget);
        expect(find.byKey(const Key('simulation-marker')), findsOneWidget);
      },
    );

    testWidgets('every accepted card advances monotonically along the route', (
      tester,
    ) async {
      const geometry = [
        GeoPoint(27.7000, 85.3000),
        GeoPoint(27.7010, 85.3010),
        GeoPoint(27.7020, 85.3020),
        // Deliberately returns close to the first segment. Global nearest-
        // point matching used to jump backwards here.
        GeoPoint(27.7001, 85.3001),
        GeoPoint(27.7030, 85.3030),
      ];
      JourneySnapshot snapshot(int currentStep) => JourneySnapshot(
        id: 'looping-route',
        fromName: 'Home',
        toName: 'Market',
        steps: const ['One', 'Two', 'Three', 'Four', 'Arrive'],
        currentStep: currentStep,
        updatedAt: now,
        navigationMode: JourneyNavigationMode.simulation,
        geometry: geometry,
        stepPositions: geometry,
      );

      var latest = snapshot(0);
      final journeys = _ScriptedJourneys(() => latest);
      final realtime = FakeRealtimeSyncService();
      addTearDown(realtime.close);
      await start(tester, journeys: journeys, realtime: realtime);
      await tapVisible(tester, find.byKey(const Key('view-progress')));

      for (var step = 1; step < geometry.length; step++) {
        latest = snapshot(step);
        realtime.journeyChanged('t-asha', journeyId: 'looping-route');
        await tester.pumpAndSettle();

        final markerLayer = tester.widget<MarkerLayer>(
          find.byType(MarkerLayer),
        );
        final marker = markerLayer.markers[2];
        expect(marker.point.latitude, geometry[step].latitude);
        expect(marker.point.longitude, geometry[step].longitude);
        final completed = tester.widget<PolylineLayer>(
          find.byKey(const Key('completed-route-layer')),
        );
        expect(
          completed.polylines.single.points.last.latitude,
          geometry[step].latitude,
        );
        expect(
          completed.polylines.single.points.last.longitude,
          geometry[step].longitude,
        );
      }
    });

    testWidgets(
      'confirmed arrival is shown briefly then stops pinning the old journey',
      (tester) async {
        JourneySnapshot? latest = simulationJourneyFixture(currentStep: 1);
        final journeys = _ScriptedJourneys(() => latest);
        final realtime = FakeRealtimeSyncService();
        addTearDown(realtime.close);
        await start(tester, journeys: journeys, realtime: realtime);
        await tapVisible(tester, find.byKey(const Key('view-progress')));

        latest = JourneySnapshot(
          id: 'sim-1',
          fromName: 'Demo Home',
          toName: 'Demo Work',
          steps: const ['Walk straight', 'You have arrived'],
          currentStep: 1,
          updatedAt: now,
          status: JourneyStatus.arrived,
          navigationMode: JourneyNavigationMode.simulation,
        );
        realtime.journeyChanged('t-asha', journeyId: 'sim-1');
        await tester.pumpAndSettle();

        expect(
          find.text('Asha said they arrived at Demo Work'),
          findsOneWidget,
        );
        expect(journeys.requestedJourneyIds, contains('sim-1'));

        latest = null;
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('journey-none')), findsOneWidget);
        expect(journeys.requestedJourneyIds.last, isNull);
      },
    );

    testWidgets('disconnected realtime uses periodic REST refresh fallback', (
      tester,
    ) async {
      var latest = simulationJourneyFixture();
      final journeys = _ScriptedJourneys(() => latest);
      final realtime = FakeRealtimeSyncService()..setConnected(false);
      addTearDown(realtime.close);
      await start(tester, journeys: journeys, realtime: realtime);
      await tapVisible(tester, find.byKey(const Key('view-progress')));
      final initialReads = journeys.reads;

      latest = simulationJourneyFixture(currentStep: 1);
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();

      expect(journeys.reads, greaterThan(initialReads));
      expect(find.text('Completed · Walk straight'), findsOneWidget);
      expect(find.byKey(const Key('completed-route-layer')), findsOneWidget);
    });

    testWidgets('real GPS remains distinct from confirmed route progress', (
      tester,
    ) async {
      final journey = JourneySnapshot(
        id: 'gps-1',
        fromName: 'Home',
        toName: 'Work',
        steps: const ['Walk straight', 'Arrive'],
        currentStep: 1,
        updatedAt: now,
        geometry: const [
          GeoPoint(27.717245, 85.323960),
          GeoPoint(27.718000, 85.325000),
          GeoPoint(27.719000, 85.326000),
        ],
        stepPositions: const [
          GeoPoint(27.718000, 85.325000),
          GeoPoint(27.719000, 85.326000),
        ],
      );
      final live = _FakeLiveLocations();
      await start(
        tester,
        journeys: _ScriptedJourneys(() => journey),
        liveLocations: live,
      );
      await tapVisible(tester, find.byKey(const Key('view-progress')));
      live.emit(
        LiveLocation(
          journeyId: 'gps-1',
          latitude: 27.718400,
          longitude: 85.325400,
          accuracyMetres: 5,
          observedAt: now,
          receivedAt: now,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('confirmed-progress-marker')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('live-gps-marker')), findsOneWidget);
      expect(find.byKey(const Key('simulation-marker')), findsNothing);
      expect(find.byType(FlutterMap), findsOneWidget);
    });

    testWidgets('steps are labelled in words with icons', (tester) async {
      await start(tester, world: World(journey: true));
      await tapVisible(tester, find.byKey(const Key('view-progress')));
      expect(find.text('Journey progress'), findsOneWidget);
      expect(find.text('Home → Centre'), findsOneWidget);
      for (final line in [
        'Completed · Walk to the bus stop',
        'Now · Ride the blue bus',
        'Next · Get off at the last stop',
        'Then · Walk to the Centre',
      ]) {
        expect(find.text(line), findsOneWidget, reason: line);
      }
      expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
      expect(find.byIcon(Icons.arrow_circle_right), findsOneWidget);
      // No Figma sample journey.
      expect(find.textContaining('Ratnapark'), findsNothing);
      await expectAccessibleGuidelines(tester);

      // Call opens the call screen; these fixtures have no phone number.
      await tapVisible(tester, find.byKey(const Key('journey-call')));
      expect(
        find.text(
          'Asha has no phone number in Sarthi, so they cannot be called from '
          'here.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('loading, then none, then Check again finds a journey', (
      tester,
    ) async {
      final first = Completer<JourneySnapshot?>();
      JourneySnapshot? latest;
      var initial = true;
      final journeys = _ScriptedJourneys(() {
        if (initial) return null;
        return first.future;
      });
      await start(tester, journeys: journeys);
      initial = false;
      await tapVisible(tester, find.byKey(const Key('view-progress')));
      expect(find.text('Loading…'), findsOneWidget);
      first.complete(null);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('journey-none')), findsOneWidget);
      expect(find.byKey(const Key('journey-call')), findsNothing);

      latest = journeyFixture();
      journeys.next = () => latest;
      await tapVisible(tester, find.byKey(const Key('journey-check-again')));
      expect(find.text('Now · Ride the blue bus'), findsOneWidget);
    });

    testWidgets('an old journey is never shown as current', (tester) async {
      await start(
        tester,
        world: World(journey: true, journeyAge: const Duration(hours: 1)),
      );
      await tapVisible(tester, find.byKey(const Key('view-progress')));
      expect(find.byKey(const Key('journey-stale')), findsOneWidget);
      expect(find.byKey(const Key('journey-updated')), findsNothing);
    });

    testWidgets('failure can be retried', (tester) async {
      var fail = false;
      final journeys = _ScriptedJourneys(() {
        if (fail) throw const JourneyUnavailableException();
        return journeyFixture();
      });
      await start(tester, journeys: journeys);
      fail = true;
      await tapVisible(tester, find.byKey(const Key('view-progress')));
      expect(find.byKey(const Key('journey-load-failed')), findsOneWidget);
      fail = false;
      await tapVisible(tester, find.byKey(const Key('journey-retry')));
      expect(find.text('Home → Centre'), findsOneWidget);
    });

    testWidgets('an unlinked traveller cannot be monitored', (tester) async {
      final w = await start(tester, world: World(journey: true));
      w.links.removeLink('c1', 't-asha');
      await tapVisible(tester, find.byKey(const Key('view-progress')));
      expect(find.byKey(const Key('journey-denied')), findsOneWidget);
      expect(find.textContaining('Ride the blue bus'), findsNothing);
      await tapVisible(tester, find.byKey(const Key('journey-dashboard')));
      expect(find.byType(CaretakerDashboardScreen), findsOneWidget);
      expect(find.byKey(const Key('no-linked-travellers')), findsOneWidget);
    });
  });

  group('alerts', () {
    testWidgets('empty list invents nothing', (tester) async {
      await start(tester);
      await tapVisible(tester, find.byKey(const Key('alerts')));
      expect(find.byType(AlertsScreen), findsOneWidget);
      expect(find.text('There are no alerts for Asha.'), findsOneWidget);
    });

    testWidgets('list, details, Mark as seen and C10', (tester) async {
      final w = await start(tester, world: World(alerts: true));
      await tapVisible(tester, find.byKey(const Key('alerts')));
      final help = find.byKey(const ValueKey('alert-t-asha-help'));
      final late = find.byKey(const ValueKey('alert-t-asha-late'));
      expect(tester.getRect(help).top, lessThan(tester.getRect(late).top));
      expect(find.text('Asha needs help'), findsOneWidget);
      expect(find.textContaining('· New'), findsOneWidget);
      expect(find.textContaining('· Seen'), findsOneWidget);
      // Alerts about other travellers are not listed.
      expect(find.textContaining('Other Person'), findsNothing);
      await expectAccessibleGuidelines(tester);

      await tapVisible(tester, help);
      expect(find.text('“I missed my stop.”'), findsOneWidget);
      expect(find.text('Last step: Get off at the last stop'), findsOneWidget);
      expect(find.byKey(const Key('alert-status')), findsOneWidget);
      expect(find.text('New'), findsOneWidget);
      await tapVisible(tester, find.byKey(const Key('alert-mark-seen')));

      expect(find.text('Alert marked as seen'), findsOneWidget);
      expect(
        find.text('Contact Asha to help. Asha is not told automatically yet.'),
        findsOneWidget,
      );
      // Figma's claim that the traveller knows is not made.
      expect(find.textContaining('knows you saw it'), findsNothing);
      final list = await w.alerts.alerts(
        caretakerId: 'c1',
        travellerId: 't-asha',
      );
      expect(list.every((a) => !a.isOpen), isTrue);

      await systemBack(tester);
      expect(find.byType(AlertsScreen), findsOneWidget);
      expect(find.textContaining('· New'), findsNothing);
    });

    testWidgets('a seen alert has no Mark as seen', (tester) async {
      await start(tester, world: World(alerts: true));
      await tapVisible(tester, find.byKey(const Key('alerts')));
      await tapVisible(tester, find.byKey(const ValueKey('alert-t-asha-late')));
      expect(find.text('Seen'), findsOneWidget);
      expect(find.byKey(const Key('alert-mark-seen')), findsNothing);
    });

    testWidgets('a failed Mark as seen is not reported as done', (
      tester,
    ) async {
      final w = World();
      await start(tester, world: w, alerts: _AlertsThatFail(w));
      await tapVisible(tester, find.byKey(const Key('alerts')));
      await tapVisible(tester, find.byKey(const ValueKey('alert-t-asha-help')));
      await tapVisible(tester, find.byKey(const Key('alert-mark-seen')));
      expect(
        find.text('This could not be done. Please try again.'),
        findsOneWidget,
      );
      expect(find.text('Alert marked as seen'), findsNothing);
      expect(find.text('New'), findsOneWidget);
    });

    testWidgets('seen elsewhere meanwhile is reported, not repeated', (
      tester,
    ) async {
      final w = await start(tester, world: World(alerts: true));
      await tapVisible(tester, find.byKey(const Key('alerts')));
      await tapVisible(tester, find.byKey(const ValueKey('alert-t-asha-help')));
      await w.alerts.acknowledge(caretakerId: 'c1', alertId: 't-asha-help');
      await tapVisible(tester, find.byKey(const Key('alert-mark-seen')));
      expect(
        find.text('This alert was already marked as seen.'),
        findsOneWidget,
      );
      expect(find.text('Seen'), findsOneWidget);
      expect(find.text('Alert marked as seen'), findsNothing);
    });

    testWidgets('unlinking stops reading and acknowledging', (tester) async {
      final w = await start(tester, world: World(alerts: true));
      await tapVisible(tester, find.byKey(const Key('alerts')));
      await tapVisible(tester, find.byKey(const ValueKey('alert-t-asha-help')));
      w.links.removeLink('c1', 't-asha');
      await tapVisible(tester, find.byKey(const Key('alert-mark-seen')));
      expect(
        find.text('You are no longer linked to Asha. Nothing was changed.'),
        findsOneWidget,
      );
      expect(find.text('Alert marked as seen'), findsNothing);
      await systemBack(tester);
      expect(find.byKey(const Key('alerts-denied')), findsOneWidget);
    });

    testWidgets('another traveller\'s alert cannot be opened', (tester) async {
      await start(tester);
      go(tester, AppRoutePaths.caretakerAlert('t-other-help'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('alert-missing')), findsOneWidget);
      expect(find.text('“I missed my stop.”'), findsNothing);
    });
  });

  group('C17/C18 journey history', () {
    Future<void> openHistory(WidgetTester tester) async {
      await tapVisible(tester, find.byKey(const Key('more')));
      await tapVisible(tester, find.byKey(const Key('tool-history')));
    }

    testWidgets('empty history invents nothing', (tester) async {
      await start(tester);
      await openHistory(tester);
      expect(find.byType(JourneyHistoryScreen), findsOneWidget);
      expect(find.text('Asha has no finished trips yet.'), findsOneWidget);
      expect(find.byKey(const Key('history-view-last')), findsNothing);
    });

    testWidgets('newest first; rows and View last trip open C18', (
      tester,
    ) async {
      await start(tester, world: World(trips: true));
      await openHistory(tester);
      final newest = find.byKey(const ValueKey('history-t-asha-new'));
      final older = find.byKey(const ValueKey('history-t-asha-old'));
      expect(tester.getRect(newest).top, lessThan(tester.getRect(older).top));
      expect(find.text('Today · Arrived'), findsOneWidget);
      expect(find.text('Yesterday · Arrived'), findsOneWidget);
      expect(find.textContaining('Kalanki'), findsNothing);
      await expectAccessibleGuidelines(tester);

      await tapVisible(tester, find.byKey(const Key('history-view-last')));
      expect(find.text('Trip completed'), findsOneWidget);
      expect(find.textContaining('Home → Centre'), findsOneWidget);
      await systemBack(tester);
      await tapVisible(tester, older);
      expect(find.textContaining('Centre → Home'), findsOneWidget);
    });

    testWidgets('failure can be retried', (tester) async {
      final w = World();
      final trips = _FlakyTrips(w);
      await start(tester, world: w, trips: trips);
      await openHistory(tester);
      expect(find.byKey(const Key('history-load-failed')), findsOneWidget);
      await tapVisible(tester, find.byKey(const Key('history-retry')));
      expect(find.byKey(const ValueKey('history-t-asha-new')), findsOneWidget);
    });

    testWidgets('another traveller\'s trip and unlinked reads are refused', (
      tester,
    ) async {
      final w = await start(tester, world: World(trips: true));
      go(tester, AppRoutePaths.caretakerTrip('t-other-new'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('journey-trip-missing')), findsOneWidget);

      w.links.removeLink('c1', 't-asha');
      go(tester, AppRoutePaths.caretakerTrip('t-asha-new'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('journey-trip-denied')), findsOneWidget);
      go(tester, AppRoutePaths.caretakerHistory);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('history-denied')), findsOneWidget);
      expect(find.textContaining('Home → Centre'), findsNothing);
    });

    testWidgets('caretaker and traveller see the same trip records', (
      tester,
    ) async {
      final w = await start(tester, world: World(trips: true));
      await openHistory(tester);
      expect(find.byKey(const ValueKey('history-t-asha-new')), findsOneWidget);
      go(tester, AppRoutePaths.caretakerProfile);
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byKey(const Key('sign-out')));
      await tapVisible(tester, find.byKey(const Key('confirm-sign-out')));
      w.auth.signInResult = account('t-asha', UserRole.traveller);
      go(tester, AppRoutePaths.travellerSignIn);
      await tester.pumpAndSettle();
      await signIn(tester);
      await tapVisible(tester, find.byKey(const Key('recent-trips')));
      expect(find.byKey(const ValueKey('trip-t-asha-new')), findsOneWidget);
    });
  });

  group('navigation and access', () {
    testWidgets('monitoring screens need a chosen traveller', (tester) async {
      await start(tester, id: 'c2');
      for (final location in [
        AppRoutePaths.caretakerJourney,
        AppRoutePaths.caretakerAlerts,
        AppRoutePaths.caretakerAlert('t-asha-help'),
        AppRoutePaths.caretakerHistory,
        AppRoutePaths.caretakerTrip('t-asha-new'),
      ]) {
        go(tester, location);
        await tester.pumpAndSettle();
        expect(
          path(tester),
          AppRoutePaths.home(UserRole.caretaker),
          reason: location,
        );
      }
      go(tester, AppRoutePaths.caretakerAlertSeen);
      await tester.pumpAndSettle();
      expect(path(tester), AppRoutePaths.home(UserRole.caretaker));
    });

    testWidgets('C10 needs the service confirmation', (tester) async {
      await start(tester);
      go(tester, AppRoutePaths.caretakerAlertSeen);
      await tester.pumpAndSettle();
      expect(path(tester), AppRoutePaths.caretakerAlerts);
    });

    testWidgets('switching traveller shows that traveller\'s data', (
      tester,
    ) async {
      await start(tester, id: 'c2', world: World(journey: true, alerts: true));
      await tapVisible(tester, find.byKey(const ValueKey('traveller-t-bina')));
      expect(
        find.text('Bina is not sharing a journey right now.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('new-alert')), findsNothing);
      await tapVisible(tester, find.byKey(const Key('change-traveller')));
      await tapVisible(tester, find.byKey(const ValueKey('traveller-t-asha')));
      expect(find.text('On the way to Centre'), findsOneWidget);
      expect(find.byKey(const Key('new-alert')), findsOneWidget);
    });
  });

  group('responsive and Nepali', () {
    for (final language in ['en', 'ne']) {
      testWidgets('$language monitoring screens fit at 320 dp and 2x', (
        tester,
      ) async {
        await start(
          tester,
          world: World(journey: true, alerts: true, trips: true),
          language: language,
          size: narrowPhone,
          textScale: 2,
        );
        expect(tester.takeException(), isNull);
        for (final location in [
          AppRoutePaths.caretakerJourney,
          AppRoutePaths.caretakerAlerts,
          AppRoutePaths.caretakerAlert('t-asha-help'),
          AppRoutePaths.caretakerHistory,
          AppRoutePaths.caretakerTrip('t-asha-new'),
        ]) {
          go(tester, location);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: location);
        }
        go(tester, AppRoutePaths.caretakerAlert('t-asha-help'));
        await tester.pumpAndSettle();
        await tapVisible(tester, find.byKey(const Key('alert-mark-seen')));
        expect(tester.takeException(), isNull);
        final last = find.byKey(const Key('back-to-alerts'));
        await tester.scrollUntilVisible(
          last,
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(last);
        await tester.pumpAndSettle();
        expect(last.hitTestable(), findsOneWidget);
      });
    }

    testWidgets('Nepali text comes from the Nepali strings', (tester) async {
      await start(
        tester,
        world: World(journey: true, alerts: true),
        language: 'ne',
      );
      expect(find.text('Centre तर्फ जाँदै'), findsOneWidget);
      expect(find.text('नयाँ सूचना छ।'), findsOneWidget);
      await tapVisible(tester, find.byKey(const Key('view-progress')));
      expect(find.text('यात्राको प्रगति'), findsOneWidget);
      expect(find.text('अहिले · Ride the blue bus'), findsOneWidget);
    });
  });
}
