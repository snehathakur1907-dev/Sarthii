import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarthi/mock/mock_auth_service.dart';
import 'package:sarthi/models/user_role.dart';
import 'package:sarthi/routes/app_route_names.dart';
import 'package:sarthi/screens/authentication/register/register_screen.dart';
import 'package:sarthi/screens/authentication/sign_in/sign_in_screen.dart';
import 'package:sarthi/screens/traveller/home/traveller_home_screen.dart';
import 'package:sarthi/services/auth_service.dart';

import '../helpers/fake_auth_service.dart';
import '../helpers/pump_app.dart';
import '../helpers/pump_sarthi.dart';

Finder field(String key) =>
    find.descendant(of: find.byKey(Key(key)), matching: find.byType(TextField));

Future<void> fillRegistration(
  WidgetTester tester, {
  String name = 'Test Person',
  String email = 'test@example.com',
  String mobile = '9800005678',
  String password = 'long enough passphrase',
  String? confirm,
}) async {
  await tester.enterText(field('register-name'), name);
  await tester.enterText(field('register-email'), email);
  await tester.enterText(field('register-mobile'), mobile);
  await tester.enterText(field('register-password'), password);
  await tester.enterText(
    field('register-confirm-password'),
    confirm ?? password,
  );
}

void main() {
  testWidgets('Create account on T01 and C01 opens the matching form', (
    tester,
  ) async {
    await pumpApp(tester, AppRoutePaths.travellerSignIn);
    await tapVisible(tester, find.byKey(const Key('sign-in-create-account')));
    expect(find.text('Create your account'), findsOneWidget);
    await tapVisible(tester, find.byKey(const Key('register-back')));
    expect(find.byType(SignInScreen), findsOneWidget);
  });

  testWidgets('C02 uses the Caretaker title and temporary icon', (
    tester,
  ) async {
    await pumpApp(
      tester,
      AppRoutePaths.auth(UserRole.caretaker, AuthStep.register),
    );
    expect(find.text('Caretaker account'), findsOneWidget);
    expect(find.textContaining('Caregiver'), findsNothing);
    await expectAccessibleGuidelines(tester);
  });

  testWidgets('missing and short details show friendly messages', (
    tester,
  ) async {
    await pumpApp(
      tester,
      AppRoutePaths.auth(UserRole.traveller, AuthStep.register),
    );
    await tapVisible(tester, find.byKey(const Key('register-continue')));
    expect(find.text('Please enter your name.'), findsOneWidget);
    expect(find.text('Please enter your email.'), findsOneWidget);
    expect(find.text('Please enter your mobile number.'), findsOneWidget);
    expect(find.text('Please enter your password.'), findsOneWidget);

    await fillRegistration(tester, password: 'short');
    await tapVisible(tester, find.byKey(const Key('register-continue')));
    expect(find.text('Please use at least 8 characters.'), findsOneWidget);
    expect(find.byType(RegisterScreen), findsOneWidget);

    // An email in the mobile field and a different second password.
    await fillRegistration(
      tester,
      mobile: 'me@example.com',
      password: 'eight ch',
      confirm: 'eight cx',
    );
    await tapVisible(tester, find.byKey(const Key('register-continue')));
    expect(find.text('Please check your mobile number.'), findsOneWidget);
    expect(find.text('The two passwords are not the same.'), findsOneWidget);
    expect(find.byType(RegisterScreen), findsOneWidget);
  });

  testWidgets('Caretaker registration rejects unallocated Nepal prefixes', (
    tester,
  ) async {
    await pumpApp(
      tester,
      AppRoutePaths.auth(UserRole.caretaker, AuthStep.register),
    );
    await fillRegistration(tester, mobile: '9898000000');
    await tapVisible(tester, find.byKey(const Key('register-continue')));
    expect(find.text('Please check your mobile number.'), findsOneWidget);
    expect(find.text('Check your details'), findsNothing);

    await tester.enterText(field('register-mobile'), '9800000000');
    await tapVisible(tester, find.byKey(const Key('register-continue')));
    expect(find.text('Check your details'), findsOneWidget);
  });

  testWidgets('register, review, edit, create, then sign in with the mock', (
    tester,
  ) async {
    // Default app service: the in-memory MockAuthService.
    await pumpApp(tester, AppRoutePaths.travellerSignIn);
    await tapVisible(tester, find.byKey(const Key('sign-in-create-account')));
    await fillRegistration(tester);
    await tapVisible(tester, find.byKey(const Key('register-continue')));

    expect(find.text('Check your details'), findsOneWidget);
    expect(find.text('Name: Test Person'), findsOneWidget);
    expect(find.text('Email: test@example.com'), findsOneWidget);
    expect(find.text('Mobile: 98••••5678'), findsOneWidget);
    expect(find.text('Password: ••••••••'), findsOneWidget);
    expect(find.textContaining('long enough passphrase'), findsNothing);

    await tapVisible(tester, find.byKey(const Key('register-edit')));
    expect(find.byType(RegisterScreen), findsOneWidget);
    expect(find.text('Test Person'), findsOneWidget);
    await tapVisible(tester, find.byKey(const Key('register-continue')));

    await tapVisible(tester, find.byKey(const Key('register-create')));
    expect(find.text('Your account is ready'), findsOneWidget);

    await tapVisible(tester, find.byKey(const Key('registered-sign-in')));
    expect(find.text('Traveller sign in'), findsOneWidget);
    await tester.enterText(field('sign-in-identifier'), '980-000-5678');
    await tester.enterText(field('sign-in-password'), 'long enough passphrase');
    await tapVisible(tester, find.byKey(const Key('sign-in-submit')));
    // D01 greets the traveller by the name given at registration.
    expect(find.byType(TravellerHomeScreen), findsOneWidget);
    expect(find.text('Hello, Test Person.'), findsOneWidget);
  });

  testWidgets('an existing email or mobile shows the duplicate message', (
    tester,
  ) async {
    final auth = MockAuthService(
      accounts: const [
        MockAccount(
          role: UserRole.caretaker,
          identifier: 'carer@example.com',
          password: 'whatever1',
        ),
      ],
    );
    await pumpApp(
      tester,
      AppRoutePaths.auth(UserRole.caretaker, AuthStep.register),
      authService: auth,
    );
    await fillRegistration(tester, email: 'CARER@example.com');
    await tapVisible(tester, find.byKey(const Key('register-continue')));
    await tapVisible(tester, find.byKey(const Key('register-create')));
    expect(
      find.text(
        'An account with this email or mobile number already exists. '
        'Try signing in.',
      ),
      findsOneWidget,
    );
    expect(find.text('Email: CARER@example.com'), findsOneWidget);
  });

  testWidgets('registration unavailable is shown calmly in Nepali', (
    tester,
  ) async {
    await pumpApp(
      tester,
      AppRoutePaths.auth(UserRole.traveller, AuthStep.register),
      language: 'ne',
      authService: FakeAuthService()
        ..registerResult = const RegisterUnavailable(),
    );
    expect(find.text('आफ्नो खाता बनाउनुहोस्'), findsOneWidget);
    await fillRegistration(tester);
    await tapVisible(tester, find.byKey(const Key('register-continue')));
    await tapVisible(tester, find.byKey(const Key('register-create')));
    expect(
      find.text('अहिले खाता बन्न सकेन। कृपया पछि फेरि प्रयास गर्नुहोस्।'),
      findsOneWidget,
    );
  });

  testWidgets(
    'backend field rejection is distinct from an unavailable service',
    (tester) async {
      await pumpApp(
        tester,
        AppRoutePaths.auth(UserRole.caretaker, AuthStep.register),
        authService: FakeAuthService()
          ..registerResult = const RegisterInvalidDetails(),
      );
      await fillRegistration(tester, mobile: '9800000000');
      await tapVisible(tester, find.byKey(const Key('register-continue')));
      await tapVisible(tester, find.byKey(const Key('register-create')));
      expect(
        find.textContaining('Some details were not accepted.'),
        findsOneWidget,
      );
      expect(
        find.textContaining('could not be created right now'),
        findsNothing,
      );
    },
  );

  testWidgets('review opened without details returns to the form', (
    tester,
  ) async {
    await pumpApp(
      tester,
      AppRoutePaths.auth(UserRole.traveller, AuthStep.registerReview),
    );
    expect(find.byType(RegisterScreen), findsOneWidget);
  });
}
