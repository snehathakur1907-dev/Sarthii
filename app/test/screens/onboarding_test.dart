import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarthi/routes/app_route_names.dart';
import 'package:sarthi/screens/authentication/sign_in/sign_in_screen.dart';
import 'package:sarthi/screens/common/foundation_screen.dart';
import 'package:sarthi/screens/onboarding/role_choice/role_choice_screen.dart';
import 'package:sarthi/screens/onboarding/welcome/welcome_screen.dart';

import '../helpers/pump_app.dart';
import '../helpers/pump_sarthi.dart';

void main() {
  testWidgets('S01 shows the logo and waits for Start', (tester) async {
    await pumpApp(tester, AppRoutePaths.welcome);

    expect(
      find.bySemanticsLabel('Sarthi logo: route line with two pins'),
      findsOneWidget,
    );
    // No timed steps: nothing advances on its own.
    await tester.pump(const Duration(seconds: 30));
    expect(find.byType(WelcomeScreen), findsOneWidget);

    await tapVisible(tester, find.byKey(const Key('welcome-start')));
    expect(find.byType(RoleChoiceScreen), findsOneWidget);
    await expectAccessibleGuidelines(tester);
  });

  testWidgets('S02 cards and buttons open the matching sign in; Back works', (
    tester,
  ) async {
    await pumpApp(tester, AppRoutePaths.welcome);
    await tapVisible(tester, find.byKey(const Key('welcome-start')));

    expect(
      tester.getSemantics(find.text('Who are you?')),
      isSemantics(isHeader: true),
    );

    await tapVisible(tester, find.byKey(const Key('role-traveller')));
    expect(find.text('Traveller sign in'), findsOneWidget);
    await tapVisible(tester, find.byKey(const Key('sign-in-back')));
    expect(find.byType(RoleChoiceScreen), findsOneWidget);

    await tapVisible(tester, find.byKey(const Key('role-caretaker-action')));
    expect(find.text('Caretaker sign in'), findsOneWidget);
    await tapVisible(tester, find.byKey(const Key('sign-in-back')));

    await tapVisible(tester, find.byKey(const Key('role-travelling-action')));
    expect(find.text('Traveller sign in'), findsOneWidget);
    await tapVisible(tester, find.byKey(const Key('sign-in-back')));

    await tapVisible(tester, find.byKey(const Key('role-back')));
    expect(find.byType(WelcomeScreen), findsOneWidget);
  });

  testWidgets('S02 opened directly: Back returns to the welcome screen', (
    tester,
  ) async {
    await pumpApp(tester, AppRoutePaths.roleChoice);
    await tapVisible(tester, find.byKey(const Key('role-back')));
    expect(find.byType(WelcomeScreen), findsOneWidget);
    await expectAccessibleGuidelines(tester);
  });

  testWidgets('debug start view links to the welcome screen', (tester) async {
    await pumpApp(tester, AppRoutePaths.foundation);
    expect(find.byType(FoundationScreen), findsOneWidget);
    await tapVisible(tester, find.byKey(const Key('open-welcome')));
    expect(find.byType(WelcomeScreen), findsOneWidget);
  });

  for (final language in ['en', 'ne']) {
    for (final location in [
      AppRoutePaths.welcome,
      AppRoutePaths.roleChoice,
      AppRoutePaths.travellerSignIn,
      AppRoutePaths.caretakerSignIn,
    ]) {
      testWidgets('$language $location fits at 320 dp and 2x text', (
        tester,
      ) async {
        await pumpApp(
          tester,
          location,
          language: language,
          size: narrowPhone,
          textScale: 2,
        );
        expect(tester.takeException(), isNull);
        final last = location == AppRoutePaths.welcome
            ? find.byKey(const Key('welcome-start'))
            : location == AppRoutePaths.roleChoice
            ? find.byKey(const Key('role-back'))
            : find.byKey(const Key('sign-in-back'));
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
  }

  testWidgets('Nepali titles come from the Nepali strings', (tester) async {
    await pumpApp(tester, AppRoutePaths.roleChoice, language: 'ne');
    expect(find.text('तपाईं को हुनुहुन्छ?'), findsOneWidget);
    await tapVisible(tester, find.byKey(const Key('role-caretaker-action')));
    expect(find.byType(SignInScreen), findsOneWidget);
    expect(find.text('हेरचाहकर्ता साइन इन'), findsOneWidget);
  });
}
