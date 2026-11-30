import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sarthi/mock/mock_account_link_service.dart';
import 'package:sarthi/models/signed_in_account.dart';
import 'package:sarthi/models/user_role.dart';
import 'package:sarthi/routes/app_route_names.dart';
import 'package:sarthi/screens/caretaker/dashboard/caretaker_dashboard_screen.dart';
import 'package:sarthi/screens/caretaker/enter_code/enter_code_screen.dart';
import 'package:sarthi/screens/caretaker/link_sent/link_sent_screen.dart';
import 'package:sarthi/screens/traveller/link_code/link_code_screen.dart';
import 'package:sarthi/screens/traveller/profile/traveller_profile_screen.dart';
import 'package:sarthi/services/account_link_service.dart';
import 'package:sarthi/services/auth_service.dart';
import 'package:sarthi/utils/trip_format.dart';
import 'package:sarthi/widgets/code_display.dart';

import '../helpers/fake_auth_service.dart';
import '../helpers/pump_app.dart';
import '../helpers/pump_sarthi.dart';

const traveller = SignedInAccount(
  id: 'traveller:asha',
  role: UserRole.traveller,
  name: 'Asha',
);
const caretaker = SignedInAccount(
  id: 'caretaker:carer',
  role: UserRole.caretaker,
  name: 'Care Person',
);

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

/// One running app, as on a phone: accounts sign in one after another and
/// share the in-memory link store.
class Session {
  Session({DateTime? start}) : now = start ?? DateTime(2026, 11, 27, 9) {
    links = MockAccountLinkService(clock: () => now, random: Random(7));
  }

  DateTime now;
  late final MockAccountLinkService links;
  final auth = FakeAuthService();

  Future<void> open(
    WidgetTester tester, {
    String language = 'en',
    Size size = figmaPhone,
    double textScale = 1,
  }) => pumpApp(
    tester,
    AppRoutePaths.welcome,
    language: language,
    size: size,
    textScale: textScale,
    authService: auth,
    accountLinkService: links,
  );

  Future<void> signIn(WidgetTester tester, SignedInAccount account) async {
    auth.signInResult = SignInSuccess(account);
    go(tester, AppRoutePaths.auth(account.role, AuthStep.signIn));
    await tester.pumpAndSettle();
    await tester.enterText(field('sign-in-identifier'), 'someone@example.com');
    await tester.enterText(field('sign-in-password'), 'secret pass 123');
    await tapVisible(tester, find.byKey(const Key('sign-in-submit')));
  }

  Future<void> signOut(WidgetTester tester, UserRole role) async {
    go(
      tester,
      role == UserRole.traveller
          ? AppRoutePaths.travellerProfile
          : AppRoutePaths.caretakerProfile,
    );
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byKey(const Key('sign-out')));
    await tapVisible(tester, find.byKey(const Key('confirm-sign-out')));
  }
}

String shownCode(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('code-display-code'))).data!;

/// Traveller makes a code (L03); returns it.
Future<String> makeCode(WidgetTester tester, Session s) async {
  await s.signIn(tester, traveller);
  await tapVisible(tester, find.byKey(const Key('open-profile')));
  await tapVisible(tester, find.byKey(const Key('link-caretaker')));
  final code = shownCode(tester);
  await s.signOut(tester, UserRole.traveller);
  return code;
}

/// Caretaker enters [code] (L04).
Future<void> enterCode(WidgetTester tester, Session s, String code) async {
  await s.signIn(tester, caretaker);
  go(tester, AppRoutePaths.caretakerLink);
  await tester.pumpAndSettle();
  await tester.enterText(field('link-code-field'), code);
  await tapVisible(tester, find.byKey(const Key('send-link-request')));
}

void main() {
  testWidgets('L03 shows a single-use code with its end time', (tester) async {
    final s = Session(start: DateTime.now());
    await s.open(tester);
    final until = tripTime('en', s.now.add(const Duration(minutes: 10)));
    await s.signIn(tester, traveller);
    await tapVisible(tester, find.byKey(const Key('open-profile')));
    await tapVisible(tester, find.byKey(const Key('link-caretaker')));
    expect(find.byType(LinkCodeScreen), findsOneWidget);
    final code = shownCode(tester);
    expect(
      code,
      matches(RegExp(r'^SAR-[0-9A-HJKMNP-TV-Z]{4}-[0-9A-HJKMNP-TV-Z]{4}$')),
    );
    expect(code, isNot('SAR-4827'));
    expect(find.textContaining('Works until $until.'), findsOneWidget);
    expect(find.byKey(const Key('link-local-only')), findsOneWidget);
    expect(find.textContaining('Demo'), findsNothing);
    expect(find.byKey(const Key('help-button')), findsOneWidget);
    expect(
      tester.getSemantics(find.byType(CodeDisplay)),
      matchesSemantics(
        label:
            'Your short code: ${CodeDisplay.spoken(code)}\n'
            'Works until $until. It can be used once.',
      ),
    );
    await expectAccessibleGuidelines(tester);

    // Reopening keeps the same code; Make a new code replaces it.
    await systemBack(tester);
    await tapVisible(tester, find.byKey(const Key('link-caretaker')));
    expect(shownCode(tester), code);
    await tapVisible(tester, find.byKey(const Key('new-code')));
    expect(shownCode(tester), isNot(code));
  });

  testWidgets('an expired code says so and a new one can be made', (
    tester,
  ) async {
    // The service clock is an hour behind, so its new code has already
    // expired by the screen's (real) clock.
    final s = Session(start: DateTime.now().subtract(const Duration(hours: 1)));
    await s.open(tester);
    await s.signIn(tester, traveller);
    go(tester, AppRoutePaths.travellerLink);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('link-code-expired')), findsOneWidget);
    expect(find.byKey(const Key('link-code')), findsNothing);

    s.now = DateTime.now();
    await tapVisible(tester, find.byKey(const Key('new-code')));
    expect(find.byKey(const Key('link-code')), findsOneWidget);
    expect(find.byKey(const Key('link-code-expired')), findsNothing);
  });

  testWidgets('request, consent, approval: both roles see the link', (
    tester,
  ) async {
    final s = Session(start: DateTime.now());
    await s.open(tester);
    final code = await makeCode(tester, s);

    await enterCode(tester, s, code.toLowerCase());
    expect(find.text('Request sent'), findsOneWidget);
    expect(
      find.text(
        'Waiting for Asha to approve your request. A code does not give '
        'access until the traveller approves.',
      ),
      findsOneWidget,
    );
    await systemBack(tester);
    // Pending: listed, but no access.
    expect(find.text('Requests you sent'), findsOneWidget);
    expect(find.text('Waiting for approval'), findsOneWidget);
    go(tester, AppRoutePaths.home(UserRole.caretaker));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('no-linked-travellers')), findsOneWidget);
    go(tester, AppRoutePaths.caretakerPlaces);
    await tester.pumpAndSettle();
    expect(path(tester), AppRoutePaths.home(UserRole.caretaker));
    await s.signOut(tester, UserRole.caretaker);

    // The traveller answers from their own account.
    await s.signIn(tester, traveller);
    await tapVisible(tester, find.byKey(const Key('open-profile')));
    expect(find.text('Requests to link'), findsOneWidget);
    expect(find.text('No caretakers are linked yet.'), findsOneWidget);
    final row = find.textContaining('Wants to link');
    await tapVisible(tester, row);
    expect(find.text('Approve caretaker?'), findsOneWidget);
    expect(find.text('Care Person • Caretaker'), findsOneWidget);
    expect(find.text('Only approve someone you know.'), findsOneWidget);
    await expectAccessibleGuidelines(tester);

    await tapVisible(tester, find.byKey(const Key('approve-yes')));
    expect(find.text('Share with Care Person?'), findsOneWidget);
    for (final line in [
      'see and change your saved places',
      'see your finished trips',
      'see your journey steps while you travel',
      'get your help alerts',
    ]) {
      expect(find.text(line), findsOneWidget, reason: line);
    }
    expect(find.byKey(const Key('share-not')), findsOneWidget);
    // Still not linked until Yes, share.
    expect(await s.links.linkedCaretakers(traveller.id), isEmpty);
    await expectAccessibleGuidelines(tester);

    await tapVisible(tester, find.byKey(const Key('share-yes')));
    expect(find.text('Accounts linked'), findsOneWidget);
    expect(find.text('Asha ↔ Care Person'), findsOneWidget);
    expect(find.text('Link approved by traveller'), findsOneWidget);
    await systemBack(tester);
    expect(find.byType(TravellerProfileScreen), findsOneWidget);
    expect(find.text('Care Person'), findsOneWidget);
    expect(find.text('Requests to link'), findsNothing);

    // N02 can now ask this caretaker (same link store).
    go(tester, AppRoutePaths.travellerPlaceRequest);
    await tester.pumpAndSettle();
    expect(find.textContaining('Care Person'), findsWidgets);
    await s.signOut(tester, UserRole.traveller);

    await s.signIn(tester, caretaker);
    expect(find.byType(CaretakerDashboardScreen), findsOneWidget);
    expect(find.text('Asha’s journey'), findsOneWidget);
    await tapVisible(tester, find.byKey(const Key('saved-places')));
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('declining grants nothing; Not now leaves it waiting', (
    tester,
  ) async {
    final s = Session(start: DateTime.now());
    await s.open(tester);
    final code = await makeCode(tester, s);
    await enterCode(tester, s, code);
    await s.signOut(tester, UserRole.caretaker);

    await s.signIn(tester, traveller);
    await tapVisible(tester, find.byKey(const Key('open-profile')));
    await tapVisible(tester, find.textContaining('Wants to link'));
    await tapVisible(tester, find.byKey(const Key('approve-yes')));
    await tapVisible(tester, find.byKey(const Key('share-not-now')));
    expect(find.text('Approve caretaker?'), findsOneWidget);
    expect(await s.links.pendingForTraveller(traveller.id), hasLength(1));

    await tapVisible(tester, find.byKey(const Key('approve-decline')));
    expect(find.text('Request declined'), findsOneWidget);
    expect(
      find.text('Care Person cannot see anything about you.'),
      findsOneWidget,
    );
    await tapVisible(tester, find.byKey(const Key('link-result-profile')));
    expect(find.text('No caretakers are linked yet.'), findsOneWidget);
    expect(find.text('Requests to link'), findsNothing);
    await s.signOut(tester, UserRole.traveller);

    await s.signIn(tester, caretaker);
    expect(find.byKey(const Key('no-linked-travellers')), findsOneWidget);
    await tapVisible(tester, find.byKey(const Key('open-profile')));
    expect(find.text('Not approved'), findsOneWidget);
  });

  testWidgets('L04 explains wrong, expired, used and duplicate codes', (
    tester,
  ) async {
    final s = Session(start: DateTime.now());
    await s.open(tester);
    await s.signIn(tester, caretaker);
    await tapVisible(tester, find.byKey(const Key('link-traveller')));
    expect(find.byType(EnterCodeScreen), findsOneWidget);
    expect(find.textContaining('SAR-4827'), findsNothing);

    Future<void> send(String code) async {
      await tester.enterText(field('link-code-field'), code);
      await tapVisible(tester, find.byKey(const Key('send-link-request')));
    }

    await send('');
    expect(find.text('Enter the code.'), findsOneWidget);
    await send('SAR-000000');
    expect(
      find.text('This code is not right. Check it with the traveller.'),
      findsOneWidget,
    );

    final expiring = await newCode(s);
    s.now = s.now.add(const Duration(minutes: 11));
    await send(expiring);
    expect(
      find.text('This code has expired. Ask the traveller for a new one.'),
      findsOneWidget,
    );

    s.now = DateTime.now();
    final first = await newCode(s);
    await send(first);
    expect(find.text('Request sent'), findsOneWidget);
    await systemBack(tester);

    await tapVisible(tester, find.byKey(const Key('link-traveller')));
    await send(first);
    expect(
      find.text('This code was already used. Ask the traveller for a new one.'),
      findsOneWidget,
    );
    await send(await newCode(s));
    expect(
      find.text('You already asked Asha. Wait for Asha to answer.'),
      findsOneWidget,
    );
    await expectAccessibleGuidelines(tester);
  });

  testWidgets('roles stay apart; results need confirmation', (tester) async {
    final s = Session();
    await s.open(tester);
    await s.signIn(tester, traveller);
    for (final (location, expected) in [
      (AppRoutePaths.caretakerLink, AppRoutePaths.home(UserRole.traveller)),
      (AppRoutePaths.travellerLinked, AppRoutePaths.travellerProfile),
      (AppRoutePaths.travellerLinkDeclined, AppRoutePaths.travellerProfile),
    ]) {
      go(tester, location);
      await tester.pumpAndSettle();
      expect(path(tester), expected, reason: location);
    }
    go(tester, AppRoutePaths.travellerLinkRequest('link-99'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('approve-missing')), findsOneWidget);
    expect(find.byKey(const Key('approve-yes')), findsNothing);
    await s.signOut(tester, UserRole.traveller);

    await s.signIn(tester, caretaker);
    for (final (location, expected) in [
      (AppRoutePaths.travellerLink, AppRoutePaths.home(UserRole.caretaker)),
      (AppRoutePaths.caretakerLinkSent, AppRoutePaths.caretakerLink),
    ]) {
      go(tester, location);
      await tester.pumpAndSettle();
      expect(path(tester), expected, reason: location);
    }
  });

  group('responsive and Nepali', () {
    for (final language in ['en', 'ne']) {
      testWidgets('$language linking screens fit at 320 dp and 2x', (
        tester,
      ) async {
        final s = Session(start: DateTime.now());
        await s.open(
          tester,
          language: language,
          size: narrowPhone,
          textScale: 2,
        );
        await s.signIn(tester, traveller);
        go(tester, AppRoutePaths.travellerLink);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final code = shownCode(tester);
        await s.signOut(tester, UserRole.traveller);

        await s.signIn(tester, caretaker);
        go(tester, AppRoutePaths.caretakerLink);
        await tester.pumpAndSettle();
        await tester.enterText(field('link-code-field'), 'SAR-0000-0000');
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        await tapVisible(tester, find.byKey(const Key('send-link-request')));
        expect(tester.takeException(), isNull);
        await tester.enterText(field('link-code-field'), code);
        // Leave the field, as tapping the button does on a phone; a
        // focused field keeps scrolling itself back into view in tests.
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        await tapVisible(tester, find.byKey(const Key('send-link-request')));
        expect(tester.takeException(), isNull);
        await s.signOut(tester, UserRole.caretaker);

        await s.signIn(tester, traveller);
        final link = (await s.links.pendingForTraveller(traveller.id)).single;
        go(tester, AppRoutePaths.travellerLinkRequest(link.id));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        go(tester, AppRoutePaths.travellerShareConsent(link.id));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tapVisible(tester, find.byKey(const Key('share-yes')));
        expect(tester.takeException(), isNull);
        final last = find.byKey(const Key('link-result-profile'));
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

    testWidgets('Nepali text comes from the Nepali strings', (tester) async {
      final s = Session(start: DateTime.now());
      await s.open(tester, language: 'ne');
      await s.signIn(tester, traveller);
      go(tester, AppRoutePaths.travellerLink);
      await tester.pumpAndSettle();
      expect(find.text('तपाईंको छोटो कोड'), findsOneWidget);
      expect(find.text('हेरचाहकर्ता जोड्नुहोस्'), findsWidgets);
    });
  });

  // Backend 429s (PROFILE_LINKING_API.md): a calm "wait" message, with no
  // countdown and no code or request shown as made.
  // Backend 429s (PROFILE_LINKING_API.md): a calm "wait" message, with no
  // countdown and no code or request shown as made.
  Future<void> signInLimited(
    WidgetTester tester,
    SignedInAccount account,
  ) async {
    final auth = FakeAuthService()..signInResult = SignInSuccess(account);
    await pumpApp(
      tester,
      AppRoutePaths.auth(account.role, AuthStep.signIn),
      authService: auth,
      accountLinkService: _LimitedLinks(),
    );
    await tester.enterText(field('sign-in-identifier'), 'someone@example.com');
    await tester.enterText(field('sign-in-password'), 'secret pass 123');
    await tapVisible(tester, find.byKey(const Key('sign-in-submit')));
  }

  testWidgets('too many code tries asks the caretaker to wait', (tester) async {
    await signInLimited(tester, caretaker);
    go(tester, AppRoutePaths.caretakerLink);
    await tester.pumpAndSettle();
    await tester.enterText(field('link-code-field'), 'SAR-7K3M-P9Q2');
    await tapVisible(tester, find.byKey(const Key('send-link-request')));
    expect(
      find.text('Too many tries. Please wait a while, then try again.'),
      findsOneWidget,
    );
    expect(find.byType(LinkSentScreen), findsNothing);
  });

  testWidgets('too many new codes asks the traveller to wait', (tester) async {
    await signInLimited(tester, traveller);
    go(tester, AppRoutePaths.travellerLink);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('link-code-limited')), findsOneWidget);
    expect(find.byKey(const Key('link-code')), findsNothing);
  });
}

/// Makes a fresh code for the traveller straight from the service.
Future<String> newCode(Session s) async =>
    ((await s.links.createCode(traveller)) as LinkCodeCreated).code.code;

class _LimitedLinks extends MockAccountLinkService {
  @override
  Future<LinkCodeResult> createCode(SignedInAccount traveller) async =>
      const LinkCodeRateLimited();

  @override
  Future<LinkRequestResult> requestLink({
    required SignedInAccount caretaker,
    required String code,
  }) async => const LinkRequestRateLimited();
}
