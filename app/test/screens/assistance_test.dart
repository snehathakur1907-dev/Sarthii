import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarthi/screens/caretaker/help/caretaker_help_screen.dart';
import 'package:go_router/go_router.dart';
import 'package:sarthi/mock/mock_account_link_service.dart';
import 'package:sarthi/mock/mock_alert_service.dart';
import 'package:sarthi/mock/mock_journey_monitor_service.dart';
import 'package:sarthi/mock/mock_route_service.dart';
import 'package:sarthi/mock/mock_trip_history_service.dart';
import 'package:sarthi/models/caretaker_alert.dart';
import 'package:sarthi/models/linked_caretaker.dart';
import 'package:sarthi/models/signed_in_account.dart';
import 'package:sarthi/models/user_role.dart';
import 'package:sarthi/routes/app_route_names.dart';
import 'package:sarthi/screens/traveller/home/traveller_home_screen.dart';
import 'package:sarthi/services/auth_service.dart';
import 'package:sarthi/widgets/sarthi_button.dart';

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

/// An alert service whose raises the test can hold or break.
class ControlledAlerts extends MockAlertService {
  ControlledAlerts({super.links});

  Completer<void>? hold;
  bool broken = false;
  int raises = 0;

  @override
  Future<CaretakerAlert> raise({
    required String travellerId,
    required AlertKind kind,
    String? lastStep,
    bool shareContact = false,
  }) async {
    raises++;
    await hold?.future;
    if (broken) throw Exception('offline');
    return super.raise(
      travellerId: travellerId,
      kind: kind,
      lastStep: lastStep,
      shareContact: shareContact,
    );
  }
}

class World {
  World({bool linked = true})
    : links = linked
          ? MockAccountLinkService.byTraveller(
              const {
                't1': [LinkedCaretaker(id: 'c1', name: 'Carer')],
              },
              travellerNames: const {'t1': 'Asha'},
            )
          : MockAccountLinkService() {
    alerts = ControlledAlerts(links: links);
    journeys = MockJourneyMonitorService(links: links);
    trips = MockTripHistoryService(links: links);
  }

  final MockAccountLinkService links;
  late final ControlledAlerts alerts;
  late final MockJourneyMonitorService journeys;
  late final MockTripHistoryService trips;
  final auth = FakeAuthService();
  final routes = MockRouteService(
    routes: {
      't1': {
        't1-centre': [easiest('t1-centre')],
      },
    },
  );

  Future<List<CaretakerAlert>> sent() =>
      alerts.alerts(caretakerId: 'c1', travellerId: 't1');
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
  alertService: w.alerts,
  journeyMonitorService: w.journeys,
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

Future<void> startTrip(WidgetTester tester) async {
  go(tester, AppRoutePaths.travellerRoute('t1-centre', 'easy'));
  await tester.pumpAndSettle();
  await tap(tester, 'start-trip');
}

SarthiButton helpButton(WidgetTester tester) => tester.widget<SarthiButton>(
  find.descendant(
    of: find.byKey(const Key('help-button')),
    matching: find.byType(SarthiButton),
    matchRoot: true,
  ),
);

void main() {
  testWidgets('HELP opens H02 for travellers only', (tester) async {
    final w = World();
    await open(tester, w);
    // Not signed in: no HELP button at all.
    go(tester, AppRoutePaths.travellerSignIn);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('help-button')), findsNothing);

    await signIn(tester, w, traveller);
    await tap(tester, 'help-button');
    expect(find.text('Help is here'), findsOneWidget);
    expect(find.text('Carer is your trusted contact.'), findsOneWidget);
    expect(
      find.text(
        'Sarthi is not an emergency service. If you are in danger now, ask '
        'a nearby adult or the police for help.',
      ),
      findsOneWidget,
    );
    // HELP on the help screen does not open itself again.
    expect(helpButton(tester).onPressed, isNull);
    await expectAccessibleGuidelines(tester);
    await tap(tester, 'help-back');
    expect(find.byType(TravellerHomeScreen), findsOneWidget);

    go(tester, AppRoutePaths.travellerProfile);
    await tester.pumpAndSettle();
    await tap(tester, 'sign-out');
    await tap(tester, 'confirm-sign-out');
    // Caretakers get their own guidance screen, which sends nothing.
    await signIn(tester, w, carer);
    await tap(tester, 'help-button');
    expect(find.byType(CaretakerHelpScreen), findsOneWidget);
    expect(find.text('Help is here'), findsNothing);
  });

  testWidgets('a help request is shown as sent only after the service', (
    tester,
  ) async {
    final w = World();
    await open(tester, w);
    await signIn(tester, w, traveller);
    await tap(tester, 'help-button');
    await tap(tester, 'help-send');
    expect(find.text('Ask for help'), findsOneWidget);
    expect(
      find.text(
        'Sending lets linked caretakers use your saved mobile number to call '
        'you about this request for 24 hours. If you have no saved number, '
        'they cannot call.',
      ),
      findsOneWidget,
    );
    w.alerts.hold = Completer<void>();
    await tester.tap(find.byKey(const Key('assist-send')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('assist-send')), warnIfMissed: false);
    await tester.pump();
    expect(find.text('Help request sent'), findsNothing);
    w.alerts.hold!.complete();
    await tester.pumpAndSettle();
    expect(w.alerts.raises, 1, reason: 'one request for a double tap');
    expect(find.text('Help request sent'), findsOneWidget);
    expect(
      find.text(
        'Your caretaker can see your request in Sarthi. Stay in a safe place.',
      ),
      findsOneWidget,
    );
    final alert = (await w.sent()).single;
    expect((alert.kind, alert.lastStep), (AlertKind.helpRequested, null));
  });

  testWidgets('a failed request says so and sends nothing', (tester) async {
    final w = World()..alerts.broken = true;
    await open(tester, w);
    await signIn(tester, w, traveller);
    go(tester, AppRoutePaths.travellerAssist(AssistKind.lost));
    await tester.pumpAndSettle();
    await tap(tester, 'assist-send');
    expect(
      find.text('The help request could not be sent. Please try again.'),
      findsOneWidget,
    );
    expect(find.text('Help request sent'), findsNothing);
    w.alerts.broken = false;
    expect(await w.sent(), isEmpty);
  });

  testWidgets('no caretaker: honest state, no send, guidance remains', (
    tester,
  ) async {
    final w = World(linked: false);
    await open(tester, w);
    await signIn(tester, w, traveller);
    await tap(tester, 'help-button');
    expect(
      find.text(
        'No caretaker is linked, so a help request cannot be sent. Ask an '
        'adult you trust who is near you.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('help-send')), findsNothing);
    await tap(tester, 'help-lost');
    expect(find.text('Stay in a safe place'), findsOneWidget);
    expect(find.byKey(const Key('assist-no-caretaker')), findsOneWidget);
    expect(find.byKey(const Key('assist-send')), findsNothing);
  });

  testWidgets('a link removed while open sends nothing', (tester) async {
    final w = World();
    await open(tester, w);
    await signIn(tester, w, traveller);
    go(tester, AppRoutePaths.travellerAssist(AssistKind.lost));
    await tester.pumpAndSettle();
    w.links.removeLink('c1', 't1');
    await tap(tester, 'assist-send');
    expect(find.byKey(const Key('assist-no-caretaker')), findsOneWidget);
    expect(find.text('Help request sent'), findsNothing);
    expect(w.alerts.raises, 0);
  });

  testWidgets('missed stop during a trip: step sent, same step after', (
    tester,
  ) async {
    final w = World();
    await open(tester, w);
    await signIn(tester, w, traveller);
    await startTrip(tester);
    await tap(tester, 'step-done');
    await tap(tester, 'step-done');
    expect(find.text('STEP 3 OF 4'), findsOneWidget);
    expect(find.byKey(const Key('cannot-find')), findsNothing);
    await tap(tester, 'missed-stop');
    expect(find.text('You missed your stop'), findsOneWidget);
    expect(
      find.text(
        'Stay calm and stay on the bus for now. Ask the driver or conductor '
        'for help. Contact your caretaker before you get off somewhere you '
        'do not know.',
      ),
      findsOneWidget,
    );
    expect(find.text('Your current step will be included.'), findsOneWidget);
    await tap(tester, 'assist-send');
    expect(find.text('Help request sent'), findsOneWidget);
    await tap(tester, 'help-sent-back');
    expect(find.text('STEP 3 OF 4'), findsOneWidget);
    expect(find.text('Get off the bus'), findsOneWidget);
    final alert = (await w.sent()).single;
    expect(
      (alert.kind, alert.lastStep),
      (AlertKind.missedStop, 'Get off at your stop'),
    );
  });

  testWidgets('HELP during a trip keeps the journey where it was', (
    tester,
  ) async {
    final w = World();
    await open(tester, w);
    await signIn(tester, w, traveller);
    await startTrip(tester);
    await tap(tester, 'step-done');
    await tap(tester, 'help-button');
    await tap(tester, 'help-back');
    expect(find.text('STEP 2 OF 4'), findsOneWidget);
    for (var i = 0; i < 2; i++) {
      await tap(tester, 'step-done');
    }
    await tap(tester, 'cannot-find');
    expect(find.text('You cannot find it'), findsOneWidget);
    await tap(tester, 'assist-back');
    expect(find.text('STEP 4 OF 4'), findsOneWidget);
  });

  testWidgets('sharing off: the step goes only with consent', (tester) async {
    final w = World();
    await open(tester, w);
    await signIn(tester, w, traveller);
    await startTrip(tester);
    go(tester, AppRoutePaths.travellerJourneySharing);
    await tester.pumpAndSettle();
    await tap(tester, 'toggle-sharing');

    go(tester, AppRoutePaths.travellerAssist(AssistKind.lost));
    await tester.pumpAndSettle();
    expect(find.text('Also send my current step'), findsOneWidget);
    await tap(tester, 'assist-send');
    await tap(tester, 'help-sent-back');

    go(tester, AppRoutePaths.travellerAssist(AssistKind.lost));
    await tester.pumpAndSettle();
    await tap(tester, 'include-step');
    await tap(tester, 'assist-send');

    final alerts = await w.sent();
    expect(
      alerts.map((a) => a.lastStep),
      unorderedEquals([null, 'Walk to your bus stop']),
    );
    // Sharing stays off.
    expect(
      await w.journeys.currentJourney(caretakerId: 'c1', travellerId: 't1'),
      isNull,
    );
  });

  testWidgets('the caretaker sees assistance alerts in Sarthi', (tester) async {
    final w = World();
    await open(tester, w);
    await signIn(tester, w, traveller);
    go(tester, AppRoutePaths.travellerAssist(AssistKind.lost));
    await tester.pumpAndSettle();
    await tap(tester, 'assist-send');
    go(tester, AppRoutePaths.travellerProfile);
    await tester.pumpAndSettle();
    await tap(tester, 'sign-out');
    await tap(tester, 'confirm-sign-out');

    await signIn(tester, w, carer);
    expect(find.text('There is a new alert.'), findsOneWidget);
    await tap(tester, 'alerts');
    expect(find.text('Asha feels lost'), findsOneWidget);
    await tapVisible(tester, find.text('Asha feels lost'));
    await tap(tester, 'alert-mark-seen');
    expect(find.text('Alert marked as seen'), findsOneWidget);
  });

  testWidgets('practice assistance is labelled and sends nothing', (
    tester,
  ) async {
    final w = World();
    await open(tester, w);
    await signIn(tester, w, traveller);
    await tap(tester, 'practice');
    await tap(tester, 'start-practice');
    for (var i = 0; i < 3; i++) {
      await tap(tester, 'step-done');
    }
    await tap(tester, 'missed-stop');
    expect(find.text('Practice: no help request is sent.'), findsOneWidget);
    await tap(tester, 'assist-send');
    expect(
      find.text('Practice: this is what you would see. No request was sent.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('practice-banner')), findsOneWidget);
    await tap(tester, 'help-sent-back');
    expect(find.text('STEP 4 OF 5'), findsOneWidget);
    expect(w.alerts.raises, 0);
    expect(await w.sent(), isEmpty);
  });

  group('responsive and Nepali', () {
    for (final language in ['en', 'ne']) {
      testWidgets('$language help screens fit at 320 dp and 2x', (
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
        await startTrip(tester);
        go(tester, AppRoutePaths.travellerJourneySharing);
        await tester.pumpAndSettle();
        await tap(tester, 'toggle-sharing');
        go(tester, AppRoutePaths.travellerHelp);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        for (final kind in AssistKind.values) {
          go(tester, AppRoutePaths.travellerAssist(kind));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: kind.name);
        }
        await tap(tester, 'include-step');
        await tap(tester, 'assist-send');
        expect(tester.takeException(), isNull);
        final back = find.byKey(const Key('help-sent-back'));
        await tester.scrollUntilVisible(
          back,
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(back);
        await tester.pumpAndSettle();
        expect(back.hitTestable(), findsOneWidget);
      });
    }

    testWidgets('Nepali text comes from the Nepali strings', (tester) async {
      final w = World();
      await open(tester, w, language: 'ne');
      await signIn(tester, w, traveller);
      await tap(tester, 'help-button');
      expect(find.text('सहयोग यहाँ छ'), findsOneWidget);
      expect(find.textContaining('सार्थी आपतकालीन सेवा होइन'), findsOneWidget);
    });
  });
}
