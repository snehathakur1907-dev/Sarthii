import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sarthi/mock/mock_account_link_service.dart';
import 'package:sarthi/models/account_link.dart';
import 'package:sarthi/models/signed_in_account.dart';
import 'package:sarthi/models/user_role.dart';
import 'package:sarthi/routes/app_route_names.dart';
import 'package:sarthi/screens/caretaker/dashboard/caretaker_dashboard_screen.dart';
import 'package:sarthi/screens/common/connected_account/connected_account_screen.dart';
import 'package:sarthi/services/account_link_service.dart';
import 'package:sarthi/services/auth_service.dart';

import '../helpers/fake_auth_service.dart';
import '../helpers/pump_app.dart';
import '../helpers/pump_sarthi.dart';

const traveller = SignedInAccount(
  id: 't1',
  role: UserRole.traveller,
  name: 'Asha',
);
const carerOne = SignedInAccount(
  id: 'c1',
  role: UserRole.caretaker,
  name: 'Carer One',
);
const carerTwo = SignedInAccount(
  id: 'c2',
  role: UserRole.caretaker,
  name: 'Carer Two',
);

/// Test fixture: Asha actively linked to two caretakers.
List<AccountLink> fixtureLinks() => [
  for (final c in [carerOne, carerTwo])
    AccountLink(
      id: 'fixture-${c.id}',
      travellerId: traveller.id,
      travellerName: traveller.name,
      caretakerId: c.id,
      caretakerName: c.name,
      status: LinkStatus.active,
    ),
];

class _UnlinkFails extends MockAccountLinkService {
  _UnlinkFails() : super(links: fixtureLinks());

  @override
  Future<UnlinkResult> unlink({
    required SignedInAccount account,
    required String otherId,
  }) async => const UnlinkUnavailable();
}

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

Future<MockAccountLinkService> start(
  WidgetTester tester,
  SignedInAccount account, {
  MockAccountLinkService? links,
  String language = 'en',
  Size size = figmaPhone,
  double textScale = 1,
}) async {
  final store = links ?? MockAccountLinkService(links: fixtureLinks());
  await pumpApp(
    tester,
    AppRoutePaths.auth(account.role, AuthStep.signIn),
    language: language,
    size: size,
    textScale: textScale,
    accountLinkService: store,
    authService: FakeAuthService()..signInResult = SignInSuccess(account),
  );
  await tester.enterText(field('sign-in-identifier'), 'someone@example.com');
  await tester.enterText(field('sign-in-password'), 'secret pass 123');
  await tapVisible(tester, find.byKey(const Key('sign-in-submit')));
  return store;
}

void main() {
  group('traveller', () {
    testWidgets('L08 explains the link; Keep link changes nothing', (
      tester,
    ) async {
      final links = await start(tester, traveller);
      await tapVisible(tester, find.byKey(const Key('open-profile')));
      await tapVisible(tester, find.byKey(const ValueKey('linked-c1')));
      expect(find.byType(ConnectedAccountScreen), findsOneWidget);
      expect(find.text('Carer One’s account'), findsOneWidget);
      expect(find.text('Carer One • Caretaker'), findsOneWidget);
      expect(find.text('Linked to you'), findsOneWidget);
      expect(
        find.textContaining('Carer One can see your saved places'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('connected-support')), findsNothing);
      await expectAccessibleGuidelines(tester);

      await tapVisible(tester, find.byKey(const Key('connected-unlink')));
      expect(find.text('Unlink Carer One?'), findsOneWidget);
      expect(
        find.textContaining('Your own places and trips stay with you.'),
        findsOneWidget,
      );
      await expectAccessibleGuidelines(tester);
      await tapVisible(tester, find.byKey(const Key('keep-link')));
      expect(find.text('Carer One’s account'), findsOneWidget);
      expect(await links.linkedCaretakers(traveller.id), hasLength(2));
    });

    testWidgets('unlinking one caretaker keeps the other', (tester) async {
      final links = await start(tester, traveller);
      await tapVisible(tester, find.byKey(const Key('open-profile')));
      await tapVisible(tester, find.byKey(const ValueKey('linked-c1')));
      await tapVisible(tester, find.byKey(const Key('connected-unlink')));
      await tapVisible(tester, find.byKey(const Key('confirm-unlink')));
      expect(find.text('Accounts unlinked'), findsOneWidget);
      expect(
        find.text('Carer One can no longer see anything about you.'),
        findsOneWidget,
      );
      await systemBack(tester);
      expect(find.text('Carer One'), findsNothing);
      expect(find.text('Carer Two'), findsOneWidget);
      expect(await links.linkedTravellers('c1'), isEmpty);
      expect((await links.linkedTravellers('c2')).single.id, traveller.id);
    });

    testWidgets('a failed unlink is reported and changes nothing', (
      tester,
    ) async {
      final links = await start(tester, traveller, links: _UnlinkFails());
      go(tester, AppRoutePaths.travellerUnlink('c1'));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byKey(const Key('confirm-unlink')));
      expect(
        find.text('This could not be done. Please try again.'),
        findsOneWidget,
      );
      expect(find.text('Accounts unlinked'), findsNothing);
      expect(await links.linkedCaretakers(traveller.id), hasLength(2));
    });

    testWidgets('a link ended meanwhile is not shown or unlinked again', (
      tester,
    ) async {
      final links = await start(tester, traveller);
      go(tester, AppRoutePaths.travellerUnlink('c1'));
      await tester.pumpAndSettle();
      links.removeLink('c1', traveller.id);
      await tapVisible(tester, find.byKey(const Key('confirm-unlink')));
      expect(find.text('This account is no longer linked.'), findsOneWidget);
      go(tester, AppRoutePaths.travellerCaretaker('c1'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('connected-missing')), findsOneWidget);
      expect(find.byKey(const Key('connected-unlink')), findsNothing);
    });

    testWidgets('a stranger is never shown as connected', (tester) async {
      await start(tester, traveller);
      for (final location in [
        AppRoutePaths.travellerCaretaker('c9'),
        AppRoutePaths.travellerUnlink('c9'),
      ]) {
        go(tester, location);
        await tester.pumpAndSettle();
        expect(find.text('This account is no longer linked.'), findsOneWidget);
      }
      go(tester, AppRoutePaths.travellerUnlinked);
      await tester.pumpAndSettle();
      expect(path(tester), AppRoutePaths.travellerProfile);
    });
  });

  group('caretaker', () {
    testWidgets('unlinking drops the choice and all access at once', (
      tester,
    ) async {
      final links = await start(tester, carerOne);
      expect(find.text('Asha’s journey'), findsOneWidget);
      await tapVisible(tester, find.byKey(const Key('open-profile')));
      await tapVisible(tester, find.byKey(const ValueKey('linked-t1')));
      expect(find.text('Supporting now • Linked'), findsOneWidget);
      expect(
        find.textContaining('You can see Asha’s saved places'),
        findsOneWidget,
      );
      await tapVisible(tester, find.byKey(const Key('connected-unlink')));
      expect(
        find.textContaining('or get their place requests'),
        findsOneWidget,
      );
      await tapVisible(tester, find.byKey(const Key('confirm-unlink')));
      expect(
        find.text('You can no longer see anything about Asha.'),
        findsOneWidget,
      );
      await tapVisible(tester, find.byKey(const Key('unlinked-profile')));
      expect(find.byKey(const Key('no-linked-travellers')), findsOneWidget);

      // Old links lead nowhere.
      for (final location in [
        AppRoutePaths.caretakerPlaces,
        AppRoutePaths.caretakerAlerts,
        AppRoutePaths.caretakerTools,
      ]) {
        go(tester, location);
        await tester.pumpAndSettle();
        expect(
          path(tester),
          AppRoutePaths.home(UserRole.caretaker),
          reason: location,
        );
      }
      go(tester, AppRoutePaths.caretakerTraveller(traveller.id));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('connected-missing')), findsOneWidget);
      // The other caretaker is unaffected.
      expect((await links.linkedTravellers('c2')).single.id, traveller.id);
    });

    testWidgets('Support from L08 chooses that traveller', (tester) async {
      await start(tester, carerOne);
      go(tester, AppRoutePaths.caretakerTraveller(traveller.id));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byKey(const Key('connected-support')));
      expect(find.byType(CaretakerDashboardScreen), findsOneWidget);
      expect(find.text('Asha’s journey'), findsOneWidget);
    });

    testWidgets('C06 checks links again when it is shown again', (
      tester,
    ) async {
      final links = await start(tester, carerOne);
      await tapVisible(tester, find.byKey(const Key('alerts')));
      // The traveller unlinks meanwhile (same phone, other account).
      links.removeLink('c1', traveller.id);
      await systemBack(tester);
      expect(find.byKey(const Key('no-linked-travellers')), findsOneWidget);
      expect(find.text('Asha’s journey'), findsNothing);
    });
  });

  group('responsive and Nepali', () {
    for (final language in ['en', 'ne']) {
      for (final account in [traveller, carerOne]) {
        testWidgets(
          '$language ${account.role.name} unlink screens fit at 320 dp, 2x',
          (tester) async {
            await start(
              tester,
              account,
              language: language,
              size: narrowPhone,
              textScale: 2,
            );
            final other = account.role == UserRole.traveller
                ? 'c1'
                : traveller.id;
            go(tester, AppRoutePaths.connectedAccount(account.role, other));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            go(tester, AppRoutePaths.unlink(account.role, other));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            await tapVisible(tester, find.byKey(const Key('confirm-unlink')));
            expect(tester.takeException(), isNull);
            final last = find.byKey(const Key('unlinked-profile'));
            await tester.scrollUntilVisible(
              last,
              300,
              scrollable: find.byType(Scrollable).first,
            );
            await tester.ensureVisible(last);
            await tester.pumpAndSettle();
            expect(last.hitTestable(), findsOneWidget);
          },
        );
      }
    }

    testWidgets('Nepali text comes from the Nepali strings', (tester) async {
      await start(tester, traveller, language: 'ne');
      go(tester, AppRoutePaths.travellerUnlink('c1'));
      await tester.pumpAndSettle();
      expect(find.text('Carer Oneसँगको जोडाइ हटाउने?'), findsOneWidget);
      expect(find.text('जोडाइ राख्नुहोस्'), findsOneWidget);
    });
  });
}
