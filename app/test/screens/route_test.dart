import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sarthi/mock/mock_route_service.dart';
import 'package:sarthi/mock/mock_trip_history_service.dart';
import 'package:sarthi/models/signed_in_account.dart';
import 'package:sarthi/models/saved_place.dart';
import 'package:sarthi/models/travel_route.dart';
import 'package:sarthi/models/trip_record.dart';
import 'package:sarthi/models/user_role.dart';
import 'package:sarthi/routes/app_route_names.dart';
import 'package:sarthi/screens/traveller/home/traveller_home_screen.dart';
import 'package:sarthi/screens/traveller/route_choice/route_choice_screen.dart';
import 'package:sarthi/services/auth_service.dart';
import 'package:sarthi/services/route_service.dart';
import 'package:sarthi/widgets/sarthi_button.dart';

import '../fixtures/route_fixtures.dart';
import '../helpers/fake_auth_service.dart';
import '../helpers/pump_app.dart';
import '../helpers/pump_sarthi.dart';

/// Test fixture routes for traveller t1's sample "Work / Centre" place, and
/// one for another traveller that t1 must never see.
MockRouteService fixtureRoutes({bool practice = false}) => MockRouteService(
  routes: {
    't1': {
      't1-centre': [
        easiest('t1-centre', practice: practice),
        incompleteFastest('t1-centre'),
        walkingOnly('t1-centre'),
      ],
    },
    't2': {
      't2-centre': [easiest('t2-centre')],
    },
  },
);

class _FlakyRoutes implements RouteService {
  int calls = 0;

  @override
  Future<List<TravelRoute>> routesTo({
    required String travellerId,
    required String placeId,
  }) async {
    calls++;
    if (calls == 1) throw const RoutesUnavailableException();
    return [easiest(placeId)];
  }

  @override
  Future<TravelRoute> resolveCurrentOrigin({
    required String routeId,
    required String placeId,
    required GeoPoint position,
  }) => Future.error(const RoutesUnavailableException());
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

Future<void> signIn(
  WidgetTester tester, {
  RouteService? routes,
  MockTripHistoryService? trips,
  String language = 'en',
  Size size = figmaPhone,
  double textScale = 1,
}) async {
  await pumpApp(
    tester,
    AppRoutePaths.travellerSignIn,
    language: language,
    size: size,
    textScale: textScale,
    routeService: routes ?? fixtureRoutes(),
    tripHistoryService: trips,
    authService: FakeAuthService()
      ..signInResult = const SignInSuccess(
        SignedInAccount(id: 't1', role: UserRole.traveller, name: 'Asha'),
      ),
  );
  await tester.enterText(field('sign-in-identifier'), 'me@example.com');
  await tester.enterText(field('sign-in-password'), 'secret pass 123');
  await tapVisible(tester, find.byKey(const Key('sign-in-submit')));
}

Future<void> openCentre(WidgetTester tester) =>
    tapVisible(tester, find.byKey(const ValueKey('place-t1-centre')));

void main() {
  group('J01 route choice', () {
    testWidgets('lists the routes with only the figures supplied', (
      tester,
    ) async {
      await signIn(tester);
      await openCentre(tester);
      expect(find.byType(RouteChoiceScreen), findsOneWidget);
      expect(find.text('Choose your route'), findsOneWidget);
      expect(find.text('Going to Work / Centre'), findsOneWidget);
      expect(find.text('Easiest · 35 min'), findsOneWidget);
      expect(find.text('1 bus · 5 min walk · 4 steps'), findsOneWidget);
      expect(find.text('Fastest · 28 min'), findsOneWidget);
      expect(
        find.text('2 buses · change once · 4 steps · Not complete yet'),
        findsOneWidget,
      );
      expect(find.text('Less walking'), findsOneWidget);
      expect(find.text('1 step'), findsOneWidget);
      // No Figma sample places, stops or times.
      for (final sample in ['Kalanki', 'Ratnapark', 'Tripureshwor']) {
        expect(find.textContaining(sample), findsNothing, reason: sample);
      }
      expect(find.byKey(const Key('practice-route')), findsNothing);
      expect(find.byKey(const Key('help-button')), findsOneWidget);
      await expectAccessibleGuidelines(tester);
    });

    testWidgets('practice routes are never listed for a saved place', (
      tester,
    ) async {
      await signIn(tester, routes: fixtureRoutes(practice: true));
      await openCentre(tester);
      // The practice "Easiest" route is dropped; only real ones remain.
      expect(find.text('Easiest · 35 min'), findsNothing);
      expect(find.text('Fastest · 28 min'), findsOneWidget);
      expect(find.byKey(const Key('practice-route')), findsNothing);
    });

    testWidgets('no route: an honest unavailable state', (tester) async {
      await signIn(tester, routes: MockRouteService());
      await openCentre(tester);
      expect(find.byKey(const Key('no-routes')), findsOneWidget);
      expect(
        find.text(
          'No route is ready for Work / Centre yet. Ask your caretaker for '
          'help.',
        ),
        findsOneWidget,
      );
      await tapVisible(tester, find.byKey(const Key('destination-back')));
      expect(find.byType(TravellerHomeScreen), findsOneWidget);
    });

    testWidgets('a failed load can be retried', (tester) async {
      final routes = _FlakyRoutes();
      await signIn(tester, routes: routes);
      await openCentre(tester);
      expect(find.byKey(const Key('routes-load-failed')), findsOneWidget);
      await tapVisible(tester, find.byKey(const Key('routes-retry')));
      expect(find.text('Easiest · 35 min'), findsOneWidget);
      expect(routes.calls, 2);
    });

    testWidgets('another traveller\'s place and routes are never shown', (
      tester,
    ) async {
      await signIn(tester);
      go(tester, AppRoutePaths.travellerDestination('t2-centre'));
      await tester.pumpAndSettle();
      expect(find.text('Place not found'), findsOneWidget);
      expect(find.text('Easiest · 35 min'), findsNothing);
      go(tester, AppRoutePaths.travellerRoute('t2-centre', 'easy'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('route-missing')), findsOneWidget);
      expect(find.byKey(const Key('start-trip')), findsNothing);
    });
  });

  group('J02 overview and starting', () {
    testWidgets('a complete route lists its steps and can start', (
      tester,
    ) async {
      await signIn(tester);
      await openCentre(tester);
      await tapVisible(tester, find.byKey(const ValueKey('route-easy')));
      expect(find.text('Your trip to Work / Centre'), findsOneWidget);
      for (final line in [
        '1. Walk to your bus stop',
        '2. Get on the blue bus',
        '3. Get off at your stop',
        '4. Walk to the Centre',
      ]) {
        expect(find.text(line), findsOneWidget, reason: line);
      }
      expect(find.byKey(const Key('route-incomplete')), findsNothing);
      expect(find.text('Sharing settings'), findsNothing);
      expect(find.textContaining('turn it off during the trip'), findsNothing);
      await expectAccessibleGuidelines(tester);

      await tapVisible(tester, find.byKey(const Key('start-trip')));
      expect(find.text('Walk to the bus stop'), findsOneWidget);
      expect(find.text('STEP 1 OF 4'), findsOneWidget);
      expect(find.byKey(const Key('traveller-journey-map')), findsOneWidget);
      // Leaving from the first step asks first, then shows Trip ended.
      await systemBack(tester);
      await tapVisible(tester, find.byKey(const Key('confirm-end-trip')));
      expect(find.text('Trip ended'), findsOneWidget);
      await tapVisible(tester, find.byKey(const Key('ended-home')));
      go(tester, AppRoutePaths.travellerRoute('t1-centre', 'easy'));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byKey(const Key('change-route')));
      expect(find.byType(RouteChoiceScreen), findsOneWidget);
    });

    testWidgets('an incomplete route cannot be started', (tester) async {
      await signIn(tester);
      await openCentre(tester);
      await tapVisible(tester, find.byKey(const ValueKey('route-fast')));
      expect(find.byKey(const Key('route-incomplete')), findsOneWidget);
      while (find.byKey(const Key('start-trip')).evaluate().isEmpty) {
        await tester.drag(
          find.byType(CustomScrollView).first,
          const Offset(0, -500),
        );
        await tester.pumpAndSettle();
      }
      final start = tester.widget<SarthiButton>(
        find.byKey(const Key('start-trip')),
      );
      expect(start.onPressed, isNull);
      await tester.tap(find.byKey(const Key('start-trip')));
      await tester.pumpAndSettle();
      expect(find.text('STEP 1 OF 4'), findsNothing);

      // With no journey started, the journey screen says so.
      go(tester, AppRoutePaths.travellerJourney);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('no-trip')), findsOneWidget);
    });

    testWidgets('an unknown route id says it is no longer available', (
      tester,
    ) async {
      await signIn(tester);
      go(tester, AppRoutePaths.travellerRoute('t1-centre', 'gone'));
      await tester.pumpAndSettle();
      expect(find.text('This route is no longer available.'), findsOneWidget);
    });

    testWidgets('Repeat trip leads to route choice for that place', (
      tester,
    ) async {
      await signIn(
        tester,
        trips: MockTripHistoryService(
          trips: {
            't1': [
              TripRecord(
                id: 'trip-1',
                fromName: 'Home',
                toName: 'Work / Centre',
                startedAt: DateTime(2026, 11, 26, 8),
                outcome: TripOutcome.arrived,
                placeId: 't1-centre',
              ),
            ],
          },
        ),
      );
      await tapVisible(tester, find.byKey(const Key('recent-trips')));
      await tapVisible(tester, find.byKey(const Key('repeat-trip')));
      expect(find.byType(RouteChoiceScreen), findsOneWidget);
      expect(find.text('Easiest · 35 min'), findsOneWidget);
    });

    testWidgets('a caretaker cannot open traveller route screens', (
      tester,
    ) async {
      await pumpApp(
        tester,
        AppRoutePaths.caretakerSignIn,
        routeService: fixtureRoutes(),
        authService: FakeAuthService()
          ..signInResult = const SignInSuccess(
            SignedInAccount(id: 'c1', role: UserRole.caretaker, name: 'C'),
          ),
      );
      await tester.enterText(field('sign-in-identifier'), 'c@example.com');
      await tester.enterText(field('sign-in-password'), 'secret pass 123');
      await tapVisible(tester, find.byKey(const Key('sign-in-submit')));
      go(tester, AppRoutePaths.travellerRoute('t1-centre', 'easy'));
      await tester.pumpAndSettle();
      expect(path(tester), AppRoutePaths.home(UserRole.caretaker));
    });
  });

  group('responsive and Nepali', () {
    for (final language in ['en', 'ne']) {
      testWidgets('$language J01 and J02 fit at 320 dp and 2x', (tester) async {
        await signIn(
          tester,
          language: language,
          size: narrowPhone,
          textScale: 2,
        );
        go(tester, AppRoutePaths.travellerDestination('t1-centre'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        go(tester, AppRoutePaths.travellerRoute('t1-centre', 'fast'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        go(tester, AppRoutePaths.travellerRoute('t1-centre', 'easy'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final last = find.byKey(const Key('change-route'));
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

    testWidgets('Nepali text and digits come from the Nepali strings', (
      tester,
    ) async {
      await signIn(tester, language: 'ne');
      go(tester, AppRoutePaths.travellerDestination('t1-centre'));
      await tester.pumpAndSettle();
      expect(find.text('आफ्नो बाटो छान्नुहोस्'), findsOneWidget);
      expect(find.text('सबैभन्दा सजिलो · ३५ मिनेट'), findsOneWidget);
    });
  });
}
