import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sarthi/constants/app_artwork.dart';
import 'package:sarthi/mock/mock_places_service.dart';
import 'package:sarthi/models/saved_place.dart';
import 'package:sarthi/models/signed_in_account.dart';
import 'package:sarthi/models/user_role.dart';
import 'package:sarthi/routes/app_route_names.dart';
import 'package:sarthi/screens/authentication/sign_in/sign_in_screen.dart';
import 'package:sarthi/screens/traveller/home/traveller_home_screen.dart';
import 'package:sarthi/services/auth_service.dart';
import 'package:sarthi/services/places_service.dart';
import 'package:sarthi/services/realtime_sync_service.dart';

import '../helpers/fake_auth_service.dart';
import '../helpers/fake_realtime_sync_service.dart';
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

/// Signs in through the real sign-in screen as traveller [id].
Future<void> openHome(
  WidgetTester tester, {
  String id = 't1',
  String name = 'Test Person',
  UserRole role = UserRole.traveller,
  PlacesService? places,
  String language = 'en',
  Size size = figmaPhone,
  double textScale = 1,
  RealtimeSyncService? realtime,
}) async {
  await pumpApp(
    tester,
    AppRoutePaths.auth(role, AuthStep.signIn),
    language: language,
    size: size,
    textScale: textScale,
    placesService: places,
    realtimeSyncService: realtime,
    authService: FakeAuthService()
      ..signInResult = SignInSuccess(
        SignedInAccount(id: id, role: role, name: name),
      ),
  );
  await tester.enterText(field('sign-in-identifier'), 'me@example.com');
  await tester.enterText(field('sign-in-password'), 'any password');
  await tapVisible(tester, find.byKey(const Key('sign-in-submit')));
}

// Traveller-side fake: caretaker calls are not used here.
class _FlakyPlaces extends Fake implements PlacesService {
  int calls = 0;

  @override
  Future<List<SavedPlace>> savedPlaces(String travellerId) async {
    calls++;
    if (calls == 1) throw const PlacesUnavailableException();
    return const [SavedPlace(id: 'p1', kind: PlaceKind.market)];
  }
}

class _MutablePlaces extends Fake implements PlacesService {
  final places = <SavedPlace>[];

  @override
  Future<List<SavedPlace>> savedPlaces(String travellerId) async =>
      List.unmodifiable(places);
}

void main() {
  testWidgets('D01 shows the greeting, sample places and New place', (
    tester,
  ) async {
    await openHome(tester);
    expect(find.byType(TravellerHomeScreen), findsOneWidget);
    expect(find.text('Where are you going?'), findsOneWidget);
    expect(find.text('Hello, Test Person.'), findsOneWidget);

    for (final label in ['Home', 'Work / Centre', 'Market', 'New place']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    // Unconfirmed artwork uses temporary icons; New place uses the original.
    for (final art in [AppArtwork.home, AppArtwork.centre, AppArtwork.market]) {
      expect(find.byIcon(art.placeholderIcon!), findsOneWidget);
    }
    expect(find.byType(Image), findsWidgets);

    // Two cards per row, as in Figma.
    final home = tester.getRect(find.byKey(const ValueKey('place-t1-home')));
    final centre = tester.getRect(
      find.byKey(const ValueKey('place-t1-centre')),
    );
    expect(centre.top, home.top);
    expect(home.width, closeTo(184, 0.01));

    expect(find.text('Recent trips'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
    await expectAccessibleGuidelines(tester);
  });

  testWidgets('places belong to the signed-in traveller only', (tester) async {
    final places = MockPlacesService(
      seedSamplePlaces: false,
      places: const {
        't1': [
          SavedPlace(id: 't1-lib', kind: PlaceKind.other, name: 'Library'),
        ],
        't2': [SavedPlace(id: 't2-gym', kind: PlaceKind.other, name: 'Gym')],
      },
    );
    await openHome(tester, places: places);
    expect(find.text('Library'), findsOneWidget);
    expect(find.text('Gym'), findsNothing);

    go(tester, AppRoutePaths.travellerDestination('t2-gym'));
    await tester.pumpAndSettle();
    expect(find.text('Place not found'), findsOneWidget);
    expect(find.text('Gym'), findsNothing);
    expect(find.textContaining('Going to'), findsNothing);
  });

  testWidgets('no saved places: a calm note and the New place card', (
    tester,
  ) async {
    await openHome(tester, places: MockPlacesService(seedSamplePlaces: false));
    expect(
      find.text('You have no saved places yet. Your caretaker can add them.'),
      findsOneWidget,
    );
    expect(find.text('New place'), findsOneWidget);
    expect(find.text('Home'), findsNothing);
  });

  testWidgets('a loading failure can be retried', (tester) async {
    final places = _FlakyPlaces();
    await openHome(tester, places: places);
    expect(
      find.text('Your places could not be loaded. Please try again.'),
      findsOneWidget,
    );
    await tapVisible(tester, find.byKey(const Key('places-retry')));
    expect(find.text('Market'), findsOneWidget);
    expect(places.calls, 2);
  });

  testWidgets(
    'realtime destination changes refresh D01 without signing in again',
    (tester) async {
      final places = _MutablePlaces();
      final realtime = FakeRealtimeSyncService();
      addTearDown(realtime.close);
      await openHome(tester, places: places, realtime: realtime);
      expect(find.text('Library'), findsNothing);
      expect(realtime.watchedDestinations, contains('t1'));

      places.places.add(
        const SavedPlace(id: 'library', kind: PlaceKind.other, name: 'Library'),
      );
      realtime.destinationChanged('t1');
      await tester.pumpAndSettle();

      expect(find.text('Library'), findsOneWidget);
      expect(find.byType(TravellerHomeScreen), findsOneWidget);
    },
  );

  testWidgets('duplicate categories use one card and short-name choices', (
    tester,
  ) async {
    final places = MockPlacesService(
      seedSamplePlaces: false,
      places: const {
        't1': [
          SavedPlace(id: 'asan', kind: PlaceKind.market, name: 'Asan Market'),
          SavedPlace(
            id: 'kalimati',
            kind: PlaceKind.market,
            name: 'Kalimati Market',
          ),
        ],
      },
    );
    await openHome(tester, places: places);
    expect(find.text('Market'), findsOneWidget);

    await tapVisible(tester, find.byKey(const ValueKey('place-group-market')));
    expect(find.text('Choose a place'), findsOneWidget);
    expect(find.text('Asan Market'), findsOneWidget);
    expect(find.text('Kalimati Market'), findsOneWidget);
  });

  testWidgets('choosing a place opens J01; no route is ready by default', (
    tester,
  ) async {
    await openHome(tester);
    await tapVisible(tester, find.byKey(const ValueKey('place-t1-centre')));
    expect(find.text('Going to Work / Centre'), findsOneWidget);
    // The default route mock has no verified routes (3G.1).
    expect(find.byKey(const Key('no-routes')), findsOneWidget);
    await systemBack(tester);
    expect(find.byType(TravellerHomeScreen), findsOneWidget);

    await tapVisible(tester, find.byKey(const ValueKey('place-t1-market')));
    await tapVisible(tester, find.byKey(const Key('destination-back')));
    expect(find.byType(TravellerHomeScreen), findsOneWidget);
  });

  testWidgets('New place leads to N01, then N02 (no caretaker linked)', (
    tester,
  ) async {
    await openHome(tester);
    await tapVisible(tester, find.byKey(const Key('new-place-card')));
    expect(find.text('Choose a new place'), findsOneWidget);
    expect(
      find.text('Your caretaker can help save a familiar place.'),
      findsOneWidget,
    );
    expect(find.text('Library'), findsNothing);

    await tapVisible(tester, find.byKey(const Key('ask-caretaker-place')));
    // The default mock has no linked caretaker until 3F.
    expect(find.text('No caretaker linked'), findsOneWidget);
    expect(find.byKey(const Key('place-request-send')), findsNothing);
    await systemBack(tester);
    await tapVisible(tester, find.byKey(const Key('new-place-back')));
    expect(find.byType(TravellerHomeScreen), findsOneWidget);
  });

  testWidgets('Recent trips opens Y01; Settings opens E01', (tester) async {
    await openHome(tester);
    await tapVisible(tester, find.byKey(const Key('recent-trips')));
    // No journeys exist until 3G, so the default history is empty.
    expect(
      find.text('You have no trips yet. Your finished trips will appear here.'),
      findsOneWidget,
    );
    await tapVisible(tester, find.byKey(const Key('trips-back')));
    await tapVisible(tester, find.byKey(const Key('settings')));
    expect(find.text('Your settings'), findsOneWidget);
    await systemBack(tester);
    expect(find.byType(TravellerHomeScreen), findsOneWidget);
  });

  testWidgets('sign out closes every traveller screen', (tester) async {
    await openHome(tester);
    expect(find.byKey(const Key('sign-out')), findsNothing);
    await tapVisible(tester, find.byKey(const Key('open-profile')));
    await tapVisible(tester, find.byKey(const Key('sign-out')));
    await tapVisible(tester, find.byKey(const Key('confirm-sign-out')));
    expect(find.byType(SignInScreen), findsOneWidget);
    for (final location in [
      AppRoutePaths.home(UserRole.traveller),
      AppRoutePaths.travellerNewPlace,
      AppRoutePaths.travellerDestination('t1-home'),
      AppRoutePaths.settings(UserRole.traveller),
      AppRoutePaths.travellerSharingSettings,
    ]) {
      go(tester, location);
      await tester.pumpAndSettle();
      expect(path(tester), AppRoutePaths.travellerSignIn, reason: location);
    }
  });

  testWidgets('a caretaker cannot open traveller screens', (tester) async {
    await openHome(tester, id: 'c1', role: UserRole.caretaker);
    go(tester, AppRoutePaths.travellerDestination('t1-home'));
    await tester.pumpAndSettle();
    expect(path(tester), AppRoutePaths.home(UserRole.caretaker));
  });

  testWidgets('the old not-ready link is gone', (tester) async {
    await openHome(tester);
    go(tester, '/traveller/not-ready/settings');
    await tester.pumpAndSettle();
    expect(find.byType(TravellerHomeScreen), findsNothing);
  });

  testWidgets('Nepali labels come from the Nepali strings', (tester) async {
    await openHome(tester, language: 'ne');
    expect(find.text('तपाईं कहाँ जाँदै हुनुहुन्छ?'), findsOneWidget);
    expect(find.text('नमस्ते, Test Person।'), findsOneWidget);
    for (final label in ['घर', 'काम / केन्द्र', 'बजार', 'नयाँ ठाउँ']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
  });

  for (final language in ['en', 'ne']) {
    testWidgets('$language D01 fits at 320 dp and 2x text', (tester) async {
      await openHome(
        tester,
        language: language,
        size: narrowPhone,
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
      final last = find.byKey(const Key('settings'));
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
