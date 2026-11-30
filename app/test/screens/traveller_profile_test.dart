import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sarthi/services/account_link_service.dart';
import 'package:sarthi/mock/mock_account_link_service.dart';
import 'package:sarthi/models/linked_caretaker.dart';
import 'package:sarthi/models/signed_in_account.dart';
import 'package:sarthi/models/user_role.dart';
import 'package:sarthi/routes/app_route_names.dart';
import 'package:sarthi/models/account_link.dart';
import 'package:sarthi/screens/authentication/sign_in/sign_in_screen.dart';
import 'package:sarthi/screens/traveller/link_code/link_code_screen.dart';
import 'package:sarthi/screens/traveller/home/traveller_home_screen.dart';
import 'package:sarthi/screens/traveller/profile/traveller_profile_screen.dart';
import 'package:sarthi/services/auth_service.dart';
import 'package:sarthi/services/caretaker_link_service.dart';
import 'package:sarthi/widgets/brand_header.dart';

import '../helpers/fake_auth_service.dart';
import '../helpers/pump_app.dart';
import '../helpers/pump_sarthi.dart';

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

const secret = 'secret pass 123';

Future<void> signInAs(
  WidgetTester tester, {
  String id = 't1',
  String name = 'Test Person',
  String identifier = 'me@example.com',
  UserRole role = UserRole.traveller,
  AccountLinkService? links,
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
    accountLinkService: links,
    authService: FakeAuthService()
      ..signInResult = SignInSuccess(
        SignedInAccount(id: id, role: role, name: name, identifier: identifier),
      ),
  );
  await tester.enterText(field('sign-in-identifier'), identifier);
  await tester.enterText(field('sign-in-password'), secret);
  await tapVisible(tester, find.byKey(const Key('sign-in-submit')));
}

class _FlakyLinks extends Fake implements AccountLinkService {
  int calls = 0;

  @override
  Future<List<LinkedCaretaker>> linkedCaretakers(String travellerId) async {
    calls++;
    if (calls == 1) throw const LinksUnavailableException();
    return const [];
  }

  @override
  Future<List<AccountLink>> pendingForTraveller(String travellerId) async =>
      const [];
}

void main() {
  testWidgets('D01 header keeps the language pill and adds the profile', (
    tester,
  ) async {
    await signInAs(tester);
    final profile = find.byKey(const Key('open-profile'));
    final pill = find.byKey(const Key('language-pill'));
    expect(profile, findsOneWidget);
    expect(pill, findsOneWidget);
    // One header row on the Figma frame, profile after the pill.
    expect(
      tester.getRect(profile).center.dy,
      closeTo(tester.getRect(pill).center.dy, 1),
    );
    expect(
      tester.getRect(profile).left,
      greaterThan(tester.getRect(pill).right),
    );
    expect(tester.getSize(profile), const Size.square(56));
    expect(
      tester.getSemantics(profile),
      isSemantics(label: 'My profile', isButton: true),
    );
    // The profile entry is not on other screens' headers.
    expect(
      find.descendant(of: find.byType(BrandHeader), matching: profile),
      findsOneWidget,
    );
    await expectAccessibleGuidelines(tester);
  });

  for (final language in ['en', 'ne']) {
    testWidgets('$language header and profile fit at 320 dp and 2x text', (
      tester,
    ) async {
      await signInAs(
        tester,
        language: language,
        size: narrowPhone,
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
      final profile = tester.getRect(find.byKey(const Key('open-profile')));
      final pill = tester.getRect(find.byKey(const Key('language-pill')));
      final logo = tester.getRect(find.byType(Image).first);
      // Pill and profile share a second line below the logo; both whole.
      expect(pill.top, greaterThan(logo.bottom));
      expect(profile.center.dy, closeTo(pill.center.dy, 1));
      expect(profile.right, lessThanOrEqualTo(narrowPhone.width));

      await tapVisible(tester, find.byKey(const Key('open-profile')));
      expect(find.byType(TravellerProfileScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      final last = find.byKey(const Key('profile-home'));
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

  testWidgets('profile shows the account, never the password', (tester) async {
    await signInAs(tester);
    await tapVisible(tester, find.byKey(const Key('open-profile')));

    expect(find.text('My profile'), findsOneWidget);
    expect(find.text('Test Person • Traveller'), findsOneWidget);
    expect(find.text('Email: me@example.com'), findsOneWidget);
    expect(find.textContaining(secret), findsNothing);
    expect(find.textContaining('t1'), findsNothing);
    // HELP stays available on the profile (FD32).
    expect(find.byKey(const Key('help-button')), findsOneWidget);
    await expectAccessibleGuidelines(tester);
  });

  testWidgets('a mobile number is partly hidden; no name shows the role', (
    tester,
  ) async {
    await signInAs(tester, name: '', identifier: '9800001234');
    await tapVisible(tester, find.byKey(const Key('open-profile')));
    expect(find.text('Traveller'), findsOneWidget);
    expect(find.text('Mobile: 98••••1234'), findsOneWidget);
    expect(find.textContaining('9800001234'), findsNothing);
  });

  testWidgets('no linked caretaker is invented', (tester) async {
    await signInAs(tester);
    await tapVisible(tester, find.byKey(const Key('open-profile')));
    expect(find.text('Linked caretakers'), findsOneWidget);
    expect(find.text('No caretakers are linked yet.'), findsOneWidget);
  });

  testWidgets('linked caretakers belong to this traveller only', (
    tester,
  ) async {
    final links = MockAccountLinkService.byTraveller(const {
      't1': [LinkedCaretaker(id: 'c1', name: 'Carer One')],
      't2': [LinkedCaretaker(id: 'c2', name: 'Carer Two')],
    });
    await signInAs(tester, links: links);
    await tapVisible(tester, find.byKey(const Key('open-profile')));
    expect(find.text('Carer One'), findsOneWidget);
    expect(find.text('Linked'), findsOneWidget);
    expect(find.text('Carer Two'), findsNothing);
  });

  testWidgets('a failed caretaker list can be retried', (tester) async {
    final links = _FlakyLinks();
    await signInAs(tester, links: links);
    await tapVisible(tester, find.byKey(const Key('open-profile')));
    expect(find.byKey(const Key('links-load-failed')), findsOneWidget);
    await tapVisible(tester, find.byKey(const Key('links-retry')));
    expect(find.byKey(const Key('no-linked-caretakers')), findsOneWidget);
    expect(links.calls, 2);
  });

  testWidgets('profile actions: link opens L03, settings opens E01', (
    tester,
  ) async {
    await signInAs(tester);
    await tapVisible(tester, find.byKey(const Key('open-profile')));

    // Link a caretaker opens L03 with a new code (3F).
    await tapVisible(tester, find.byKey(const Key('link-caretaker')));
    expect(find.byType(LinkCodeScreen), findsOneWidget);
    expect(find.byKey(const Key('link-code')), findsOneWidget);
    await systemBack(tester);

    await tapVisible(tester, find.byKey(const Key('profile-settings')));
    expect(find.text('Your settings'), findsOneWidget);
    await tapVisible(tester, find.byKey(const Key('settings-back')));

    await tapVisible(tester, find.byKey(const Key('profile-home')));
    expect(find.byType(TravellerHomeScreen), findsOneWidget);

    await tapVisible(tester, find.byKey(const Key('open-profile')));
    await systemBack(tester);
    expect(find.byType(TravellerHomeScreen), findsOneWidget);
  });

  testWidgets('sign out from the profile ends the session', (tester) async {
    await signInAs(tester);
    await tapVisible(tester, find.byKey(const Key('open-profile')));
    await tapVisible(tester, find.byKey(const Key('sign-out')));
    await tapVisible(tester, find.byKey(const Key('confirm-sign-out')));
    expect(find.byType(SignInScreen), findsOneWidget);
    go(tester, AppRoutePaths.travellerProfile);
    await tester.pumpAndSettle();
    expect(path(tester), AppRoutePaths.travellerSignIn);
  });

  testWidgets('a caretaker cannot open the traveller profile', (tester) async {
    await signInAs(tester, id: 'c1', role: UserRole.caretaker);
    go(tester, AppRoutePaths.travellerProfile);
    await tester.pumpAndSettle();
    expect(path(tester), AppRoutePaths.home(UserRole.caretaker));
  });

  testWidgets('Nepali profile text comes from the Nepali strings', (
    tester,
  ) async {
    await signInAs(tester, language: 'ne', identifier: '9800001234');
    await tapVisible(tester, find.byKey(const Key('open-profile')));
    expect(find.text('मेरो प्रोफाइल'), findsOneWidget);
    expect(find.text('Test Person • यात्री'), findsOneWidget);
    expect(find.text('मोबाइल: 98••••1234'), findsOneWidget);
    expect(find.text('जोडिएका हेरचाहकर्ताहरू'), findsOneWidget);
  });

  testWidgets('full traveller workflow from Welcome', (tester) async {
    await pumpApp(
      tester,
      AppRoutePaths.welcome,
      authService: FakeAuthService()
        ..signInResult = const SignInSuccess(
          SignedInAccount(
            id: 't1',
            role: UserRole.traveller,
            name: 'Test Person',
            identifier: 'me@example.com',
          ),
        ),
    );
    await tapVisible(tester, find.byKey(const Key('welcome-start')));
    await tapVisible(tester, find.byKey(const Key('role-travelling-action')));
    await tester.enterText(field('sign-in-identifier'), 'me@example.com');
    await tester.enterText(field('sign-in-password'), secret);
    await tapVisible(tester, find.byKey(const Key('sign-in-submit')));
    expect(find.text('Hello, Test Person.'), findsOneWidget);

    await tapVisible(tester, find.byKey(const ValueKey('place-t1-home')));
    expect(find.text('Going to Home'), findsOneWidget);
    await systemBack(tester);
    await tapVisible(tester, find.byKey(const Key('new-place-card')));
    await tapVisible(tester, find.byKey(const Key('ask-caretaker-place')));
    expect(find.text('No caretaker linked'), findsOneWidget);
    await systemBack(tester);
    await systemBack(tester);
    await tapVisible(tester, find.byKey(const Key('recent-trips')));
    expect(find.byKey(const Key('no-trips')), findsOneWidget);
    await systemBack(tester);
    await tapVisible(tester, find.byKey(const Key('open-profile')));
    await tapVisible(tester, find.byKey(const Key('sign-out')));
    await tapVisible(tester, find.byKey(const Key('confirm-sign-out')));
    expect(find.byType(SignInScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
