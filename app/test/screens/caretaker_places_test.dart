import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sarthi/mock/mock_account_link_service.dart';
import 'package:sarthi/mock/mock_place_request_service.dart';
import 'package:sarthi/mock/mock_places_service.dart';
import 'package:sarthi/models/linked_traveller.dart';
import 'package:sarthi/models/saved_place.dart';
import 'package:sarthi/models/signed_in_account.dart';
import 'package:sarthi/models/user_role.dart';
import 'package:sarthi/routes/app_route_names.dart';
import 'package:sarthi/screens/caretaker/dashboard/caretaker_dashboard_screen.dart';
import 'package:sarthi/screens/caretaker/saved_places/saved_places_screen.dart';
import 'package:sarthi/services/auth_service.dart';
import 'package:sarthi/services/place_request_service.dart';
import 'package:sarthi/services/places_service.dart';

import '../helpers/fake_auth_service.dart';
import '../helpers/pump_app.dart';
import '../helpers/pump_sarthi.dart';

// Test fixtures only: the app's own mocks link nobody (3F links).
const asha = LinkedTraveller(id: 't-asha', name: 'Asha');
const bina = LinkedTraveller(id: 't-bina', name: 'Bina');
const other = LinkedTraveller(id: 't-other', name: 'Other Person');

/// One shared set of mocks, as the app wires them.
class World {
  World()
    : links = MockAccountLinkService.byCaretaker(const {
        'c1': [asha],
        'c2': [asha, bina],
        'c3': [other],
      }) {
    places = MockPlacesService(links: links);
    requests = MockPlaceRequestService(links: links);
  }

  final MockAccountLinkService links;
  late final MockPlacesService places;
  late final MockPlaceRequestService requests;
  final auth = FakeAuthService();
}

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

SignInSuccess account(String id, UserRole role) => SignInSuccess(
  SignedInAccount(
    id: id,
    role: role,
    name: role == UserRole.caretaker ? 'Care Person' : 'Asha',
    identifier: 'someone@example.com',
  ),
);

Future<void> signIn(WidgetTester tester) async {
  await tester.enterText(field('sign-in-identifier'), 'someone@example.com');
  await tester.enterText(field('sign-in-password'), secret);
  await tapVisible(tester, find.byKey(const Key('sign-in-submit')));
}

Future<World> start(
  WidgetTester tester, {
  String id = 'c1',
  World? world,
  PlacesService? places,
  PlaceRequestService? requests,
  String language = 'en',
  Size size = figmaPhone,
  double textScale = 1,
}) async {
  final w = world ?? World();
  w.auth.signInResult = account(id, UserRole.caretaker);
  await pumpApp(
    tester,
    AppRoutePaths.caretakerSignIn,
    language: language,
    size: size,
    textScale: textScale,
    authService: w.auth,
    accountLinkService: w.links,
    placesService: places ?? w.places,
    placeRequestService: requests ?? w.requests,
  );
  await signIn(tester);
  return w;
}

Future<void> openPlaces(WidgetTester tester) =>
    tapVisible(tester, find.byKey(const Key('saved-places')));

Future<void> openRequests(WidgetTester tester) async {
  await tapVisible(tester, find.byKey(const Key('more')));
  await tapVisible(tester, find.byKey(const Key('tool-requests')));
}

/// C13 → C14 for an "Other place" called [name].
Future<void> fillNewPlace(WidgetTester tester, String name) async {
  await tapVisible(tester, find.byKey(const ValueKey('kind-other')));
  await tester.enterText(field('place-name'), name);
  await tapVisible(tester, find.byKey(const Key('add-place-continue')));
}

Future<List<String>> labels(World w, String travellerId) async => [
  for (final p in await w.places.savedPlaces(travellerId))
    p.name ?? p.kind.name,
];

class _FlakyPlaces extends MockPlacesService {
  _FlakyPlaces(World w) : super(links: w.links);

  int reads = 0;
  PlaceChangeResult? addResult;
  Completer<void>? hold;
  int adds = 0;

  @override
  Future<List<SavedPlace>> placesForCaretaker({
    required String caretakerId,
    required String travellerId,
  }) async {
    reads++;
    if (reads == 1) throw const PlacesUnavailableException();
    return super.placesForCaretaker(
      caretakerId: caretakerId,
      travellerId: travellerId,
    );
  }

  @override
  Future<PlaceChangeResult> addPlace({
    required String caretakerId,
    required String travellerId,
    required PlaceDraft draft,
  }) async {
    adds++;
    await hold?.future;
    return addResult ??
        super.addPlace(
          caretakerId: caretakerId,
          travellerId: travellerId,
          draft: draft,
        );
  }
}

class _RequestsThatCannotClose extends MockPlaceRequestService {
  _RequestsThatCannotClose(World w) : super(links: w.links);

  @override
  Future<PlaceRequestResolution> resolveRequest({
    required String caretakerId,
    required String requestId,
    required PlaceRequestOutcome outcome,
  }) async => const PlaceRequestResolutionUnavailable();
}

void main() {
  group('C12 saved places', () {
    testWidgets('lists the chosen traveller\'s places', (tester) async {
      await start(tester);
      await openPlaces(tester);
      expect(find.byType(SavedPlacesScreen), findsOneWidget);
      expect(find.text('Saved places'), findsOneWidget);
      expect(find.text('For Asha'), findsOneWidget);
      for (final label in ['Home', 'Work / Centre', 'Market']) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      // No Figma sample addresses.
      expect(find.textContaining('Kalanki'), findsNothing);
      expect(find.byKey(const Key('help-button')), findsOneWidget);
      await expectAccessibleGuidelines(tester);

      await tapVisible(tester, find.byKey(const Key('places-back')));
      expect(find.byType(CaretakerDashboardScreen), findsOneWidget);
    });

    testWidgets('empty list says so and still offers Add', (tester) async {
      final w = World();
      await start(
        tester,
        world: w,
        places: MockPlacesService(links: w.links, seedSamplePlaces: false),
      );
      await openPlaces(tester);
      expect(find.text('Asha has no saved places yet.'), findsOneWidget);
      expect(find.byKey(const Key('add-place')), findsOneWidget);
    });

    testWidgets('a failed list can be retried', (tester) async {
      final w = World();
      final places = _FlakyPlaces(w);
      await start(tester, world: w, places: places);
      await openPlaces(tester);
      expect(find.byKey(const Key('places-load-failed')), findsOneWidget);
      await tapVisible(tester, find.byKey(const Key('places-retry')));
      expect(find.text('Market'), findsOneWidget);
      expect(places.reads, 2);
    });
  });

  group('add a place (C13–C15)', () {
    testWidgets('validates, checks, saves and lists the place', (tester) async {
      final w = await start(tester);
      await openPlaces(tester);
      await tapVisible(tester, find.byKey(const Key('add-place')));
      expect(find.text('Add a place'), findsWidgets);
      expect(
        find.byKey(const Key('destination-place-dropdown')),
        findsOneWidget,
      );
      // No sample-fill control from Figma.
      expect(find.textContaining('sample'), findsNothing);

      // "Other place" is chosen first and needs a name.
      await tapVisible(tester, find.byKey(const Key('add-place-continue')));
      expect(find.text('Give this place a name.'), findsOneWidget);
      await tester.enterText(field('place-name'), 'a' * 41);
      await tapVisible(tester, find.byKey(const Key('add-place-continue')));
      expect(find.text('Use 40 characters or fewer.'), findsOneWidget);

      await tester.enterText(field('place-name'), 'Library');
      await tapVisible(tester, find.byKey(const Key('add-place-continue')));
      expect(find.text('Check the place'), findsOneWidget);
      expect(find.text('Library'), findsOneWidget);
      expect(await labels(w, 't-asha'), isNot(contains('Library')));

      // Edit goes back with the form kept.
      await tapVisible(tester, find.byKey(const Key('check-place-edit')));
      expect(find.text('Library'), findsOneWidget);
      await tapVisible(tester, find.byKey(const Key('add-place-continue')));

      await tapVisible(tester, find.byKey(const Key('save-place')));
      expect(find.text('Library saved'), findsOneWidget);
      expect(find.text('The new place is ready for Asha.'), findsOneWidget);
      expect(find.byKey(const Key('place-saved-request')), findsNothing);
      expect(await labels(w, 't-asha'), contains('Library'));
      await expectAccessibleGuidelines(tester);

      // Back cannot save again; it opens the list.
      await systemBack(tester);
      expect(find.byType(SavedPlacesScreen), findsOneWidget);
      expect(find.text('Library'), findsOneWidget);
    });

    testWidgets('a named kind requires a distinguishing short name', (
      tester,
    ) async {
      final w = await start(tester);
      await openPlaces(tester);
      await tapVisible(tester, find.byKey(const Key('add-place')));
      await tapVisible(tester, find.byKey(const ValueKey('kind-market')));
      expect(
        tester.getSemantics(find.text('Market').last),
        isSemantics(label: 'Market', isButton: true, isSelected: true),
      );
      await tapVisible(tester, find.byKey(const Key('add-place-continue')));
      expect(find.text('Give this place a name.'), findsOneWidget);
      await tester.enterText(field('place-name'), 'Asan Market');
      await tapVisible(tester, find.byKey(const Key('add-place-continue')));
      await tapVisible(tester, find.byKey(const Key('save-place')));
      expect(find.text('Asan Market saved'), findsOneWidget);
      expect(
        (await w.places.savedPlaces('t-asha'))
            .where((p) => p.kind == PlaceKind.market),
        hasLength(2),
      );
    });

    testWidgets('a duplicate name is refused by the service', (tester) async {
      final w = await start(tester);
      await w.places.addPlace(
        caretakerId: 'c1',
        travellerId: 't-asha',
        draft: const PlaceDraft(kind: PlaceKind.other, name: 'Library'),
      );
      await openPlaces(tester);
      await tapVisible(tester, find.byKey(const Key('add-place')));
      await fillNewPlace(tester, 'library');
      await tapVisible(tester, find.byKey(const Key('save-place')));
      expect(
        find.text('There is already a place called library.'),
        findsOneWidget,
      );
      expect(find.text('library saved'), findsNothing);
    });

    testWidgets('a failed save stays on C14 and saves once', (tester) async {
      final w = World();
      final places = _FlakyPlaces(w)
        ..reads = 1
        ..addResult = const PlaceChangeUnavailable();
      await start(tester, world: w, places: places);
      await openPlaces(tester);
      await tapVisible(tester, find.byKey(const Key('add-place')));
      await fillNewPlace(tester, 'Library');
      await tapVisible(tester, find.byKey(const Key('save-place')));
      expect(
        find.text('This could not be done. Please try again.'),
        findsOneWidget,
      );
      expect(find.text('Library saved'), findsNothing);

      // A double tap while saving sends one request.
      places
        ..addResult = null
        ..hold = Completer<void>()
        ..adds = 0;
      await tester.tap(find.byKey(const Key('save-place')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('save-place')));
      await tester.pump();
      places.hold!.complete();
      await tester.pumpAndSettle();
      expect(places.adds, 1);
      expect(find.text('Library saved'), findsOneWidget);
    });

    testWidgets('caretaker changes appear on the traveller\'s D01', (
      tester,
    ) async {
      final w = await start(tester);
      await openPlaces(tester);
      await tapVisible(tester, find.byKey(const Key('add-place')));
      await fillNewPlace(tester, 'Library');
      await tapVisible(tester, find.byKey(const Key('save-place')));

      // Same app session, now as the traveller.
      go(tester, AppRoutePaths.caretakerProfile);
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byKey(const Key('sign-out')));
      await tapVisible(tester, find.byKey(const Key('confirm-sign-out')));
      w.auth.signInResult = account('t-asha', UserRole.traveller);
      go(tester, AppRoutePaths.travellerSignIn);
      await tester.pumpAndSettle();
      await signIn(tester);
      expect(find.text('Library'), findsOneWidget);
    });
  });

  group('edit and remove (X01–X03, X10)', () {
    testWidgets('Home supports saved, current GPS and map starting points', (
      tester,
    ) async {
      final w = World();
      final places = MockPlacesService(
        links: w.links,
        seedSamplePlaces: false,
        places: const {
          't-asha': [
            SavedPlace(
              id: 'home',
              kind: PlaceKind.home,
              coordinates: GeoPoint(27.7172, 85.3240),
            ),
            SavedPlace(
              id: 'work',
              kind: PlaceKind.work,
              coordinates: GeoPoint(27.7190, 85.3260),
            ),
            SavedPlace(
              id: 'market',
              kind: PlaceKind.market,
              coordinates: GeoPoint(27.7200, 85.3270),
            ),
          ],
        },
      );
      await start(tester, world: w, places: places);
      await openPlaces(tester);
      await tapVisible(tester, find.byKey(const ValueKey('place-home')));

      expect(find.text("Traveller's current location"), findsOneWidget);
      expect(find.text('Choose a starting point on the map'), findsOneWidget);
      expect(find.byKey(const Key('origin-place-dropdown')), findsOneWidget);
      expect(find.text('Work'), findsWidgets);

      await tapVisible(tester, find.text('Choose a starting point on the map'));
      expect(find.byKey(const Key('origin-place-dropdown')), findsNothing);
      expect(find.text('Starting point'), findsWidgets);
      await tester.enterText(field('place-name'), 'Main Home');
      await tapVisible(tester, find.byKey(const Key('save-changes')));
      await tester.tap(find.byKey(const Key('confirm-route-preview')));
      await tester.pumpAndSettle();

      final home = (await places.savedPlaces('t-asha'))
          .firstWhere((place) => place.id == 'home');
      expect(home.routeConfiguration?.originMode, PlaceOriginMode.mapPoint);
      expect(home.routeConfiguration?.originPoint, isNotNull);
    });

    testWidgets('editing saves the new picture and name', (tester) async {
      final w = await start(tester);
      await openPlaces(tester);
      await tapVisible(tester, find.byKey(const ValueKey('place-t-asha-home')));
      expect(find.text('Edit Home'), findsOneWidget);
      await tapVisible(tester, find.byKey(const ValueKey('kind-other')));
      await tester.enterText(field('place-name'), '');
      await tapVisible(tester, find.byKey(const Key('save-changes')));
      expect(find.text('Give this place a name.'), findsOneWidget);

      await tester.enterText(field('place-name'), 'Grandma');
      await tapVisible(tester, find.byKey(const Key('save-changes')));
      await tester.tap(find.byKey(const Key('confirm-route-preview')));
      await tester.pumpAndSettle();
      expect(find.text('Place updated'), findsOneWidget);
      expect(find.text('Your changes are saved for Asha.'), findsOneWidget);
      final home = (await w.places.savedPlaces('t-asha'))
          .firstWhere((p) => p.id == 't-asha-home');
      expect((home.kind, home.name), (PlaceKind.other, 'Grandma'));

      await tapVisible(tester, find.byKey(const Key('back-to-places')));
      expect(find.text('Grandma'), findsOneWidget);
    });

    testWidgets('removing needs confirmation; Keep changes nothing', (
      tester,
    ) async {
      final w = await start(tester);
      await openPlaces(tester);
      await tapVisible(
        tester,
        find.byKey(const ValueKey('place-t-asha-market')),
      );
      await tapVisible(tester, find.byKey(const Key('remove-place')));
      expect(find.text('Remove Market?'), findsOneWidget);
      expect(
        find.text('This removes it from Asha’s saved places.'),
        findsOneWidget,
      );
      await tapVisible(tester, find.byKey(const Key('keep-place')));
      expect(find.text('Edit Market'), findsOneWidget);
      expect(await labels(w, 't-asha'), contains('market'));

      await tapVisible(tester, find.byKey(const Key('remove-place')));
      await tapVisible(tester, find.byKey(const Key('confirm-remove')));
      expect(find.text('Place removed'), findsOneWidget);
      expect(
        find.text('Market was removed from Asha’s saved places.'),
        findsOneWidget,
      );
      expect(await labels(w, 't-asha'), isNot(contains('market')));
      await systemBack(tester);
      expect(find.byType(SavedPlacesScreen), findsOneWidget);
      expect(find.text('Market'), findsNothing);
    });

    testWidgets('a place from another traveller is not found', (tester) async {
      await start(tester);
      go(tester, AppRoutePaths.caretakerEditPlace('t-other-home'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('edit-place-missing')), findsOneWidget);
      expect(find.byKey(const Key('save-changes')), findsNothing);
    });
  });

  group('access control', () {
    testWidgets('a removed link stops every change', (tester) async {
      final w = await start(tester);
      await openPlaces(tester);

      // Add: refused after the link is removed mid-flow.
      await tapVisible(tester, find.byKey(const Key('add-place')));
      await fillNewPlace(tester, 'Library');
      w.links.removeLink('c1', 't-asha');
      await tapVisible(tester, find.byKey(const Key('save-place')));
      expect(
        find.text('You are no longer linked to Asha. Nothing was changed.'),
        findsOneWidget,
      );
      expect(find.text('Library saved'), findsNothing);
      expect(await labels(w, 't-asha'), isNot(contains('Library')));

      // The list now refuses and leads back to the dashboard.
      go(tester, AppRoutePaths.caretakerPlaces);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('places-denied')), findsOneWidget);
      expect(find.text('Home'), findsNothing);
      await tapVisible(tester, find.byKey(const Key('places-dashboard')));
      expect(find.byKey(const Key('no-linked-travellers')), findsOneWidget);
    });

    testWidgets('edit and remove are refused after unlinking', (tester) async {
      final w = await start(tester);
      await openPlaces(tester);
      await tapVisible(tester, find.byKey(const ValueKey('place-t-asha-home')));
      w.links.removeLink('c1', 't-asha');
      await tester.enterText(field('place-name'), 'Main Home');
      await tapVisible(tester, find.byKey(const Key('save-changes')));
      await tapVisible(tester, find.byKey(const Key('confirm-route-preview')));
      expect(find.byKey(const Key('edit-place-notice')), findsOneWidget);
      await tapVisible(tester, find.byKey(const Key('remove-place')));
      await tapVisible(tester, find.byKey(const Key('confirm-remove')));
      expect(find.byKey(const Key('remove-place-notice')), findsOneWidget);
      expect(find.text('Place removed'), findsNothing);
      expect(await w.places.savedPlaces('t-asha'), hasLength(3));
    });

    testWidgets('place screens need a chosen traveller', (tester) async {
      await start(tester, id: 'c2');
      for (final location in [
        AppRoutePaths.caretakerPlaces,
        AppRoutePaths.caretakerNewPlace,
        AppRoutePaths.caretakerEditPlace('t-asha-home'),
      ]) {
        go(tester, location);
        await tester.pumpAndSettle();
        expect(
          path(tester),
          AppRoutePaths.home(UserRole.caretaker),
          reason: location,
        );
      }
    });

    testWidgets('result screens need the service confirmation', (tester) async {
      await start(tester);
      for (final (location, expected) in [
        (AppRoutePaths.caretakerPlaceSaved, AppRoutePaths.caretakerPlaces),
        (AppRoutePaths.caretakerPlaceUpdated, AppRoutePaths.caretakerPlaces),
        (AppRoutePaths.caretakerPlaceRemoved, AppRoutePaths.caretakerPlaces),
        (AppRoutePaths.caretakerCheckPlace, AppRoutePaths.caretakerNewPlace),
        (
          AppRoutePaths.caretakerRemovePlace('t-asha-home'),
          AppRoutePaths.caretakerEditPlace('t-asha-home'),
        ),
        (AppRoutePaths.caretakerRequestClosed, AppRoutePaths.caretakerRequests),
        (
          AppRoutePaths.caretakerCloseRequest('request-1'),
          AppRoutePaths.caretakerRequest('request-1'),
        ),
      ]) {
        go(tester, location);
        await tester.pumpAndSettle();
        expect(path(tester), expected, reason: location);
      }
    });

    testWidgets('a traveller cannot open caretaker place screens', (
      tester,
    ) async {
      final w = World()
        ..auth.signInResult = account('t-asha', UserRole.traveller);
      await pumpApp(
        tester,
        AppRoutePaths.travellerSignIn,
        authService: w.auth,
        accountLinkService: w.links,
        placesService: w.places,
        placeRequestService: w.requests,
      );
      await signIn(tester);
      for (final location in [
        AppRoutePaths.caretakerPlaces,
        AppRoutePaths.caretakerRequests,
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
  });

  group('incoming place requests', () {
    testWidgets('no request is invented', (tester) async {
      await start(tester);
      await openRequests(tester);
      expect(find.text('Place requests'), findsOneWidget);
      expect(find.byKey(const Key('no-requests')), findsOneWidget);
      await expectAccessibleGuidelines(tester);
    });

    testWidgets('adding the place answers the request', (tester) async {
      final w = World();
      await w.requests.sendRequest('t-asha');
      await w.requests.sendRequest('t-other');
      await start(tester, id: 'c2', world: w);
      // Bina is chosen; the request is Asha's.
      await tapVisible(tester, find.byKey(const ValueKey('traveller-t-bina')));
      await openRequests(tester);
      expect(find.text('Asha'), findsOneWidget);
      expect(find.text('Asked for a new place'), findsOneWidget);
      expect(find.text('Other Person'), findsNothing);

      final id = (await w.requests.incomingRequests('c2')).single.id;
      await tapVisible(tester, find.byKey(ValueKey('request-$id')));
      expect(find.text('Request from Asha'), findsOneWidget);
      await tapVisible(tester, find.byKey(const Key('request-add-place')));
      await fillNewPlace(tester, 'Library');
      expect(find.text('For Asha'), findsOneWidget);
      await tapVisible(tester, find.byKey(const Key('save-place')));

      expect(find.text('Library saved'), findsOneWidget);
      expect(find.text('Asha’s request is answered.'), findsOneWidget);
      expect(await labels(w, 't-asha'), contains('Library'));
      expect(await labels(w, 't-bina'), isNot(contains('Library')));
      expect(await w.requests.status('t-asha'), isA<ReadyToRequest>());
      expect(await w.requests.incomingRequests('c2'), isEmpty);
    });

    testWidgets('a request that cannot be closed is reported', (tester) async {
      final w = World();
      final requests = _RequestsThatCannotClose(w);
      await requests.sendRequest('t-asha');
      await start(tester, world: w, requests: requests);
      await openRequests(tester);
      final id = (await requests.incomingRequests('c1')).single.id;
      await tapVisible(tester, find.byKey(ValueKey('request-$id')));
      await tapVisible(tester, find.byKey(const Key('request-add-place')));
      await fillNewPlace(tester, 'Library');
      await tapVisible(tester, find.byKey(const Key('save-place')));
      expect(find.text('Library saved'), findsOneWidget);
      expect(
        find.text(
          'The place is saved, but the request is still open. You can close '
          'it from Place requests.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('is answered'), findsNothing);
      expect(await requests.incomingRequests('c1'), hasLength(1));
    });

    testWidgets('closing asks first and then closes', (tester) async {
      final w = World();
      await w.requests.sendRequest('t-asha');
      await start(tester, world: w);
      await openRequests(tester);
      final id = (await w.requests.incomingRequests('c1')).single.id;
      await tapVisible(tester, find.byKey(ValueKey('request-$id')));
      await tapVisible(tester, find.byKey(const Key('request-close')));
      expect(find.text('Close this request?'), findsOneWidget);
      expect(
        find.text('Asha can ask again later. No message is sent to Asha.'),
        findsOneWidget,
      );
      await tapVisible(tester, find.byKey(const Key('keep-request')));
      expect(find.text('Request from Asha'), findsOneWidget);
      expect(await w.requests.incomingRequests('c1'), hasLength(1));

      await tapVisible(tester, find.byKey(const Key('request-close')));
      await tapVisible(tester, find.byKey(const Key('confirm-close-request')));
      expect(find.text('Request closed'), findsOneWidget);
      expect(await w.requests.status('t-asha'), isA<ReadyToRequest>());
      await systemBack(tester);
      expect(find.byKey(const Key('no-requests')), findsOneWidget);
    });

    testWidgets('closing is refused after unlinking', (tester) async {
      final w = World();
      await w.requests.sendRequest('t-asha');
      await start(tester, world: w);
      await openRequests(tester);
      final id = (await w.requests.incomingRequests('c1')).single.id;
      await tapVisible(tester, find.byKey(ValueKey('request-$id')));
      await tapVisible(tester, find.byKey(const Key('request-close')));
      w.links.removeLink('c1', 't-asha');
      await tapVisible(tester, find.byKey(const Key('confirm-close-request')));
      expect(
        find.text(
          'You are no longer linked to this traveller. Nothing was changed.',
        ),
        findsOneWidget,
      );
      expect(find.text('Request closed'), findsNothing);
      expect(await w.requests.status('t-asha'), isA<RequestPending>());
    });

    testWidgets('another caretaker\'s request cannot be opened', (
      tester,
    ) async {
      final w = World();
      await w.requests.sendRequest('t-other');
      final id = (await w.requests.incomingRequests('c3')).single.id;
      await start(tester, world: w);
      go(tester, AppRoutePaths.caretakerRequest(id));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('request-not-open')), findsOneWidget);
      expect(find.text('Request from Other Person'), findsNothing);
      expect(find.byKey(const Key('request-close')), findsNothing);
    });
  });

  group('responsive and Nepali', () {
    for (final language in ['en', 'ne']) {
      testWidgets('$language place and request screens fit at 320 dp, 2x', (
        tester,
      ) async {
        final w = World();
        await w.requests.sendRequest('t-asha');
        await start(
          tester,
          world: w,
          language: language,
          size: narrowPhone,
          textScale: 2,
        );
        await openPlaces(tester);
        expect(tester.takeException(), isNull);
        await tapVisible(tester, find.byKey(const Key('add-place')));
        expect(tester.takeException(), isNull);
        await fillNewPlace(tester, 'Library');
        expect(tester.takeException(), isNull);
        await tapVisible(tester, find.byKey(const Key('save-place')));
        expect(tester.takeException(), isNull);
        await tapVisible(tester, find.byKey(const Key('view-places')));
        await tapVisible(
          tester,
          find.byKey(const ValueKey('place-t-asha-home')),
        );
        expect(tester.takeException(), isNull);
        await tapVisible(tester, find.byKey(const Key('remove-place')));
        expect(tester.takeException(), isNull);

        go(tester, AppRoutePaths.caretakerRequests);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final id = (await w.requests.incomingRequests('c1')).single.id;
        await tapVisible(tester, find.byKey(ValueKey('request-$id')));
        expect(tester.takeException(), isNull);
        final last = find.byKey(const Key('request-back'));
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
      await start(tester, language: 'ne');
      await openPlaces(tester);
      expect(find.text('सुरक्षित ठाउँहरू'), findsWidgets);
      expect(find.text('घर'), findsOneWidget);
      await tapVisible(tester, find.byKey(const Key('add-place')));
      await tapVisible(tester, find.byKey(const Key('add-place-continue')));
      expect(find.text('यो ठाउँलाई नाम दिनुहोस्।'), findsOneWidget);
      expect(find.text('अर्को ठाउँ'), findsOneWidget);
    });
  });
}
