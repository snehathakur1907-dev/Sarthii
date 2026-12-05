import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarthi/models/user_role.dart';
import 'package:sarthi/routes/app_route_names.dart';
import 'package:sarthi/screens/authentication/forgot_password/forgot_password_screen.dart';
import 'package:sarthi/screens/authentication/new_password/new_password_screen.dart';
import 'package:sarthi/screens/authentication/reset_code/reset_code_screen.dart';
import 'package:sarthi/screens/authentication/sign_in/sign_in_screen.dart';
import 'package:sarthi/services/auth_service.dart';

import '../helpers/fake_auth_service.dart';
import '../helpers/pump_app.dart';
import '../helpers/pump_sarthi.dart';

Finder field(String key) =>
    find.descendant(of: find.byKey(Key(key)), matching: find.byType(TextField));

void main() {
  final forgot = AppRoutePaths.auth(
    UserRole.traveller,
    AuthStep.forgotPassword,
  );

  testWidgets('Forgot password? on T01 opens T06; Back returns', (
    tester,
  ) async {
    await pumpApp(tester, AppRoutePaths.travellerSignIn);
    await tapVisible(tester, find.byKey(const Key('sign-in-forgot')));
    expect(find.text('Reset your password'), findsOneWidget);
    await tapVisible(tester, find.byKey(const Key('reset-back')));
    expect(find.byType(SignInScreen), findsOneWidget);
  });

  testWidgets('the mock never claims a code was sent', (tester) async {
    await pumpApp(tester, forgot);
    await tapVisible(tester, find.byKey(const Key('reset-send')));
    expect(find.text('Please enter your email.'), findsOneWidget);

    await tester.enterText(field('reset-identifier'), 'me@example.com');
    await tapVisible(tester, find.byKey(const Key('reset-send')));
    expect(
      find.text(
        'Password reset is not available right now. No code was sent. '
        'Please try again later.',
      ),
      findsOneWidget,
    );
    expect(find.byType(ResetCodeScreen), findsNothing);
    await expectAccessibleGuidelines(tester);
  });

  testWidgets('cooldown is explained instead of reported unavailable', (
    tester,
  ) async {
    final auth = FakeAuthService()
      ..requestResults = [const ResetRateLimited(Duration(seconds: 45))];
    await pumpApp(tester, forgot, authService: auth);
    await tester.enterText(field('reset-identifier'), 'me@example.com');
    await tapVisible(tester, find.byKey(const Key('reset-send')));

    expect(
      find.text('Please wait before asking for another code.'),
      findsOneWidget,
    );
    expect(find.textContaining('No code was sent.'), findsNothing);
  });

  testWidgets('accepted request: code, resend, new password, confirmation', (
    tester,
  ) async {
    final auth = FakeAuthService()
      ..verifyResults = [
        const ResetInvalidCode(),
        const ResetVerified('test-reset-authorization'),
      ];
    await pumpApp(tester, forgot, authService: auth);

    await tester.enterText(field('reset-identifier'), 'me@example.com');
    await tapVisible(tester, find.byKey(const Key('reset-send')));
    expect(find.text('Check your email'), findsOneWidget);

    await tapVisible(tester, find.byKey(const Key('reset-code-continue')));
    expect(find.text('Please enter the code.'), findsOneWidget);

    await tester.enterText(field('reset-code'), '111111');
    await tapVisible(tester, find.byKey(const Key('reset-code-continue')));
    expect(
      find.text('That code did not match. Please check it and try again.'),
      findsOneWidget,
    );

    await tapVisible(tester, find.byKey(const Key('reset-code-resend')));
    expect(find.text('A new code was requested.'), findsOneWidget);

    await tester.enterText(field('reset-code'), '222222');
    await tapVisible(tester, find.byKey(const Key('reset-code-continue')));
    expect(find.byType(NewPasswordScreen), findsOneWidget);

    await tester.enterText(field('new-password'), 'short');
    await tapVisible(tester, find.byKey(const Key('new-password-continue')));
    expect(find.text('Please use at least 8 characters.'), findsOneWidget);

    await tester.enterText(field('new-password'), 'a new secure password');
    await tester.enterText(
      field('confirm-new-password'),
      'a new secure password',
    );
    await tapVisible(tester, find.byKey(const Key('new-password-continue')));
    expect(find.text('Password changed'), findsOneWidget);
    expect(auth.calls, [
      'request:traveller:me@example.com',
      'verify:me@example.com:111111',
      'resend:traveller:me@example.com',
      'verify:me@example.com:222222',
      'complete:test-reset-authorization:a new secure password',
    ]);

    await tapVisible(tester, find.byKey(const Key('password-changed-sign-in')));
    expect(find.byType(SignInScreen), findsOneWidget);
  });

  testWidgets('email request says email; failed resend is not reported sent', (
    tester,
  ) async {
    final auth = FakeAuthService()
      ..requestResults = [
        const ResetAccepted(cooldownSeconds: 0),
        const ResetUnavailable(),
      ];
    await pumpApp(tester, forgot, authService: auth);
    await tester.enterText(field('reset-identifier'), 'me@example.com');
    await tapVisible(tester, find.byKey(const Key('reset-send')));
    expect(find.text('Check your email'), findsOneWidget);

    await tapVisible(tester, find.byKey(const Key('reset-code-resend')));
    expect(find.text('A new code was requested.'), findsNothing);
    expect(find.textContaining('No code was sent.'), findsOneWidget);
  });

  testWidgets('expired code at the last step is explained', (tester) async {
    final auth = FakeAuthService()
      ..completeResults = [const ResetAuthorizationExpired()];
    await pumpApp(tester, forgot, authService: auth);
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
    expect(find.textContaining('expired or was already used'), findsOneWidget);
    await tapVisible(tester, find.byKey(const Key('new-password-back')));
    expect(find.byType(ResetCodeScreen), findsOneWidget);
  });

  testWidgets('code and new-password steps opened directly restart at T06', (
    tester,
  ) async {
    await pumpApp(
      tester,
      AppRoutePaths.auth(UserRole.caretaker, AuthStep.newPassword),
    );
    expect(find.byType(ForgotPasswordScreen), findsOneWidget);
  });

  testWidgets('T03: Try again clears the password; Forgot opens T06', (
    tester,
  ) async {
    await pumpApp(tester, AppRoutePaths.caretakerSignIn);
    await tester.enterText(field('sign-in-identifier'), 'me@example.com');
    await tester.enterText(field('sign-in-password'), 'wrong pass');
    await tapVisible(tester, find.byKey(const Key('sign-in-submit')));
    expect(find.text('Try your password again'), findsOneWidget);
    expect(
      find.text('That email, mobile number or password did not match.'),
      findsOneWidget,
    );
    await expectAccessibleGuidelines(tester);

    await tapVisible(tester, find.byKey(const Key('sign-in-failed-retry')));
    expect(find.text('Caretaker sign in'), findsOneWidget);
    expect(find.text('me@example.com'), findsOneWidget);
    expect(find.text('wrong pass'), findsNothing);

    await tapVisible(tester, find.byKey(const Key('sign-in-submit')));
    expect(find.text('Please enter your password.'), findsOneWidget);
    await tester.enterText(field('sign-in-password'), 'wrong again');
    await tapVisible(tester, find.byKey(const Key('sign-in-submit')));
    await tapVisible(tester, find.byKey(const Key('sign-in-failed-forgot')));
    expect(find.byType(ForgotPasswordScreen), findsOneWidget);
    await tapVisible(tester, find.byKey(const Key('reset-back')));
    expect(find.text('Caretaker sign in'), findsOneWidget);
  });

  for (final language in ['en', 'ne']) {
    for (final step in [
      AuthStep.register,
      AuthStep.signInFailed,
      AuthStep.registered,
      AuthStep.forgotPassword,
      AuthStep.passwordChanged,
    ]) {
      testWidgets('$language ${step.segment} fits at 320 dp and 2x text', (
        tester,
      ) async {
        await pumpApp(
          tester,
          AppRoutePaths.auth(UserRole.traveller, step),
          language: language,
          size: narrowPhone,
          textScale: 2,
        );
        expect(tester.takeException(), isNull);
        // Scroll to the bottom: every action stays reachable.
        await tester.drag(
          find.byType(Scrollable).first,
          const Offset(0, -5000),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('unavailable reset reads calmly in Nepali', (tester) async {
    await pumpApp(tester, forgot, language: 'ne');
    expect(find.text('आफ्नो पासवर्ड रिसेट गर्नुहोस्'), findsOneWidget);
    await tester.enterText(field('reset-identifier'), 'me@example.com');
    await tapVisible(tester, find.byKey(const Key('reset-send')));
    expect(find.textContaining('कुनै कोड पठाइएको छैन।'), findsOneWidget);
  });
}
