import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sarthi/app.dart';
import 'package:sarthi/models/signed_in_account.dart';
import 'package:sarthi/models/user_role.dart';
import 'package:sarthi/providers/app_state.dart';
import 'package:sarthi/routes/app_route_names.dart';
import 'package:sarthi/screens/authentication/forgot_password/forgot_password_screen.dart';
import 'package:sarthi/screens/authentication/register/register_screen.dart';
import 'package:sarthi/screens/authentication/register_review/register_review_screen.dart';
import 'package:sarthi/screens/authentication/sign_in/sign_in_screen.dart';
import 'package:sarthi/screens/common/page_not_found/page_not_found_screen.dart';
import 'package:sarthi/screens/caretaker/dashboard/caretaker_dashboard_screen.dart';
import 'package:sarthi/screens/onboarding/role_choice/role_choice_screen.dart';
import 'package:sarthi/screens/onboarding/welcome/welcome_screen.dart';
import 'package:sarthi/screens/traveller/home/traveller_home_screen.dart';
import 'package:sarthi/services/auth_service.dart';

import '../helpers/fake_auth_service.dart';
import '../helpers/pump_app.dart';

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

/// Android system Back.
Future<void> systemBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

Future<void> signIn(WidgetTester tester) async {
  await tester.enterText(field('sign-in-identifier'), 'me@example.com');
  await tester.enterText(field('sign-in-password'), 'any password');
  await tapVisible(tester, find.byKey(const Key('sign-in-submit')));
}

void main() {
  testWidgets('the app opens on Welcome', (tester) async {
    await tester.pumpWidget(SarthiApp(appState: AppState()));
    await tester.pumpAndSettle();
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(path(tester), AppRoutePaths.welcome);
  });

  testWidgets('system Back walks registration back to Welcome', (tester) async {
    await pumpApp(tester, AppRoutePaths.welcome);
    await tapVisible(tester, find.byKey(const Key('welcome-start')));
    await tapVisible(tester, find.byKey(const Key('role-travelling-action')));
    await tapVisible(tester, find.byKey(const Key('sign-in-create-account')));
    await tester.enterText(field('register-name'), 'Test Person');
    await tester.enterText(field('register-email'), 'me@example.com');
    await tester.enterText(field('register-mobile'), '9800002222');
    await tester.enterText(
      field('register-password'),
      'long enough passphrase',
    );
    await tester.enterText(
      field('register-confirm-password'),
      'long enough passphrase',
    );
    await tapVisible(tester, find.byKey(const Key('register-continue')));
    expect(find.byType(RegisterReviewScreen), findsOneWidget);

    await systemBack(tester);
    expect(find.byType(RegisterScreen), findsOneWidget);
    expect(find.text('Test Person'), findsOneWidget);
    await systemBack(tester);
    expect(find.byType(SignInScreen), findsOneWidget);
    await systemBack(tester);
    expect(find.byType(RoleChoiceScreen), findsOneWidget);
    await systemBack(tester);
    expect(find.byType(WelcomeScreen), findsOneWidget);
  });

  testWidgets('after registering, Back goes to sign in, not the review', (
    tester,
  ) async {
    await pumpApp(tester, AppRoutePaths.travellerSignIn);
    await tapVisible(tester, find.byKey(const Key('sign-in-create-account')));
    await tester.enterText(field('register-name'), 'Test Person');
    await tester.enterText(field('register-email'), 'me@example.com');
    await tester.enterText(field('register-mobile'), '9800001111');
    await tester.enterText(
      field('register-password'),
      'long enough passphrase',
    );
    await tester.enterText(
      field('register-confirm-password'),
      'long enough passphrase',
    );
    await tapVisible(tester, find.byKey(const Key('register-continue')));
    await tapVisible(tester, find.byKey(const Key('register-create')));
    expect(find.text('Your account is ready'), findsOneWidget);

    await systemBack(tester);
    expect(find.byType(SignInScreen), findsOneWidget);
    expect(find.byType(RegisterReviewScreen), findsNothing);
  });

  testWidgets('recovery and T03 return to sign in with system Back', (
    tester,
  ) async {
    await pumpApp(tester, AppRoutePaths.caretakerSignIn);
    await tapVisible(tester, find.byKey(const Key('sign-in-forgot')));
    expect(find.byType(ForgotPasswordScreen), findsOneWidget);
    await systemBack(tester);
    expect(find.text('Caretaker sign in'), findsOneWidget);

    await signIn(tester);
    expect(find.text('Try your password again'), findsOneWidget);
    await systemBack(tester);
    expect(find.text('Caretaker sign in'), findsOneWidget);
  });

  testWidgets('after a password change, Back goes to sign in', (tester) async {
    await pumpApp(
      tester,
      AppRoutePaths.auth(UserRole.traveller, AuthStep.forgotPassword),
      authService: FakeAuthService(),
    );
    await tester.enterText(field('reset-identifier'), 'me@example.com');
    await tapVisible(tester, find.byKey(const Key('reset-send')));
    await tester.enterText(field('reset-code'), '123456');
    await tapVisible(tester, find.byKey(const Key('reset-code-continue')));
    await tester.enterText(field('new-password'), 'a new secure password');
    await tester.enterText(
      field('confirm-new-password'),
      'a new secure password',
    );
    await tapVisible(tester, find.byKey(const Key('new-password-continue')));
    expect(find.text('Password changed'), findsOneWidget);

    await systemBack(tester);
    expect(find.text('Traveller sign in'), findsOneWidget);
  });

  for (final role in UserRole.values) {
    testWidgets('${role.name}: sign in, guarded home, Back stays, sign out', (
      tester,
    ) async {
      await pumpApp(
        tester,
        AppRoutePaths.auth(role, AuthStep.signIn),
        authService: FakeAuthService()
          ..signInResult = SignInSuccess(
            SignedInAccount(id: 'test-${role.name}', role: role, name: ''),
          ),
      );
      await signIn(tester);
      expect(path(tester), AppRoutePaths.home(role));
      // Travellers reach D01; caretakers reach C06.
      final home = role == UserRole.traveller
          ? find.byType(TravellerHomeScreen)
          : find.byType(CaretakerDashboardScreen);
      expect(home, findsOneWidget);

      // Back from the home cannot reopen sign in (Android closes the app).
      await systemBack(tester);
      expect(home, findsOneWidget);

      // Signed in: account screens and the other role's home lead home.
      final other = UserRole.values.firstWhere((r) => r != role);
      for (final location in [
        AppRoutePaths.root,
        AppRoutePaths.welcome,
        AppRoutePaths.roleChoice,
        AppRoutePaths.auth(role, AuthStep.register),
        AppRoutePaths.auth(other, AuthStep.signIn),
        AppRoutePaths.home(other),
      ]) {
        go(tester, location);
        await tester.pumpAndSettle();
        expect(path(tester), AppRoutePaths.home(role), reason: location);
      }

      // Both roles sign out from their profile (FD32).
      await tapVisible(tester, find.byKey(const Key('open-profile')));
      await tapVisible(tester, find.byKey(const Key('sign-out')));
      await tapVisible(tester, find.byKey(const Key('confirm-sign-out')));
      expect(path(tester), AppRoutePaths.auth(role, AuthStep.signIn));

      go(tester, AppRoutePaths.home(role));
      await tester.pumpAndSettle();
      expect(path(tester), AppRoutePaths.auth(role, AuthStep.signIn));
    });
  }

  testWidgets('homes need a session; stale result links go to sign in', (
    tester,
  ) async {
    await pumpApp(tester, AppRoutePaths.home(UserRole.traveller));
    expect(path(tester), AppRoutePaths.travellerSignIn);

    for (final step in [
      AuthStep.signInFailed,
      AuthStep.registered,
      AuthStep.passwordChanged,
    ]) {
      go(tester, AppRoutePaths.auth(UserRole.caretaker, step));
      await tester.pumpAndSettle();
      expect(path(tester), AppRoutePaths.caretakerSignIn, reason: step.name);
    }
    go(tester, '/auth/visitor/sign-in');
    await tester.pumpAndSettle();
    expect(path(tester), AppRoutePaths.roleChoice);
  });

  testWidgets('unknown links show Page unavailable with a way home', (
    tester,
  ) async {
    await pumpApp(tester, '/no-such-page');
    expect(find.byType(PageNotFoundScreen), findsOneWidget);
    await tapVisible(tester, find.byKey(const Key('page-not-found-home')));
    expect(find.byType(WelcomeScreen), findsOneWidget);
  });

  testWidgets('double taps send each form only once', (tester) async {
    final auth = FakeAuthService();
    await pumpApp(tester, AppRoutePaths.travellerSignIn, authService: auth);
    await tester.enterText(field('sign-in-identifier'), 'me@example.com');
    await tester.enterText(field('sign-in-password'), 'any password');
    final submit = find.byKey(const Key('sign-in-submit'));
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(auth.calls.where((c) => c.startsWith('signIn')).length, 1);
    // One T03 screen, not two: a single Back returns to sign in.
    await systemBack(tester);
    expect(find.byType(SignInScreen), findsOneWidget);

    go(tester, AppRoutePaths.auth(UserRole.traveller, AuthStep.register));
    await tester.pumpAndSettle();
    await tester.enterText(field('register-name'), 'Test Person');
    await tester.enterText(field('register-email'), 'me@example.com');
    await tester.enterText(field('register-mobile'), '9800002222');
    await tester.enterText(
      field('register-password'),
      'long enough passphrase',
    );
    await tester.enterText(
      field('register-confirm-password'),
      'long enough passphrase',
    );
    final next = find.byKey(const Key('register-continue'));
    // The longer form builds its buttons only once scrolled near them.
    await tester.scrollUntilVisible(
      next,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(next);
    await tester.pumpAndSettle();
    await tester.tap(next);
    await tester.tap(next);
    await tester.pumpAndSettle();
    expect(find.byType(RegisterReviewScreen), findsOneWidget);
    await systemBack(tester);
    expect(find.byType(RegisterScreen), findsOneWidget);

    await tapVisible(tester, next);
    final create = find.byKey(const Key('register-create'));
    await tester.ensureVisible(create);
    await tester.pumpAndSettle();
    await tester.tap(create);
    await tester.tap(create);
    await tester.pumpAndSettle();
    expect(auth.calls.where((c) => c.startsWith('register')).length, 1);
  });

  testWidgets('every account route opens without errors', (tester) async {
    await pumpApp(tester, AppRoutePaths.welcome);
    for (final role in UserRole.values) {
      for (final step in AuthStep.values) {
        go(tester, AppRoutePaths.auth(role, step));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: step.name);
        expect(find.byType(PageNotFoundScreen), findsNothing);
        expect(path(tester), startsWith('/auth/${role.name}/'));
      }
    }
  });

  test('user-facing strings have no demo controls or fixed codes', () {
    for (final language in ['en', 'ne']) {
      final arb = jsonDecode(
        File('lib/l10n/app_$language.arb').readAsStringSync(),
      ) as Map<String, dynamic>;
      for (final entry in arb.entries) {
        // Gallery strings are debug-only sample labels (FD19).
        if (entry.key.startsWith('@') || entry.key.startsWith('gallery')) {
          continue;
        }
        final value = (entry.value as String).toLowerCase();
        for (final banned in ['2468', 'demo', 'sample', 'caregiver', 'नमूना']) {
          expect(value, isNot(contains(banned)), reason: entry.key);
        }
      }
    }
  });
}
