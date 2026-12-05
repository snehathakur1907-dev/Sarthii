import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarthi/mock/mock_auth_service.dart';
import 'package:sarthi/models/signed_in_account.dart';
import 'package:sarthi/models/user_role.dart';
import 'package:sarthi/routes/app_route_names.dart';
import 'package:sarthi/screens/authentication/sign_in/sign_in_screen.dart';
import 'package:sarthi/screens/caretaker/dashboard/caretaker_dashboard_screen.dart';
import 'package:sarthi/screens/authentication/sign_in_failed/sign_in_failed_screen.dart';
import 'package:sarthi/services/auth_service.dart';

import '../helpers/fake_auth_service.dart';
import '../helpers/pump_app.dart';
import '../helpers/pump_sarthi.dart';

class _RetryAuthService extends FakeAuthService {
  int attempts = 0;

  @override
  Future<SignInResult> signIn({
    required UserRole role,
    required String identifier,
    required String password,
  }) async {
    attempts++;
    if (password != 'correct pass 123') return const SignInRejected();
    return SignInSuccess(
      SignedInAccount(id: role.name, role: role, name: 'Test Person'),
    );
  }
}

void main() {
  const identifier = Key('sign-in-identifier');
  const password = Key('sign-in-password');
  const submit = Key('sign-in-submit');

  Finder field(Key key) =>
      find.descendant(of: find.byKey(key), matching: find.byType(TextField));

  Future<void> fill(WidgetTester tester, String id, String secret) async {
    await tester.enterText(field(identifier), id);
    await tester.enterText(field(password), secret);
  }

  testWidgets('T01 matches the design layout and masks the password', (
    tester,
  ) async {
    await pumpApp(tester, AppRoutePaths.travellerSignIn);

    expect(find.text('Traveller sign in'), findsOneWidget);
    expect(find.text('Enter your details to continue.'), findsOneWidget);
    expect(find.text('Email or mobile number'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Show password'), findsOneWidget);
    expect(find.text('Login to Sarthi'), findsOneWidget);
    expect(find.text('Forgot password?'), findsOneWidget);
    expect(find.text('Create account'), findsOneWidget);
    expect(find.text('Back to role selection'), findsOneWidget);
    expect(
      tester
          .widget<EditableText>(
            find.descendant(
              of: find.byKey(password),
              matching: find.byType(EditableText),
            ),
          )
          .obscureText,
      true,
    );
    await expectAccessibleGuidelines(tester);
  });

  testWidgets('empty and invalid details show friendly messages', (
    tester,
  ) async {
    await pumpApp(tester, AppRoutePaths.travellerSignIn);

    await tapVisible(tester, find.byKey(submit));
    expect(
      find.text('Please enter your email or mobile number.'),
      findsOneWidget,
    );
    expect(find.text('Please enter your password.'), findsOneWidget);
    expect(find.byIcon(Icons.error_outline), findsNWidgets(2));

    await fill(tester, 'not an email', 'secret');
    await tapVisible(tester, find.byKey(submit));
    expect(
      find.text('Please check your email or mobile number.'),
      findsOneWidget,
    );
    expect(find.text('Please enter your password.'), findsNothing);
  });

  testWidgets('unknown details open the T03 try-again screen', (tester) async {
    await pumpApp(tester, AppRoutePaths.travellerSignIn);
    await fill(tester, 'traveller@example.com', 'wrong');
    await tapVisible(tester, find.byKey(submit));

    expect(find.byType(SignInFailedScreen), findsOneWidget);
    expect(find.text('Try your password again'), findsOneWidget);
    expect(find.byType(CaretakerDashboardScreen), findsNothing);
  });

  for (final role in UserRole.values) {
    testWidgets('${role.name} can submit again after a rejected password', (
      tester,
    ) async {
      final auth = _RetryAuthService();
      await pumpApp(
        tester,
        AppRoutePaths.auth(role, AuthStep.signIn),
        authService: auth,
      );
      await fill(tester, 'person@example.com', 'wrong pass');
      await tapVisible(tester, find.byKey(submit));
      expect(find.byType(SignInFailedScreen), findsOneWidget);

      await tapVisible(tester, find.byKey(const Key('sign-in-failed-retry')));
      expect(
        tester.widget<TextField>(field(identifier)).controller?.text,
        'person@example.com',
      );
      expect(
        tester.widget<TextField>(field(password)).controller?.text,
        isEmpty,
      );

      await tester.enterText(field(password), 'correct pass 123');
      await tapVisible(tester, find.byKey(submit));

      expect(auth.attempts, 2);
      expect(find.byType(SignInFailedScreen), findsNothing);
      expect(find.byType(SignInScreen), findsNothing);
    });
  }

  MockAuthService caretakerAccount() => MockAuthService(
    accounts: const [
      MockAccount(
        role: UserRole.caretaker,
        identifier: '98 0000 0000',
        password: 'pass word',
      ),
    ],
  );

  testWidgets('a caretaker account cannot sign in as a traveller', (
    tester,
  ) async {
    await pumpApp(
      tester,
      AppRoutePaths.travellerSignIn,
      authService: caretakerAccount(),
    );
    await fill(tester, '9800000000', 'pass word');
    await tapVisible(tester, find.byKey(submit));
    expect(find.byType(SignInFailedScreen), findsOneWidget);
  });

  testWidgets('a matching session account signs in', (tester) async {
    await pumpApp(
      tester,
      AppRoutePaths.caretakerSignIn,
      authService: caretakerAccount(),
    );
    await fill(tester, '98-0000-0000', 'pass word');
    await tapVisible(tester, find.byKey(submit));
    // C06 with no linked traveller says so instead of inventing one.
    expect(find.byType(CaretakerDashboardScreen), findsOneWidget);
    expect(find.byKey(const Key('no-linked-travellers')), findsOneWidget);
  });

  testWidgets('service unavailable shows a calm retry message', (tester) async {
    await pumpApp(
      tester,
      AppRoutePaths.caretakerSignIn,
      authService: FakeAuthService()..signInResult = const SignInUnavailable(),
      language: 'ne',
    );
    await fill(tester, 'carer@example.com', 'secret');
    await tapVisible(tester, find.byKey(submit));
    expect(
      find.text('अहिले साइन इन भइरहेको छैन। कृपया पछि फेरि प्रयास गर्नुहोस्।'),
      findsOneWidget,
    );
  });
}
