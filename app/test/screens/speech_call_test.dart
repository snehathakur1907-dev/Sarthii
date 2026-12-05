import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sarthi/mock/mock_account_link_service.dart';
import 'package:sarthi/mock/mock_alert_service.dart';
import 'package:sarthi/mock/mock_route_service.dart';
import 'package:sarthi/models/linked_caretaker.dart';
import 'package:sarthi/models/linked_traveller.dart';
import 'package:sarthi/models/signed_in_account.dart';
import 'package:sarthi/models/user_role.dart';
import 'package:sarthi/routes/app_route_names.dart';
import 'package:sarthi/services/auth_service.dart';
import 'package:sarthi/services/account_link_service.dart';
import 'package:sarthi/services/call_service.dart';

import '../fixtures/route_fixtures.dart';
import '../helpers/fake_auth_service.dart';
import '../helpers/fake_speech_call.dart';
import '../helpers/pump_app.dart';
import '../helpers/pump_sarthi.dart';

const traveller = SignedInAccount(
  id: 't1',
  role: UserRole.traveller,
  name: 'Asha',
);
const carer = SignedInAccount(id: 'c1', role: UserRole.caretaker, name: 'C');

/// Test fixture phone numbers only.
MockAccountLinkService fixtureLinks({
  bool phones = true,
  bool twoCaretakers = false,
}) => MockAccountLinkService.byTraveller(
  {
    't1': [
      const LinkedCaretaker(id: 'c1', name: 'Carer'),
      if (twoCaretakers) const LinkedCaretaker(id: 'c2', name: 'Second'),
    ],
  },
  travellerNames: const {'t1': 'Asha'},
  phones: phones
      ? const {'c1': '9800005678', 'c2': '9811112222', 't1': '9800001234'}
      : const {},
);

class World {
  World({MockAccountLinkService? links, this.alertContact})
    : links = links ?? fixtureLinks();

  final MockAccountLinkService links;
  final ContactResult? alertContact;
  final speech = FakeSpeechService();
  final calls = FakeCallService();
  final auth = FakeAuthService();
}

class _AlertContactService extends MockAlertService {
  _AlertContactService(this.result);

  final ContactResult result;

  @override
  Future<ContactResult> contactForAlert({required String alertId}) async =>
      result;
}

Finder field(String key) =>
    find.descendant(of: find.byKey(Key(key)), matching: find.byType(TextField));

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
  speechService: w.speech,
  callService: w.calls,
  alertService: w.alertContact == null
      ? null
      : _AlertContactService(w.alertContact!),
  routeService: MockRouteService(
    routes: {
      't1': {
        't1-centre': [easiest('t1-centre')],
      },
    },
  ),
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

void main() {
  group('Listen', () {
    testWidgets('speaks only on a tap; a second tap stops', (tester) async {
      final w = World();
      await open(tester, w);
      await signIn(tester, w, traveller);
      expect(w.speech.spoken, isEmpty, reason: 'no automatic speech');
      await tap(tester, 'listen-button');
      expect(w.speech.spoken.single, ('en', 'Where are you going?'));
      expect(find.text('Stop'), findsOneWidget);
      await tap(tester, 'listen-button');
      expect(w.speech.stops, greaterThanOrEqualTo(1));
      expect(find.text('Listen'), findsOneWidget);
    });

    testWidgets('a journey step reads its count and instruction', (
      tester,
    ) async {
      final w = World();
      await open(tester, w);
      await signIn(tester, w, traveller);
      go(tester, AppRoutePaths.travellerRoute('t1-centre', 'easy'));
      await tester.pumpAndSettle();
      await tap(tester, 'start-trip');
      await tap(tester, 'listen-button');
      expect(
        w.speech.spoken.last.$2,
        'Walk to the bus stop. Step 1 of 4. Walk to your bus stop',
      );
      // Moving on stops the old speech, so Listen reads the new step.
      final before = w.speech.stops;
      await tap(tester, 'step-done');
      expect(w.speech.stops, before + 1);
      expect(find.text('Stop'), findsNothing);
      await tap(tester, 'listen-button');
      expect(w.speech.spoken.last.$2, contains('Step 2 of 4'));
    });

    testWidgets('leaving the screen and changing language stop speech', (
      tester,
    ) async {
      final w = World();
      await open(tester, w);
      await signIn(tester, w, traveller);
      await tap(tester, 'listen-button');
      await tap(tester, 'recent-trips');
      expect(w.speech.stops, 1);
      expect(find.text('Stop'), findsNothing);
      await tap(tester, 'listen-button');
      await tap(tester, 'language-pill');
      expect(w.speech.stops, 2);
    });

    testWidgets('sign-in Listen never reads what was typed', (tester) async {
      final w = World();
      await open(tester, w);
      go(tester, AppRoutePaths.travellerSignIn);
      await tester.pumpAndSettle();
      await tester.enterText(field('sign-in-password'), 'secret pass 123');
      await tap(tester, 'listen-button');
      expect(w.speech.spoken.single.$2, isNot(contains('secret')));
    });

    testWidgets('Nepali speech; an honest message without a voice', (
      tester,
    ) async {
      final w = World()..speech.unavailable.add('ne');
      await open(tester, w, language: 'ne');
      await signIn(tester, w, traveller);
      await tap(tester, 'listen-button');
      expect(find.byKey(const Key('speech-message')), findsOneWidget);
      expect(find.textContaining('नेपाली आवाज छैन'), findsOneWidget);
      await tap(tester, 'speech-message-ok');
      expect(find.byKey(const Key('speech-message')), findsNothing);
      w.speech.unavailable.clear();
      await tap(tester, 'listen-button');
      expect(w.speech.spoken.single.$1, 'ne');
    });

    testWidgets('a failing engine is reported', (tester) async {
      final w = World()..speech.broken = true;
      await open(tester, w);
      await signIn(tester, w, traveller);
      await tap(tester, 'listen-button');
      expect(
        find.text('Sarthi could not read this aloud on this phone.'),
        findsOneWidget,
      );
    });

    testWidgets('practice steps are read with the practice label', (
      tester,
    ) async {
      final w = World();
      await open(tester, w);
      await signIn(tester, w, traveller);
      await tap(tester, 'practice');
      await tap(tester, 'start-practice');
      await tap(tester, 'listen-button');
      expect(
        w.speech.spoken.last.$2,
        startsWith('Practice mode — not real directions'),
      );
    });
  });

  group('calling', () {
    testWidgets('caretaker alert calls use alert-scoped contact access', (
      tester,
    ) async {
      final w = World(alertContact: const ContactNumber('9800001234'));
      await open(tester, w);
      await signIn(tester, w, carer);
      go(tester, AppRoutePaths.caretakerCallForAlert('alert-1'));
      await tester.pumpAndSettle();
      expect(find.text('Number: 98••••1234'), findsOneWidget);
      await tap(tester, 'open-phone-app');
      expect(w.calls.dialled, ['9800001234']);
      expect(find.textContaining('The phone app was opened.'), findsOneWidget);
      expect(find.textContaining('answered'), findsNothing);
    });

    testWidgets('caretaker alert contact network failure is stated honestly', (
      tester,
    ) async {
      final w = World(alertContact: const ContactUnavailable());
      await open(tester, w);
      await signIn(tester, w, carer);
      go(tester, AppRoutePaths.caretakerCallForAlert('alert-1'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Contact information could not be checked. Please try again.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('open-phone-app')), findsNothing);
      expect(w.calls.dialled, isEmpty);
    });

    testWidgets('traveller: dialler opens with the linked number only', (
      tester,
    ) async {
      final w = World();
      await open(tester, w);
      await signIn(tester, w, traveller);
      await tap(tester, 'help-button');
      await tap(tester, 'call-caretaker');
      expect(find.text('Call Carer'), findsWidgets);
      expect(find.text('Number: 98••••5678'), findsOneWidget);
      expect(find.textContaining('You press call yourself.'), findsOneWidget);
      expect(find.text('Call on phone'), findsOneWidget);
      await expectAccessibleGuidelines(tester);

      w.calls.hold = Completer<void>();
      await tester.tap(find.byKey(const Key('open-phone-app')));
      await tester.pump();
      await tester.tap(
        find.byKey(const Key('open-phone-app')),
        warnIfMissed: false,
      );
      w.calls.hold!.complete();
      await tester.pumpAndSettle();
      expect(w.calls.dialled, ['9800005678'], reason: 'one dial per tap');
      expect(find.textContaining('The phone app was opened.'), findsOneWidget);
      // Opening the dialler is not reported as a connected call.
      expect(find.textContaining('answered'), findsNothing);
      expect(find.byKey(const Key('call-send-help')), findsOneWidget);
    });

    testWidgets('a dialler that cannot open says so', (tester) async {
      final w = World()..calls.result = CallLaunchResult.failed;
      await open(tester, w);
      await signIn(tester, w, traveller);
      go(tester, AppRoutePaths.travellerCallCaretaker('c1'));
      await tester.pumpAndSettle();
      await tap(tester, 'open-phone-app');
      expect(
        find.text('The phone app could not be opened on this phone.'),
        findsOneWidget,
      );
    });

    testWidgets('no number: honest state and no dialler', (tester) async {
      final w = World(links: fixtureLinks(phones: false));
      await open(tester, w);
      await signIn(tester, w, traveller);
      await tap(tester, 'help-button');
      expect(find.byKey(const Key('call-caretaker')), findsNothing);
      go(tester, AppRoutePaths.travellerCallCaretaker('c1'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Carer has no phone number in Sarthi, so they cannot be called '
          'from here.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('open-phone-app')), findsNothing);
      expect(find.byKey(const Key('call-send-help')), findsOneWidget);
      expect(find.byKey(const Key('emergency-note')), findsNothing);
    });

    testWidgets('several caretakers: choose who to call', (tester) async {
      final w = World(links: fixtureLinks(twoCaretakers: true));
      await open(tester, w);
      await signIn(tester, w, traveller);
      await tap(tester, 'help-button');
      expect(find.text('Call a caretaker'), findsOneWidget);
      await tap(tester, 'call-caretaker');
      await tap(tester, 'call-c2');
      await tap(tester, 'open-phone-app');
      expect(w.calls.dialled, ['9811112222']);
    });

    testWidgets('only caretakers with a saved number are offered', (
      tester,
    ) async {
      final w = World(
        links: MockAccountLinkService.byTraveller(
          const {
            't1': [
              LinkedCaretaker(id: 'c1', name: 'No number'),
              LinkedCaretaker(id: 'c2', name: 'Callable'),
            ],
          },
          travellerNames: const {'t1': 'Asha'},
          phones: const {'c2': '9811112222'},
        ),
      );
      await open(tester, w);
      await signIn(tester, w, traveller);
      await tap(tester, 'help-button');
      expect(find.text('Call Callable'), findsOneWidget);
      expect(find.textContaining('No number'), findsNothing);
      await tap(tester, 'call-caretaker');
      await tap(tester, 'open-phone-app');
      expect(w.calls.dialled, ['9811112222']);
    });

    testWidgets('strangers and removed links are never dialled', (
      tester,
    ) async {
      final w = World();
      await open(tester, w);
      await signIn(tester, w, traveller);
      go(tester, AppRoutePaths.travellerCallCaretaker('c9'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('call-not-linked')), findsOneWidget);

      go(tester, AppRoutePaths.travellerCallCaretaker('c1'));
      await tester.pumpAndSettle();
      w.links.removeLink('c1', 't1');
      await tap(tester, 'open-phone-app');
      expect(find.byKey(const Key('call-not-linked')), findsOneWidget);
      expect(w.calls.dialled, isEmpty);
    });

    testWidgets('a call during a trip returns to the same step', (
      tester,
    ) async {
      final w = World();
      await open(tester, w);
      await signIn(tester, w, traveller);
      go(tester, AppRoutePaths.travellerRoute('t1-centre', 'easy'));
      await tester.pumpAndSettle();
      await tap(tester, 'start-trip');
      await tap(tester, 'step-done');
      await tap(tester, 'bus-late');
      await tap(tester, 'call-caretaker');
      await tap(tester, 'open-phone-app');
      await tap(tester, 'call-back');
      expect(find.text('The bus is late'), findsOneWidget);
      await tap(tester, 'keep-waiting');
      await tap(tester, 'bus-is-here');
      expect(find.text('STEP 2 OF 4'), findsOneWidget);
    });

    testWidgets('practice calling is simulated and opens nothing', (
      tester,
    ) async {
      final w = World();
      await open(tester, w);
      await signIn(tester, w, traveller);
      await tap(tester, 'practice');
      await tap(tester, 'start-practice');
      await tap(tester, 'help-button');
      await tap(tester, 'call-caretaker');
      expect(
        find.text('Practice: no call is made and the phone app does not open.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('open-phone-app')), findsNothing);
      await tap(tester, 'practice-call');
      expect(
        find.text('Practice: in a real trip, your phone app would open now.'),
        findsOneWidget,
      );
      expect(w.calls.dialled, isEmpty);
    });

    testWidgets('caretaker: Call from tools dials the chosen traveller', (
      tester,
    ) async {
      final w = World(
        links: MockAccountLinkService.byCaretaker(
          const {
            'c1': [LinkedTraveller(id: 't1', name: 'Asha')],
          },
          phones: const {'t1': '9800001234'},
        ),
      );
      await open(tester, w);
      await signIn(tester, w, carer);
      await tap(tester, 'more');
      await tap(tester, 'tool-call');
      expect(find.text('Number: 98••••1234'), findsOneWidget);
      await tap(tester, 'open-phone-app');
      expect(w.calls.dialled, ['9800001234']);
      expect(find.text('The phone app was opened.'), findsOneWidget);
    });
  });

  group('responsive and Nepali', () {
    for (final language in ['en', 'ne']) {
      testWidgets('$language call screen and speech message fit at 320, 2x', (
        tester,
      ) async {
        final w = World()..speech.unavailable.add(language);
        await open(
          tester,
          w,
          language: language,
          size: narrowPhone,
          textScale: 2,
        );
        await signIn(tester, w, traveller);
        await tap(tester, 'listen-button');
        expect(tester.takeException(), isNull);
        await tap(tester, 'speech-message-ok');
        go(tester, AppRoutePaths.travellerCallCaretaker('c1'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tap(tester, 'open-phone-app');
        expect(tester.takeException(), isNull);
        final back = find.byKey(const Key('call-back'));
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
  });
}
