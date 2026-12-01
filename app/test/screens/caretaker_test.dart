import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sarthi/services/account_link_service.dart';
import 'package:sarthi/mock/mock_account_link_service.dart';
import 'package:sarthi/models/linked_traveller.dart';
import 'package:sarthi/models/signed_in_account.dart';
import 'package:sarthi/models/user_role.dart';
import 'package:sarthi/routes/app_route_names.dart';
import 'package:sarthi/screens/authentication/sign_in/sign_in_screen.dart';
import 'package:sarthi/models/account_link.dart';
import 'package:sarthi/screens/caretaker/dashboard/caretaker_dashboard_screen.dart';
import 'package:sarthi/screens/caretaker/enter_code/enter_code_screen.dart';
import 'package:sarthi/screens/caretaker/profile/caretaker_profile_screen.dart';
import 'package:sarthi/screens/caretaker/tools/caretaker_tools_screen.dart';
import 'package:sarthi/services/auth_service.dart';
import 'package:sarthi/services/linked_traveller_service.dart';

import '../helpers/fake_auth_service.dart';
import '../helpers/pump_app.dart';
import '../helpers/pump_sarthi.dart';

// Test fixtures only: the app's own mock links no traveller (3F links).
const asha = LinkedTraveller(id: 't-asha', name: 'Asha');
const bina = LinkedTraveller(id: 't-bina', name: 'Bina');
const other = LinkedTraveller(id: 't-other', name: 'Other Person');

MockAccountLinkService fixtures() => MockAccountLinkService.byCaretaker(const {
  'c1': [asha],
  'c2': [asha, bina],
  'c3': [other],
});

const secret = 'secret pass 123';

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

SignInSuccess caretaker(String id, {String identifier = 'care@example.com'}) =>
    SignInSuccess(
      SignedInAccount(
        id: id,
        role: UserRole.caretaker,
        name: 'Care Person',
        identifier: identifier,
      ),
    );

Future<void> signIn(WidgetTester tester, String identifier) async {
  await tester.enterText(field('sign-in-identifier'), identifier);
  await tester.enterText(field('sign-in-password'), secret);
  await tapVisible(tester, find.byKey(const Key('sign-in-submit')));
}

Future<FakeAuthService> signInAs(
  WidgetTester tester, {
  String id = 'c1',
  String identifier = 'care@example.com',
  AccountLinkService? travellers,
  String language = 'en',
  Size size = figmaPhone,
  double textScale = 1,
}) async {
  final auth = FakeAuthService()
    ..signInResult = caretaker(id, identifier: identifier);
  await pumpApp(
    tester,
    AppRoutePaths.caretakerSignIn,
    language: language,
    size: size,
    textScale: textScale,
    authService: auth,
    accountLinkService: travellers ?? fixtures(),
  );
  await signIn(tester, identifier);
  return auth;
}

class _FlakyTravellers extends Fake implements AccountLinkService {
  int calls = 0;

  @override
  Future<List<LinkedTraveller>> linkedTravellers(String caretakerId) async {
    calls++;
    if (calls == 1) throw const TravellersUnavailableException();
    return const [asha];
  }

  @override
  Future<List<AccountLink>> requestsFromCaretaker(String caretakerId) async =>
      const [];
}

class _SlowTravellers extends Fake implements AccountLinkService {
  final completer = Completer<List<LinkedTraveller>>();

  @override
  Future<List<LinkedTraveller>> linkedTravellers(String caretakerId) =>
      completer.future;
}

void main() {
  group('C06 dashboard', () {
    testWidgets('no linked traveller is invented', (tester) async {
      await signInAs(tester, travellers: MockAccountLinkService());
      expect(find.byType(CaretakerDashboardScreen), findsOneWidget);
      expect(find.text('Your travellers'), findsOneWidget);
      expect(find.byKey(const Key('no-linked-travellers')), findsOneWidget);
      // No journey controls without a traveller.
      expect(find.byKey(const Key('view-progress')), findsNothing);
      expect(find.byKey(const Key('more')), findsNothing);

      // Link a traveller opens L04 (3F).
      await tapVisible(tester, find.byKey(const Key('link-traveller')));
      expect(find.byType(EnterCodeScreen), findsOneWidget);
      await tapVisible(tester, find.byKey(const Key('enter-code-back')));
      expect(find.byType(CaretakerDashboardScreen), findsOneWidget);
      await expectAccessibleGuidelines(tester);
    });

    testWidgets('one linked traveller is shown without live data', (
      tester,
    ) async {
      await signInAs(tester);
      expect(find.text('Asha’s journey'), findsOneWidget);
      // The default journey and alert mocks are empty (3G/3H).
      expect(find.byKey(const Key('not-on-journey')), findsOneWidget);
      expect(find.byKey(const Key('new-alert')), findsNothing);
      // Nothing from Figma's sample journey or alert count.
      expect(find.textContaining('microbus'), findsNothing);
      expect(find.textContaining('1 new'), findsNothing);
      expect(find.byKey(const Key('change-traveller')), findsNothing);
      expect(find.byKey(const Key('help-button')), findsOneWidget);
      expect(find.byKey(const Key('language-pill')), findsOneWidget);
      expect(find.byKey(const Key('open-profile')), findsOneWidget);
      await expectAccessibleGuidelines(tester);
    });

    testWidgets('journey entry points open C08 and the alert list', (
      tester,
    ) async {
      await signInAs(tester);
      for (final (key, title) in [
        ('view-progress', 'Journey progress'),
        ('alerts', 'Alerts'),
      ]) {
        await tapVisible(tester, find.byKey(Key(key)));
        expect(find.text(title), findsOneWidget, reason: key);
        await systemBack(tester);
        expect(find.byType(CaretakerDashboardScreen), findsOneWidget);
      }
    });

    testWidgets('several travellers: choose, then change', (tester) async {
      await signInAs(tester, id: 'c2');
      expect(find.text('Choose a traveller'), findsOneWidget);
      expect(find.text('Asha'), findsOneWidget);
      expect(find.text('Bina'), findsOneWidget);
      expect(find.byKey(const Key('view-progress')), findsNothing);

      await tapVisible(tester, find.byKey(const ValueKey('traveller-t-bina')));
      expect(find.text('Bina’s journey'), findsOneWidget);

      // The choice holds across screens.
      await tapVisible(tester, find.byKey(const Key('more')));
      expect(find.text('For Bina'), findsOneWidget);
      await tapVisible(tester, find.byKey(const Key('tools-back')));
      expect(find.text('Bina’s journey'), findsOneWidget);

      await tapVisible(tester, find.byKey(const Key('change-traveller')));
      expect(find.text('Choose a traveller'), findsOneWidget);
      await tapVisible(tester, find.byKey(const ValueKey('traveller-t-asha')));
      expect(find.text('Asha’s journey'), findsOneWidget);
    });

    testWidgets('a failed list can be retried', (tester) async {
      final travellers = _FlakyTravellers();
      await signInAs(tester, travellers: travellers);
      expect(find.byKey(const Key('travellers-load-failed')), findsOneWidget);
      await tapVisible(tester, find.byKey(const Key('travellers-retry')));
      expect(find.text('Asha’s journey'), findsOneWidget);
      // The journey and alert services also check the link (3E.3).
      expect(travellers.calls, greaterThanOrEqualTo(2));
    });

    testWidgets('loading is announced until the list arrives', (tester) async {
      final travellers = _SlowTravellers();
      await signInAs(tester, travellers: travellers);
      expect(find.text('Loading…'), findsOneWidget);
      expect(find.byKey(const Key('view-progress')), findsNothing);
      travellers.completer.complete(const [asha]);
      await tester.pumpAndSettle();
      expect(find.text('Asha’s journey'), findsOneWidget);
    });
  });

  group('C07 tools', () {
    testWidgets('menu rows for the chosen traveller open their screens', (
      tester,
    ) async {
      await signInAs(tester);
      await tapVisible(tester, find.byKey(const Key('more')));
      expect(find.byType(CaretakerToolsScreen), findsOneWidget);
      expect(find.text('Caretaker tools'), findsOneWidget);
      expect(find.textContaining('Caregiver'), findsNothing);
      expect(find.text('Call Asha'), findsOneWidget);

      for (final (key, message) in [
        ('tool-call', 'has no phone number in Sarthi'),
        ('tool-settings', 'Caretaker settings'),
      ]) {
        await tapVisible(tester, find.byKey(Key(key)));
        expect(find.textContaining(message), findsOneWidget, reason: key);
        await systemBack(tester);
        expect(find.byType(CaretakerToolsScreen), findsOneWidget);
      }
      await expectAccessibleGuidelines(tester);
    });

    testWidgets('tools need a chosen traveller', (tester) async {
      await signInAs(tester, id: 'c2');
      go(tester, AppRoutePaths.caretakerTools);
      await tester.pumpAndSettle();
      expect(path(tester), AppRoutePaths.home(UserRole.caretaker));
      expect(find.text('Choose a traveller'), findsOneWidget);
    });
  });

  group('L02 profile', () {
    testWidgets('shows the account, never the password or id', (tester) async {
      await signInAs(tester, id: 'c2');
      await tapVisible(tester, find.byKey(const Key('open-profile')));
      expect(find.byType(CaretakerProfileScreen), findsOneWidget);
      expect(find.text('My profile'), findsOneWidget);
      expect(find.text('Care Person • Caretaker'), findsOneWidget);
      expect(find.text('Email: care@example.com'), findsOneWidget);
      expect(find.textContaining(secret), findsNothing);
      expect(find.textContaining('c2'), findsNothing);
      expect(find.text('Linked travellers'), findsOneWidget);
      expect(find.byKey(const Key('help-button')), findsOneWidget);
      await expectAccessibleGuidelines(tester);
    });

    testWidgets('a mobile number is partly hidden', (tester) async {
      await signInAs(tester, identifier: '9800005678');
      await tapVisible(tester, find.byKey(const Key('open-profile')));
      expect(find.text('Mobile: 98••••5678'), findsOneWidget);
      expect(find.textContaining('9800005678'), findsNothing);
    });

    testWidgets('choosing a traveller returns to their journey', (
      tester,
    ) async {
      await signInAs(tester, id: 'c2');
      await tapVisible(tester, find.byKey(const ValueKey('traveller-t-asha')));
      await tapVisible(tester, find.byKey(const Key('open-profile')));
      expect(find.text('Supporting now • Linked'), findsOneWidget);
      expect(find.text('Linked'), findsOneWidget);

      // L02 rows open L08; Support chooses the traveller (FD37).
      await tapVisible(tester, find.byKey(const ValueKey('linked-t-bina')));
      expect(find.text('Bina’s account'), findsOneWidget);
      await tapVisible(tester, find.byKey(const Key('connected-support')));
      expect(find.byType(CaretakerDashboardScreen), findsOneWidget);
      expect(find.text('Bina’s journey'), findsOneWidget);
    });

    testWidgets('empty and failed lists', (tester) async {
      await signInAs(tester, travellers: MockAccountLinkService());
      await tapVisible(tester, find.byKey(const Key('open-profile')));
      expect(find.byKey(const Key('no-linked-travellers')), findsOneWidget);
    });

    testWidgets('a failed profile list can be retried', (tester) async {
      final travellers = _FlakyTravellers();
      await signInAs(tester, travellers: travellers);
      await tapVisible(tester, find.byKey(const Key('travellers-retry')));
      await tapVisible(tester, find.byKey(const Key('open-profile')));
      expect(find.text('Asha'), findsOneWidget);
      expect(travellers.calls, greaterThanOrEqualTo(3));
    });

    testWidgets('actions: link opens L04, settings C19, back, sign out', (
      tester,
    ) async {
      await signInAs(tester);
      await tapVisible(tester, find.byKey(const Key('open-profile')));

      await tapVisible(tester, find.byKey(const Key('link-traveller')));
      expect(find.byType(EnterCodeScreen), findsOneWidget);
      await systemBack(tester);
      await tapVisible(tester, find.byKey(const Key('profile-settings')));
      expect(find.text('Caretaker settings'), findsOneWidget);
      await systemBack(tester);

      await tapVisible(tester, find.byKey(const Key('profile-back')));
      expect(find.text('Asha’s journey'), findsOneWidget);

      await tapVisible(tester, find.byKey(const Key('open-profile')));
      await tapVisible(tester, find.byKey(const Key('sign-out')));
      await tapVisible(tester, find.byKey(const Key('confirm-sign-out')));
      expect(find.byType(SignInScreen), findsOneWidget);
      go(tester, AppRoutePaths.caretakerProfile);
      await tester.pumpAndSettle();
      expect(path(tester), AppRoutePaths.caretakerSignIn);
    });
  });

  group('data scoping', () {
    testWidgets('a caretaker sees only their own linked travellers', (
      tester,
    ) async {
      await signInAs(tester, id: 'c1');
      expect(find.text('Asha’s journey'), findsOneWidget);
      await tapVisible(tester, find.byKey(const Key('open-profile')));
      expect(find.text('Asha'), findsOneWidget);
      expect(find.text('Bina'), findsNothing);
      expect(find.text('Other Person'), findsNothing);
    });

    testWidgets('the choice does not carry over to the next account', (
      tester,
    ) async {
      final auth = await signInAs(tester, id: 'c2');
      await tapVisible(tester, find.byKey(const ValueKey('traveller-t-bina')));
      await tapVisible(tester, find.byKey(const Key('open-profile')));
      await tapVisible(tester, find.byKey(const Key('sign-out')));
      await tapVisible(tester, find.byKey(const Key('confirm-sign-out')));

      auth.signInResult = caretaker('c3');
      await signIn(tester, 'care@example.com');
      expect(find.text('Other Person’s journey'), findsOneWidget);
      expect(find.textContaining('Bina'), findsNothing);
      await tapVisible(tester, find.byKey(const Key('more')));
      expect(find.text('For Other Person'), findsOneWidget);
    });

    testWidgets('a traveller cannot open caretaker screens', (tester) async {
      await pumpApp(
        tester,
        AppRoutePaths.travellerSignIn,
        accountLinkService: fixtures(),
        authService: FakeAuthService()
          ..signInResult = const SignInSuccess(
            SignedInAccount(id: 't-asha', role: UserRole.traveller, name: ''),
          ),
      );
      await signIn(tester, 'me@example.com');
      for (final location in [
        AppRoutePaths.home(UserRole.caretaker),
        AppRoutePaths.caretakerProfile,
        AppRoutePaths.caretakerTools,
        AppRoutePaths.settings(UserRole.caretaker),
        AppRoutePaths.caretakerSms,
        AppRoutePaths.signOut(UserRole.caretaker),
        AppRoutePaths.caretakerCall,
        AppRoutePaths.caretakerJourney,
        AppRoutePaths.caretakerAlerts,
        AppRoutePaths.caretakerHistory,
      ]) {
        go(tester, location);
        await tester.pumpAndSettle();
        expect(
          path(tester),
          AppRoutePaths.home(UserRole.traveller),
          reason: location,
        );
      }
    });

    testWidgets('signed out, caretaker screens lead to sign in', (
      tester,
    ) async {
      await pumpApp(tester, AppRoutePaths.caretakerTools);
      expect(path(tester), AppRoutePaths.caretakerSignIn);
    });

    testWidgets('the old not-ready link is gone', (tester) async {
      await signInAs(tester);
      go(tester, '/caretaker/not-ready/settings');
      await tester.pumpAndSettle();
      expect(find.text('Caretaker settings'), findsNothing);
    });
  });

  group('responsive and Nepali', () {
    for (final language in ['en', 'ne']) {
      testWidgets('$language C06, L02 and C07 fit at 320 dp and 2x text', (
        tester,
      ) async {
        await signInAs(
          tester,
          id: 'c2',
          language: language,
          size: narrowPhone,
          textScale: 2,
        );
        expect(tester.takeException(), isNull);
        final profile = tester.getRect(find.byKey(const Key('open-profile')));
        final pill = tester.getRect(find.byKey(const Key('language-pill')));
        expect(profile.center.dy, closeTo(pill.center.dy, 1));
        expect(profile.right, lessThanOrEqualTo(narrowPhone.width));

        await tapVisible(
          tester,
          find.byKey(const ValueKey('traveller-t-asha')),
        );
        expect(tester.takeException(), isNull);
        await tapVisible(tester, find.byKey(const Key('change-traveller')));
        await tapVisible(
          tester,
          find.byKey(const ValueKey('traveller-t-asha')),
        );

        await tapVisible(tester, find.byKey(const Key('more')));
        expect(tester.takeException(), isNull);
        await tapVisible(tester, find.byKey(const Key('tools-back')));

        // C06 keeps its scroll position; the header is back at the top.
        final profileButton = find.byKey(const Key('open-profile'));
        await tester.scrollUntilVisible(
          profileButton,
          -300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(profileButton);
        await tester.pumpAndSettle();
        await tester.tap(profileButton);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final last = find.byKey(const Key('profile-back'));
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

    testWidgets('Nepali caretaker text comes from the Nepali strings', (
      tester,
    ) async {
      await signInAs(tester, language: 'ne', identifier: '9800005678');
      expect(find.text('Ashaको यात्रा'), findsOneWidget);
      await tapVisible(tester, find.byKey(const Key('more')));
      expect(find.text('हेरचाहकर्ताका साधनहरू'), findsOneWidget);
      expect(find.text('Ashaलाई फोन गर्नुहोस्'), findsOneWidget);
      await tapVisible(tester, find.byKey(const Key('tools-back')));
      await tapVisible(tester, find.byKey(const Key('open-profile')));
      expect(find.text('Care Person • हेरचाहकर्ता'), findsOneWidget);
      expect(find.text('मोबाइल: 98••••5678'), findsOneWidget);
      expect(find.text('जोडिएका यात्रीहरू'), findsOneWidget);
    });
  });

  testWidgets('full caretaker workflow from Welcome', (tester) async {
    await pumpApp(
      tester,
      AppRoutePaths.welcome,
      accountLinkService: fixtures(),
      authService: FakeAuthService()..signInResult = caretaker('c2'),
    );
    await tapVisible(tester, find.byKey(const Key('welcome-start')));
    await tapVisible(tester, find.byKey(const Key('role-caretaker-action')));
    await signIn(tester, 'care@example.com');
    await tapVisible(tester, find.byKey(const ValueKey('traveller-t-asha')));
    await tapVisible(tester, find.byKey(const Key('more')));
    await tapVisible(tester, find.byKey(const Key('tool-history')));
    await systemBack(tester);
    await systemBack(tester);
    await tapVisible(tester, find.byKey(const Key('open-profile')));
    await tapVisible(tester, find.byKey(const ValueKey('linked-t-bina')));
    await tapVisible(tester, find.byKey(const Key('connected-support')));
    expect(find.text('Bina’s journey'), findsOneWidget);
    await tapVisible(tester, find.byKey(const Key('open-profile')));
    await tapVisible(tester, find.byKey(const Key('sign-out')));
    await tapVisible(tester, find.byKey(const Key('confirm-sign-out')));
    expect(find.byType(SignInScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
