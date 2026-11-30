import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sarthi/mock/mock_route_service.dart';
import 'package:sarthi/mock/mock_trip_history_service.dart';
import 'package:sarthi/models/signed_in_account.dart';
import 'package:sarthi/models/user_role.dart';
import 'package:sarthi/routes/app_route_names.dart';
import 'package:sarthi/screens/traveller/home/traveller_home_screen.dart';
import 'package:sarthi/services/auth_service.dart';

import '../fixtures/route_fixtures.dart';
import '../helpers/fake_auth_service.dart';
import '../helpers/pump_app.dart';
import '../helpers/pump_sarthi.dart';

MockRouteService routes() => MockRouteService(
  routes: {
    't1': {
      't1-centre': [withChange('t1-centre'), easiest('t1-centre')],
    },
  },
);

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

Future<MockTripHistoryService> signIn(
  WidgetTester tester, {
  String language = 'en',
  Size size = figmaPhone,
  double textScale = 1,
}) async {
  final trips = MockTripHistoryService();
  await pumpApp(
    tester,
    AppRoutePaths.travellerSignIn,
    language: language,
    size: size,
    textScale: textScale,
    routeService: routes(),
    tripHistoryService: trips,
    authService: FakeAuthService()
      ..signInResult = const SignInSuccess(
        SignedInAccount(id: 't1', role: UserRole.traveller, name: 'Asha'),
      ),
  );
  await tester.enterText(field('sign-in-identifier'), 'me@example.com');
  await tester.enterText(field('sign-in-password'), 'secret pass 123');
  await tapVisible(tester, find.byKey(const Key('sign-in-submit')));
  return trips;
}

Future<void> startRoute(WidgetTester tester, String routeId) async {
  go(tester, AppRoutePaths.travellerDestination('t1-centre'));
  await tester.pumpAndSettle();
  await tapVisible(tester, find.byKey(ValueKey('route-$routeId')));
  await tapVisible(tester, find.byKey(const Key('start-trip')));
}

Future<void> done(WidgetTester tester) =>
    tapVisible(tester, find.byKey(const Key('step-done')));

void main() {
  testWidgets('every step kind, one at a time, then arrival', (tester) async {
    final trips = await signIn(tester);
    await startRoute(tester, 'change');

    for (final (title, label, instruction, button) in [
      (
        'Walk to the bus stop',
        'STEP 1 OF 6',
        'Walk to your bus stop',
        'I am at the stop',
      ),
      (
        'Get on the bus',
        'STEP 2 OF 6',
        'Get on the blue bus',
        'I am on the bus',
      ),
      (
        'Ride the bus',
        'STEP 3 OF 6',
        'Stay on the bus and count the stops',
        'Next step',
      ),
      (
        'Change buses',
        'STEP 4 OF 6',
        'Get off and wait for the next bus',
        'I am on the next bus',
      ),
      (
        'Get off the bus',
        'STEP 5 OF 6',
        'Get off at your stop',
        'I got off safely',
      ),
      (
        'Walk to Work / Centre',
        'STEP 6 OF 6',
        'Walk to the Centre',
        'I am at Work / Centre',
      ),
    ]) {
      expect(find.text(title), findsOneWidget, reason: title);
      expect(find.text(label), findsOneWidget, reason: title);
      expect(find.text(instruction), findsOneWidget, reason: title);
      expect(find.text(button), findsOneWidget, reason: title);
      // One instruction, Listen and HELP, no practice banner.
      expect(find.byKey(const Key('step-instruction')), findsOneWidget);
      expect(find.byKey(const Key('help-button')), findsOneWidget);
      expect(find.byKey(const Key('practice-banner')), findsNothing);
      await done(tester);
    }

    expect(find.text('You have arrived!'), findsOneWidget);
    expect(
      find.text('Well done, Asha. You said you are at Work / Centre.'),
      findsOneWidget,
    );
    await expectAccessibleGuidelines(tester);
    await tapVisible(tester, find.byKey(const Key('finish-trip')));
    expect(find.byType(TravellerHomeScreen), findsOneWidget);
    // One trip record for this journey, as the traveller confirmed it.
    final recorded = await trips.recentTrips('t1');
    expect(recorded, hasLength(1));
    expect(recorded.single.toName, 'Work / Centre');
    go(tester, AppRoutePaths.travellerJourney);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('no-trip')), findsOneWidget);
  });

  testWidgets('a double tap moves on one step only', (tester) async {
    await signIn(tester);
    await startRoute(tester, 'easy');
    final button = find.byKey(const Key('step-done'));
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.tap(button, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.text('STEP 2 OF 4'), findsOneWidget);
  });

  testWidgets('nothing moves on by itself', (tester) async {
    await signIn(tester);
    await startRoute(tester, 'easy');
    await tester.pump(const Duration(minutes: 30));
    await tester.pumpAndSettle();
    expect(find.text('STEP 1 OF 4'), findsOneWidget);
  });

  testWidgets('Back goes to the previous step; leaving asks first', (
    tester,
  ) async {
    await signIn(tester);
    await startRoute(tester, 'easy');
    await done(tester);
    expect(find.text('STEP 2 OF 4'), findsOneWidget);
    await systemBack(tester);
    expect(find.text('STEP 1 OF 4'), findsOneWidget);
    // Leaving from the first step asks first (3G.3).
    await systemBack(tester);
    expect(find.text('End this trip?'), findsOneWidget);
    await tapVisible(tester, find.byKey(const Key('keep-travelling')));
    expect(find.text('STEP 1 OF 4'), findsOneWidget);
    await systemBack(tester);
    await tapVisible(tester, find.byKey(const Key('confirm-end-trip')));
    expect(find.text('Trip ended'), findsOneWidget);
    await tapVisible(tester, find.byKey(const Key('ended-home')));
    expect(find.byType(TravellerHomeScreen), findsOneWidget);
  });

  testWidgets('Back on arrival finishes the trip', (tester) async {
    await signIn(tester);
    await startRoute(tester, 'easy');
    for (var i = 0; i < 4; i++) {
      await done(tester);
    }
    await systemBack(tester);
    expect(find.byType(TravellerHomeScreen), findsOneWidget);
  });

  testWidgets('signing out ends the journey', (tester) async {
    await signIn(tester);
    await startRoute(tester, 'easy');
    go(tester, AppRoutePaths.travellerProfile);
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byKey(const Key('sign-out')));
    // Signing out during a trip asks first.
    expect(
      find.text('You are on a trip. Signing out ends it.'),
      findsOneWidget,
    );
    await tapVisible(tester, find.byKey(const Key('confirm-end-trip')));
    await signIn(tester);
    go(tester, AppRoutePaths.travellerJourney);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('no-trip')), findsOneWidget);
  });

  group('practice mode', () {
    testWidgets('clearly labelled throughout and never saved', (tester) async {
      final trips = await signIn(tester);
      await tapVisible(tester, find.byKey(const Key('practice')));
      expect(find.text('Practice a trip'), findsOneWidget);
      expect(
        find.text(
          'This is practice only. The steps are made up. Do not follow them '
          'on a real street or bus.',
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          'Practice trips are not saved and are not sent to your caretaker.',
        ),
        findsOneWidget,
      );
      await expectAccessibleGuidelines(tester);
      await tapVisible(tester, find.byKey(const Key('start-practice')));

      for (var i = 0; i < 5; i++) {
        expect(find.byKey(const Key('practice-banner')), findsOneWidget);
        expect(
          find.text('Practice mode — not real directions'),
          findsOneWidget,
        );
        if (i == 0) {
          expect(find.text('Walk to the practice bus stop.'), findsOneWidget);
          expect(find.text('STEP 1 OF 5'), findsOneWidget);
        }
        await done(tester);
      }
      expect(
        find.text('Well done, Asha. You said you are at the practice place.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('practice-banner')), findsOneWidget);
      await tapVisible(tester, find.byKey(const Key('finish-trip')));
      expect(await trips.recentTrips('t1'), isEmpty);
    });

    testWidgets('ending a practice trip asks first and saves nothing', (
      tester,
    ) async {
      await signIn(tester);
      await tapVisible(tester, find.byKey(const Key('practice')));
      await tapVisible(tester, find.byKey(const Key('start-practice')));
      await systemBack(tester);
      expect(find.text('End this trip?'), findsOneWidget);
      await tapVisible(tester, find.byKey(const Key('confirm-end-trip')));
      expect(
        find.text('You ended this practice trip. It was not saved.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('practice-banner')), findsOneWidget);
    });
  });

  group('responsive and Nepali', () {
    for (final language in ['en', 'ne']) {
      testWidgets('$language steps and arrival fit at 320 dp and 2x', (
        tester,
      ) async {
        await signIn(
          tester,
          language: language,
          size: narrowPhone,
          textScale: 2,
        );
        await startRoute(tester, 'change');
        for (var i = 0; i < 6; i++) {
          expect(tester.takeException(), isNull, reason: 'step $i');
          await done(tester);
        }
        expect(tester.takeException(), isNull);
        final finish = find.byKey(const Key('finish-trip'));
        await tester.scrollUntilVisible(
          finish,
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(finish);
        await tester.pumpAndSettle();
        expect(finish.hitTestable(), findsOneWidget);

        await tapVisible(tester, finish);
        await tapVisible(tester, find.byKey(const Key('practice')));
        expect(tester.takeException(), isNull);
        await tapVisible(tester, find.byKey(const Key('start-practice')));
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('Nepali step text comes from the Nepali strings', (
      tester,
    ) async {
      await signIn(tester, language: 'ne');
      await tapVisible(tester, find.byKey(const Key('practice')));
      await tapVisible(tester, find.byKey(const Key('start-practice')));
      expect(find.text('बस स्टपसम्म हिँड्नुहोस्'), findsOneWidget);
      expect(find.text('अभ्यास बस स्टपसम्म हिँड्नुहोस्।'), findsOneWidget);
      expect(find.text('अभ्यास मोड — वास्तविक निर्देशन होइन'), findsOneWidget);
    });
  });
}
