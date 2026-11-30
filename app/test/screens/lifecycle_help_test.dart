import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sarthi/models/user_role.dart';
import 'package:sarthi/providers/speech_controller.dart';
import 'package:sarthi/routes/app_route_names.dart';
import 'package:sarthi/screens/authentication/sign_in/sign_in_screen.dart';
import 'package:sarthi/screens/caretaker/help/caretaker_help_screen.dart';
import 'package:sarthi/screens/common/general_help/general_help_screen.dart';
import 'package:sarthi/screens/traveller/help/help_screen.dart';
import 'package:sarthi/services/auth_service.dart';

import '../helpers/fake_auth_service.dart';
import '../helpers/fake_speech_call.dart';
import '../helpers/pump_app.dart';
import '../helpers/pump_sarthi.dart';
import 'journey_lifecycle_test.dart'
    show World, carer, field, go, tap, traveller;
import 'settings_test.dart' show open, signIn;

T read<T>(WidgetTester tester) =>
    Provider.of<T>(tester.element(find.byType(Scaffold).last), listen: false);

Finder get listenButton => find.byKey(const Key('listen-button'));

Future<void> listen(WidgetTester tester) async {
  await tester.tap(listenButton);
  await tester.pumpAndSettle();
}

Future<void> setLifecycle(WidgetTester tester, AppLifecycleState state) async {
  tester.binding.handleAppLifecycleStateChanged(state);
  await tester.pumpAndSettle();
}

/// Signs in with a wrong password, which opens T03.
Future<void> failSignIn(
  WidgetTester tester,
  UserRole role, {
  String language = 'en',
  Size size = figmaPhone,
  double textScale = 1,
}) async {
  await pumpApp(
    tester,
    AppRoutePaths.auth(role, AuthStep.signIn),
    language: language,
    size: size,
    textScale: textScale,
    authService: FakeAuthService()..signInResult = const SignInRejected(),
  );
  await tester.enterText(field('sign-in-identifier'), 'me@example.com');
  await tester.enterText(field('sign-in-password'), 'wrong pass 123');
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  await tapVisible(tester, find.byKey(const Key('sign-in-submit')));
}

void main() {
  group('speech and the app lifecycle', () {
    // Android moves through the states in this order; speech started just
    // before each step must stop at that step.
    const order = [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.detached,
    ];
    for (final (index, state) in order.indexed) {
      testWidgets('${state.name} stops speech and resets Listen', (
        tester,
      ) async {
        final speech = FakeSpeechService();
        await pumpApp(tester, AppRoutePaths.roleChoice, speechService: speech);
        for (final earlier in order.take(index)) {
          await setLifecycle(tester, earlier);
        }
        // No frames are drawn while the app is not visible, so speech is
        // started on the controller rather than by tapping Listen.
        final controller = read<SpeechController>(tester);
        await controller.speak('Where are you going?', 'en');
        expect(controller.speaking, isTrue);
        final stops = speech.stops;

        await setLifecycle(tester, state);
        expect(speech.stops, greaterThan(stops));
        expect(controller.speaking, isFalse);

        // Back in Sarthi: Listen is in its normal state, nothing speaks.
        final spoken = speech.spoken.length;
        final back = [
          ...order.take(index + 1).toList().reversed.skip(1),
          AppLifecycleState.resumed,
        ];
        for (final step in back) {
          if (state == AppLifecycleState.detached) break;
          await setLifecycle(tester, step);
        }
        if (state == AppLifecycleState.detached) {
          await setLifecycle(tester, AppLifecycleState.resumed);
        }
        expect(find.text('Listen'), findsOneWidget);
        expect(find.text('Stop'), findsNothing);
        expect(speech.spoken.length, spoken);
      });
    }

    testWidgets('resuming never starts speech again', (tester) async {
      final speech = FakeSpeechService();
      await pumpApp(tester, AppRoutePaths.roleChoice, speechService: speech);
      await listen(tester);
      expect(speech.spoken, hasLength(1));
      await setLifecycle(tester, AppLifecycleState.inactive);
      await setLifecycle(tester, AppLifecycleState.hidden);
      await setLifecycle(tester, AppLifecycleState.paused);
      await setLifecycle(tester, AppLifecycleState.hidden);
      await setLifecycle(tester, AppLifecycleState.inactive);
      await setLifecycle(tester, AppLifecycleState.resumed);
      expect(speech.spoken, hasLength(1));
      expect(find.text('Listen'), findsOneWidget);
    });

    testWidgets('speech still starting when the app leaves is cancelled', (
      tester,
    ) async {
      final speech = FakeSpeechService()..hold = Completer<void>();
      await pumpApp(tester, AppRoutePaths.roleChoice, speechService: speech);
      await tester.tap(listenButton);
      await tester.pump();
      await setLifecycle(tester, AppLifecycleState.inactive);
      final stops = speech.stops;
      speech.hold!.complete();
      await tester.pumpAndSettle();
      // The late start is stopped and the button does not say Stop.
      expect(speech.stops, greaterThan(stops));
      expect(find.text('Stop'), findsNothing);
      await setLifecycle(tester, AppLifecycleState.resumed);
    });

    testWidgets('navigation still stops speech', (tester) async {
      final speech = FakeSpeechService();
      await pumpApp(tester, AppRoutePaths.roleChoice, speechService: speech);
      await listen(tester);
      final stops = speech.stops;
      await tapVisible(tester, find.byKey(const Key('role-travelling-action')));
      expect(speech.stops, greaterThan(stops));
    });
  });

  group('HELP before sign-in', () {
    testWidgets('role choice HELP opens general guidance with Back', (
      tester,
    ) async {
      await pumpApp(tester, AppRoutePaths.roleChoice);
      await tapVisible(tester, find.byKey(const Key('help-button')));
      expect(find.byType(GeneralHelpScreen), findsOneWidget);
      expect(find.text('Getting help'), findsOneWidget);
      expect(find.textContaining('cannot contact anyone'), findsOneWidget);
      expect(find.textContaining('not an emergency service'), findsOneWidget);
      expect(find.byKey(const Key('general-help-sign-in')), findsNothing);
      await tapVisible(tester, find.byKey(const Key('general-help-back')));
      expect(find.byType(GeneralHelpScreen), findsNothing);
      await expectAccessibleGuidelines(tester);
    });

    testWidgets('HELP on sign-in leads back to that role', (tester) async {
      await pumpApp(tester, AppRoutePaths.caretakerSignIn);
      await tapVisible(tester, find.byKey(const Key('help-button')));
      expect(find.byType(GeneralHelpScreen), findsOneWidget);
      await tapVisible(tester, find.byKey(const Key('general-help-forgot')));
      expect(find.byKey(const Key('reset-send')), findsOneWidget);
    });

    testWidgets('T03 Ask a caretaker for help: guidance only, nothing sent', (
      tester,
    ) async {
      final auth = FakeAuthService()..signInResult = const SignInRejected();
      await pumpApp(tester, AppRoutePaths.travellerSignIn, authService: auth);
      await tester.enterText(field('sign-in-identifier'), 'me@example.com');
      await tester.enterText(field('sign-in-password'), 'wrong pass 123');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byKey(const Key('sign-in-submit')));
      expect(find.text('Try your password again'), findsOneWidget);
      expect(find.text('Ask a caretaker for help'), findsOneWidget);
      await tapVisible(tester, find.byKey(const Key('sign-in-failed-help')));

      expect(find.byType(GeneralHelpScreen), findsOneWidget);
      // No account details, contacts or numbers before sign-in.
      expect(find.textContaining('me@example.com'), findsNothing);
      expect(find.textContaining(RegExp(r'\d{6,}')), findsNothing);
      expect(find.textContaining('sent'), findsNothing);
      expect(find.byKey(const Key('call-caretaker')), findsNothing);
      // The help screen does not offer HELP to itself.
      final help = tester.widget<ButtonStyleButton>(
        find.descendant(
          of: find.byKey(const Key('help-button')),
          matching: find.bySubtype<ButtonStyleButton>(),
        ),
      );
      expect(help.onPressed, isNull);

      await tapVisible(tester, find.byKey(const Key('general-help-sign-in')));
      expect(find.byType(SignInScreen), findsOneWidget);
    });

    testWidgets('T03 still offers password recovery', (tester) async {
      await failSignIn(tester, UserRole.caretaker);
      expect(find.byKey(const Key('sign-in-failed-forgot')), findsOneWidget);
      await tapVisible(tester, find.byKey(const Key('sign-in-failed-help')));
      await tapVisible(tester, find.byKey(const Key('general-help-forgot')));
      expect(find.byType(GeneralHelpScreen), findsNothing);
    });
  });

  group('HELP by role', () {
    testWidgets('traveller HELP still opens H02', (tester) async {
      final w = World();
      await open(tester, w);
      await signIn(tester, w, traveller);
      await tap(tester, 'help-button');
      expect(find.byType(HelpScreen), findsOneWidget);
    });

    testWidgets('caretaker HELP opens guidance and raises no alert', (
      tester,
    ) async {
      final w = World();
      await open(tester, w);
      await signIn(tester, w, carer);
      final before = await w.alerts.alerts(
        caretakerId: 'c1',
        travellerId: 't1',
      );
      await tap(tester, 'help-button');
      expect(find.byType(CaretakerHelpScreen), findsOneWidget);
      expect(find.text('Help for caretakers'), findsOneWidget);
      expect(find.textContaining('does not send SMS'), findsOneWidget);
      expect(find.textContaining('not an emergency service'), findsOneWidget);
      await expectAccessibleGuidelines(tester);
      await tap(tester, 'caretaker-help-alerts');
      expect(find.byType(CaretakerHelpScreen), findsNothing);
      final after = await w.alerts.alerts(caretakerId: 'c1', travellerId: 't1');
      expect(after.length, before.length);
    });

    testWidgets('caretaker without a chosen traveller only has Back', (
      tester,
    ) async {
      final w = World(linked: false);
      await open(tester, w);
      await signIn(tester, w, carer);
      await tap(tester, 'help-button');
      expect(find.byKey(const Key('caretaker-help-alerts')), findsNothing);
      await tap(tester, 'caretaker-help-back');
      expect(find.byType(CaretakerHelpScreen), findsNothing);
    });

    testWidgets('a traveller cannot open caretaker help', (tester) async {
      final w = World();
      await open(tester, w);
      await signIn(tester, w, traveller);
      go(tester, AppRoutePaths.caretakerHelp);
      await tester.pumpAndSettle();
      expect(find.byType(CaretakerHelpScreen), findsNothing);
    });
  });

  group('responsive and Nepali', () {
    for (final language in ['en', 'ne']) {
      testWidgets('$language general help fits at 320 dp and 2x', (
        tester,
      ) async {
        await pumpApp(
          tester,
          AppRoutePaths.generalHelpFor(UserRole.traveller),
          language: language,
          size: narrowPhone,
          textScale: 2,
        );
        expect(tester.takeException(), isNull);
        await tapVisible(tester, find.byKey(const Key('general-help-forgot')));
        expect(tester.takeException(), isNull);
      });

      testWidgets('$language T03 fits at 320 dp and 2x', (tester) async {
        await failSignIn(
          tester,
          UserRole.caretaker,
          language: language,
          size: narrowPhone,
          textScale: 2,
        );
        await tapVisible(tester, find.byKey(const Key('sign-in-failed-help')));
        expect(find.byType(GeneralHelpScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('$language caretaker help fits at 320 dp and 2x', (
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
        await signIn(tester, w, carer);
        await tap(tester, 'help-button');
        await tap(tester, 'caretaker-help-back');
        expect(tester.takeException(), isNull);
      });
    }
  });
}
