import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sarthi/mock/mock_account_link_service.dart';
import 'package:sarthi/mock/mock_alert_service.dart';
import 'package:sarthi/mock/mock_journey_monitor_service.dart';
import 'package:sarthi/mock/mock_route_service.dart';
import 'package:sarthi/mock/mock_trip_history_service.dart';
import 'package:sarthi/models/journey_snapshot.dart';
import 'package:sarthi/models/linked_caretaker.dart';
import 'package:sarthi/models/signed_in_account.dart';
import 'package:sarthi/models/user_role.dart';
import 'package:sarthi/routes/app_route_names.dart';
import 'package:sarthi/screens/traveller/home/traveller_home_screen.dart';
import 'package:sarthi/screens/traveller/route_choice/route_choice_screen.dart';
import 'package:sarthi/services/auth_service.dart';

import '../fixtures/route_fixtures.dart';
import '../helpers/fake_auth_service.dart';
import '../helpers/pump_app.dart';
import '../helpers/pump_sarthi.dart';

const traveller = SignedInAccount(
  id: 't1',
  role: UserRole.traveller,
  name: 'Asha',
);
const carer = SignedInAccount(id: 'c1', role: UserRole.caretaker, name: 'C');

/// A journey service that refuses every update.
class _RefusingJourneys extends MockJourneyMonitorService {
  _RefusingJourneys(MockAccountLinkService links) : super(links: links);

  @override
  Future<void> publish(String travellerId, JourneySnapshot snapshot) =>
      Future.error(Exception('offline'));
}

/// One running app with the app's shared mocks and test-fixture data.
class World {
  World({bool linked = true, bool refuseUpdates = false})
    : links = linked
          ? MockAccountLinkService.byTraveller(
              const {
                't1': [LinkedCaretaker(id: 'c1', name: 'Carer')],
              },
              travellerNames: const {'t1': 'Asha'},
            )
          : MockAccountLinkService() {
    journeys = refuseUpdates
        ? _RefusingJourneys(links)
        : MockJourneyMonitorService(links: links);
    alerts = MockAlertService(links: links);
    trips = MockTripHistoryService(links: links);
  }

  final MockAccountLinkService links;
  late final MockJourneyMonitorService journeys;
  late final MockAlertService alerts;
  late final MockTripHistoryService trips;
  final auth = FakeAuthService();
  final routes = MockRouteService(
    routes: {
      't1': {
        't1-centre': [easiest('t1-centre'), withChange('t1-centre')],
      },
    },
  );

  Future<JourneySnapshot?> seen() =>
      journeys.currentJourney(caretakerId: 'c1', travellerId: 't1');
}

Finder field(String key) =>
    find.descendant(of: find.byKey(Key(key)), matching: find.byType(TextField));

void go(WidgetTester tester, String location) =>
    GoRouter.of(tester.element(find.byType(Scaffold).last)).go(location);

Future<void> systemBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

Future<void> tap(WidgetTester tester, String key) =>
    tapVisible(tester, find.byKey(Key(key)));

Future<void> open(
  WidgetTester tester,
  World w, {
  String language = 'en',
  Size size = figmaPhone,
  double textScale = 1,
}) => pumpApp(
  tester,
  AppRoutePaths.welcome,
  language: language,
  size: size,
  textScale: textScale,
  authService: w.auth,
  accountLinkService: w.links,
  journeyMonitorService: w.journeys,
  alertService: w.alerts,
  tripHistoryService: w.trips,
  routeService: w.routes,
);

Future<void> signIn(
  WidgetTester tester,
  World w,
  SignedInAccount account,
) async {
  w.auth.signInResult = SignInSuccess(account);
  go(tester, AppRoutePaths.auth(account.role, AuthStep.signIn));
  await tester.pumpAndSettle();
  await tester.enterText(field('sign-in-identifier'), 'someone@example.com');
  await tester.enterText(field('sign-in-password'), 'secret pass 123');
  await tap(tester, 'sign-in-submit');
}

Future<void> startRoute(WidgetTester tester, String routeId) async {
  go(tester, AppRoutePaths.travellerRoute('t1-centre', routeId));
  await tester.pumpAndSettle();
  await tap(tester, 'start-trip');
}

void main() {
  testWidgets('pause keeps the step; Continue trip resumes there', (
    tester,
  ) async {
    final w = World();
    await open(tester, w);
    await signIn(tester, w, traveller);
    await startRoute(tester, 'easy');
    await tap(tester, 'step-done');
    await tap(tester, 'pause-trip');
    expect(find.text('Take a break'), findsOneWidget);
    expect(
      find.text('Continue when you are ready. You will start again at step 2.'),
      findsOneWidget,
    );
    expect((await w.seen())!.status, JourneyStatus.paused);
    await tester.pump(const Duration(minutes: 30));
    await tester.pumpAndSettle();
    expect(find.text('Take a break'), findsOneWidget);
    await expectAccessibleGuidelines(tester);
    await tap(tester, 'continue-trip');
    expect(find.text('STEP 2 OF 4'), findsOneWidget);
  });

  testWidgets('Bus is late: delay, waiting, then the same step', (
    tester,
  ) async {
    final w = World();
    await open(tester, w);
    await signIn(tester, w, traveller);
    await startRoute(tester, 'easy');
    expect(find.byKey(const Key('bus-late')), findsNothing);
    await tap(tester, 'step-done');
    await tap(tester, 'bus-late');
    expect(find.text('The bus is late'), findsOneWidget);
    expect(
      find.textContaining('Your caretaker can see this in Sarthi.'),
      findsOneWidget,
    );
    expect(
      await w.alerts.alerts(caretakerId: 'c1', travellerId: 't1'),
      hasLength(1),
    );
    await tap(tester, 'keep-waiting');
    expect(find.text('Wait at the bus stop'), findsOneWidget);
    await tap(tester, 'bus-is-here');
    expect(find.text('Get on the bus'), findsOneWidget);
    expect(find.text('STEP 2 OF 4'), findsOneWidget);
  });

  testWidgets('Choose another route ends the trip after asking', (
    tester,
  ) async {
    final w = World();
    await open(tester, w);
    await signIn(tester, w, traveller);
    await startRoute(tester, 'easy');
    await tap(tester, 'step-done');
    await tap(tester, 'bus-late');
    await tap(tester, 'choose-another-route');
    expect(find.text('End this trip?'), findsOneWidget);
    await tap(tester, 'confirm-end-trip');
    expect(find.byType(RouteChoiceScreen), findsOneWidget);
    expect(await w.trips.recentTrips('t1'), hasLength(1));
  });

  testWidgets('sharing can be turned off and on without ending the trip', (
    tester,
  ) async {
    final w = World();
    await open(tester, w);
    await signIn(tester, w, traveller);
    await startRoute(tester, 'easy');
    await tap(tester, 'pause-trip');
    await tap(tester, 'journey-sharing');
    expect(find.text('Share your journey'), findsOneWidget);
    expect(
      find.textContaining('linked caretakers can see your live GPS location'),
      findsOneWidget,
    );
    expect(
      find.text(
        'Sharing is on. Your caretakers can see your journey steps and live GPS location.',
      ),
      findsOneWidget,
    );
    await expectAccessibleGuidelines(tester);
    await tap(tester, 'toggle-sharing');
    expect(
      find.text(
        'Sharing is off. Your caretakers will not get updates about this trip.',
      ),
      findsOneWidget,
    );
    expect(await w.seen(), isNull);
    expect(await w.links.linkedCaretakers('t1'), hasLength(1));
    await tap(tester, 'sharing-back');
    expect(find.text('Take a break'), findsOneWidget);
    await tap(tester, 'continue-trip');
    await tap(tester, 'step-done');
    expect(await w.seen(), isNull, reason: 'still off');

    go(tester, AppRoutePaths.travellerJourneySharing);
    await tester.pumpAndSettle();
    await tap(tester, 'toggle-sharing');
    expect((await w.seen())!.currentStep, 1);
  });

  testWidgets('no caretaker: nothing to share and no claim of being seen', (
    tester,
  ) async {
    final w = World(linked: false);
    await open(tester, w);
    await signIn(tester, w, traveller);
    await startRoute(tester, 'easy');
    go(tester, AppRoutePaths.travellerJourneySharing);
    await tester.pumpAndSettle();
    expect(
      find.text('No caretaker is linked, so nothing is shared.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('toggle-sharing')), findsNothing);
    go(tester, AppRoutePaths.travellerJourney);
    await tester.pumpAndSettle();
    for (var i = 0; i < 4; i++) {
      await tap(tester, 'step-done');
    }
    expect(find.text('You have arrived!'), findsOneWidget);
    expect(find.textContaining('can see in Sarthi'), findsNothing);
  });

  testWidgets('J02 shows sharing before the trip starts', (tester) async {
    final w = World();
    await open(tester, w);
    await signIn(tester, w, traveller);
    go(tester, AppRoutePaths.travellerRoute('t1-centre', 'easy'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Journey sharing will be on: your caretaker will see your journey '
        'steps and live GPS location.',
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('sharing-before-start-settings')),
      findsNothing,
    );
  });

  testWidgets('J02 says nothing is shared without a caretaker', (tester) async {
    final w = World(linked: false);
    await open(tester, w);
    await signIn(tester, w, traveller);
    go(tester, AppRoutePaths.travellerRoute('t1-centre', 'easy'));
    await tester.pumpAndSettle();
    expect(
      find.text('No caretaker is linked, so nothing is shared.'),
      findsOneWidget,
    );
  });

  testWidgets('no arrival claim when the update was not confirmed', (
    tester,
  ) async {
    final w = World(refuseUpdates: true);
    await open(tester, w);
    await signIn(tester, w, traveller);
    await startRoute(tester, 'easy');
    for (var i = 0; i < 4; i++) {
      await tap(tester, 'step-done');
    }
    expect(find.text('You have arrived!'), findsOneWidget);
    expect(find.textContaining('can see in Sarthi'), findsNothing);
    // The trip is still saved for the traveller.
    expect(await w.trips.recentTrips('t1'), hasLength(1));
  });

  testWidgets('one trip at a time from D01, J02 and practice', (tester) async {
    final w = World();
    await open(tester, w);
    await signIn(tester, w, traveller);
    await startRoute(tester, 'easy');
    go(tester, AppRoutePaths.home(UserRole.traveller));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('go-to-my-trip')), findsOneWidget);
    go(tester, AppRoutePaths.travellerRoute('t1-centre', 'change'));
    await tester.pumpAndSettle();
    expect(find.text('You already have a trip in progress.'), findsOneWidget);
    expect(find.byKey(const Key('start-trip')), findsNothing);
    go(tester, AppRoutePaths.travellerPractice);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('start-practice')), findsNothing);
    await tap(tester, 'go-to-my-trip');
    expect(find.text('STEP 1 OF 4'), findsOneWidget);
  });

  testWidgets('arrival and early ending reach the caretaker screens', (
    tester,
  ) async {
    final w = World();
    await open(tester, w);
    await signIn(tester, w, traveller);

    // A trip that arrives.
    await startRoute(tester, 'easy');
    for (var i = 0; i < 4; i++) {
      await tap(tester, 'step-done');
    }
    expect(
      find.textContaining('Your caretaker can see in Sarthi that you arrived.'),
      findsOneWidget,
    );
    await tap(tester, 'finish-trip');

    // A trip that ends early, with a late bus.
    await startRoute(tester, 'change');
    await tap(tester, 'step-done');
    await tap(tester, 'bus-late');
    await tap(tester, 'choose-another-route');
    await tap(tester, 'confirm-end-trip');

    // Traveller's own recent trips.
    go(tester, AppRoutePaths.travellerTrips);
    await tester.pumpAndSettle();
    expect(find.text('Today · Arrived'), findsOneWidget);
    expect(find.text('Today · Ended early'), findsOneWidget);
    go(tester, AppRoutePaths.travellerProfile);
    await tester.pumpAndSettle();
    await tap(tester, 'sign-out');
    await tap(tester, 'confirm-sign-out');

    // The caretaker sees the last report, the alert and the history.
    await signIn(tester, w, carer);
    expect(find.text('Asha ended the journey early'), findsOneWidget);
    expect(find.text('There is a new alert.'), findsOneWidget);
    expect(find.byKey(const Key('journey-stale')), findsNothing);
    await tap(tester, 'view-progress');
    expect(
      find.text(
        'Steps are marked only when Asha taps them. GPS location never '
        'advances a step.',
      ),
      findsOneWidget,
    );
    expect(find.text('Work / Centre'), findsOneWidget);
    await systemBack(tester);
    await tap(tester, 'alerts');
    expect(find.text('Asha said the bus is late'), findsOneWidget);
    await systemBack(tester);
    await tap(tester, 'more');
    await tap(tester, 'tool-history');
    expect(find.text('Today · Arrived'), findsOneWidget);
    expect(find.text('Today · Ended early'), findsOneWidget);
  });

  testWidgets('caretaker sees said-they-arrived and paused wording', (
    tester,
  ) async {
    final w = World();
    final now = DateTime.now();
    await open(tester, w);
    await signIn(tester, w, carer);
    for (final (status, text) in [
      (JourneyStatus.arrived, 'Asha said they arrived at Work / Centre'),
      (JourneyStatus.paused, 'Asha paused the journey'),
      (JourneyStatus.delayed, 'Asha said the bus is late'),
    ]) {
      await w.journeys.publish(
        't1',
        JourneySnapshot(
          id: 'j',
          fromName: '',
          toName: 'Work / Centre',
          steps: const ['One', 'Two'],
          currentStep: 1,
          // An old final report is final, not "out of date".
          updatedAt: now.subtract(const Duration(hours: 2)),
          status: status,
        ),
      );
      // C06 reads again when it is shown again.
      await tap(tester, 'open-profile');
      await systemBack(tester);
      expect(find.text(text), findsOneWidget, reason: status.name);
      expect(
        find.byKey(const Key('journey-stale')),
        status.isFinal ? findsNothing : findsOneWidget,
        reason: status.name,
      );
    }
  });

  group('practice', () {
    testWidgets('pause, sharing and end stay labelled and report nothing', (
      tester,
    ) async {
      final w = World();
      await open(tester, w);
      await signIn(tester, w, traveller);
      await tap(tester, 'practice');
      await tap(tester, 'start-practice');
      await tap(tester, 'pause-trip');
      expect(find.byKey(const Key('practice-banner')), findsOneWidget);
      await tap(tester, 'journey-sharing');
      expect(find.text('Practice trips are never shared.'), findsOneWidget);
      expect(find.byKey(const Key('toggle-sharing')), findsNothing);
      await tap(tester, 'sharing-back');
      await tap(tester, 'end-trip');
      await tap(tester, 'confirm-end-trip');
      expect(find.byKey(const Key('practice-banner')), findsOneWidget);
      await tap(tester, 'ended-home');
      expect(find.byType(TravellerHomeScreen), findsOneWidget);
      expect(await w.seen(), isNull);
      expect(await w.trips.recentTrips('t1'), isEmpty);
      expect(
        await w.alerts.alerts(caretakerId: 'c1', travellerId: 't1'),
        isEmpty,
      );
    });
  });

  group('responsive and Nepali', () {
    for (final language in ['en', 'ne']) {
      testWidgets('$language lifecycle screens fit at 320 dp and 2x', (
        tester,
      ) async {
        final w = World();
        await open(
          tester,
          w,
          language: language,
          size: narrowPhone,
          textScale: 2,
        );
        await signIn(tester, w, traveller);
        await startRoute(tester, 'easy');
        await tap(tester, 'step-done');
        for (final key in [
          'bus-late',
          'keep-waiting',
          'waiting-pause',
          'journey-sharing',
        ]) {
          await tap(tester, key);
          expect(tester.takeException(), isNull, reason: key);
        }
        await tap(tester, 'sharing-back');
        await tap(tester, 'end-trip');
        expect(tester.takeException(), isNull);
        await tap(tester, 'confirm-end-trip');
        expect(tester.takeException(), isNull);
        final home = find.byKey(const Key('ended-home'));
        await tester.scrollUntilVisible(
          home,
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(home);
        await tester.pumpAndSettle();
        expect(home.hitTestable(), findsOneWidget);
      });
    }

    testWidgets('Nepali text comes from the Nepali strings', (tester) async {
      final w = World();
      await open(tester, w, language: 'ne');
      await signIn(tester, w, traveller);
      await startRoute(tester, 'easy');
      await tap(tester, 'pause-trip');
      expect(find.text('केही बेर आराम गर्नुहोस्'), findsOneWidget);
      expect(find.textContaining('चरण १ बाट'), findsOneWidget);
    });
  });
}
