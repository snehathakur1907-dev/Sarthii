import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sarthi/config/app_config.dart';
import 'package:sarthi/models/saved_place.dart';
import 'package:sarthi/models/user_role.dart';
import 'package:sarthi/services/account_link_service.dart';
import 'package:sarthi/services/api_account_link_service.dart';
import 'package:sarthi/services/api_account_profile_service.dart';
import 'package:sarthi/services/api_auth_service.dart';
import 'package:sarthi/services/api_client.dart';
import 'package:sarthi/services/api_place_request_service.dart';
import 'package:sarthi/services/api_places_service.dart';
import 'package:sarthi/services/api_route_service.dart';
import 'package:sarthi/services/auth_service.dart';
import 'package:sarthi/services/backend_session_service.dart';
import 'package:sarthi/services/place_request_service.dart';
import 'package:sarthi/services/places_service.dart';
import 'package:sarthi/services/secure_token_store.dart';

import 'application_foundation_test.dart' show FakeSecureStorage;

/// Actual Flutter-adapter -> Express -> MySQL acceptance gate for Phases 5
/// and 6. It is opt-in so the normal suite stays deterministic and needs no
/// local database credentials.
void main() {
  final enabled =
      Platform.environment['SARTHI_RUN_LIVE_FEATURE_TESTS'] == 'true';

  test(
    'profiles, linking, destinations, requests and routes use actual HTTP',
    () async {
      final baseUrl =
          Platform.environment['SARTHI_FEATURE_TEST_BASE_URL'] ??
          'http://localhost:3000';
      final config = AppConfig(
        apiBaseUrl: baseUrl,
        isProduction: false,
        mode: AppMode.development,
      );
      final travellerClient = ApiClient(config);
      final caretakerClient = ApiClient(config);
      addTearDown(travellerClient.dispose);
      addTearDown(caretakerClient.dispose);
      final travellerAuth = ApiAuthService(
        travellerClient,
        SecureTokenStore(backend: FakeSecureStorage()),
      );
      final caretakerAuth = ApiAuthService(
        caretakerClient,
        SecureTokenStore(backend: FakeSecureStorage()),
      );
      final stamp = DateTime.now().microsecondsSinceEpoch;
      final travellerEmail = 'features-traveller-$stamp@example.com';
      final caretakerEmail = 'features-caretaker-$stamp@example.com';
      final mobileDigits = '$stamp'.substring('$stamp'.length - 8);
      const password = 'calm river bus journey 2026';

      expect(
        await travellerAuth.register(
          role: UserRole.traveller,
          name: 'Live Traveller',
          email: travellerEmail,
          mobile: '98$mobileDigits',
          password: password,
        ),
        isA<RegisterSuccess>(),
      );
      expect(
        await caretakerAuth.register(
          role: UserRole.caretaker,
          name: 'Live Caretaker',
          email: caretakerEmail,
          mobile: '97$mobileDigits',
          password: password,
        ),
        isA<RegisterSuccess>(),
      );
      final travellerSignIn = await travellerAuth.signIn(
        role: UserRole.traveller,
        identifier: travellerEmail,
        password: password,
      );
      final caretakerSignIn = await caretakerAuth.signIn(
        role: UserRole.caretaker,
        identifier: caretakerEmail,
        password: password,
      );
      expect(travellerSignIn, isA<SignInSuccess>());
      expect(caretakerSignIn, isA<SignInSuccess>());
      final traveller = (travellerSignIn as SignInSuccess).account;
      final caretaker = (caretakerSignIn as SignInSuccess).account;

      final profile = ApiAccountProfileService(travellerClient);
      expect((await profile.profile()).id, traveller.id);
      expect(
        (await profile.updateDisplayName('Live Updated Traveller')).name,
        'Live Updated Traveller',
      );
      final preferences = await profile.updatePreferences(
        locale: 'ne',
        largeTextEnabled: true,
        audioGuidanceEnabled: true,
      );
      expect(preferences.locale, 'ne');
      expect(preferences.largeTextEnabled, isTrue);

      final travellerLinks = ApiAccountLinkService(travellerClient);
      final caretakerLinks = ApiAccountLinkService(caretakerClient);
      final codeResult = await travellerLinks.createCode(traveller);
      expect(codeResult, isA<LinkCodeCreated>());
      final code = (codeResult as LinkCodeCreated).code.code;
      final requestResult = await caretakerLinks.requestLink(
        caretaker: caretaker,
        code: code.toLowerCase().replaceAll('-', ' '),
      );
      expect(requestResult, isA<LinkRequestSent>());
      final pending = await travellerLinks.pendingForTraveller(traveller.id);
      expect(pending, hasLength(1));
      expect(
        await travellerLinks.approve(
          traveller: traveller,
          linkId: pending.single.id,
        ),
        isA<LinkApproved>(),
      );
      expect(await travellerLinks.linkedCaretakers(traveller.id), hasLength(1));
      expect(await caretakerLinks.linkedTravellers(caretaker.id), hasLength(1));

      final caretakerPlaces = ApiPlacesService(caretakerClient);
      final travellerPlaces = ApiPlacesService(travellerClient);
      final home = await caretakerPlaces.addPlace(
        caretakerId: caretaker.id,
        travellerId: traveller.id,
        draft: const PlaceDraft(kind: PlaceKind.home),
      );
      final destination = await caretakerPlaces.addPlace(
        caretakerId: caretaker.id,
        travellerId: traveller.id,
        draft: const PlaceDraft(kind: PlaceKind.other, name: 'Library'),
      );
      expect(home, isA<PlaceSaved>());
      expect(destination, isA<PlaceSaved>());
      final destinationPlace = (destination as PlaceSaved).place;
      expect(await travellerPlaces.savedPlaces(traveller.id), hasLength(2));
      expect(
        await caretakerPlaces.updatePlace(
          caretakerId: caretaker.id,
          travellerId: traveller.id,
          placeId: destinationPlace.id,
          draft: const PlaceDraft(
            kind: PlaceKind.other,
            name: 'Community Library',
          ),
        ),
        isA<PlaceSaved>(),
      );
      final search = await caretakerPlaces.searchPlaces(
        caretakerId: caretaker.id,
        travellerId: traveller.id,
        query: 'community',
      );
      expect(search.map((place) => place.id), contains(destinationPlace.id));

      final routes = ApiRouteService(travellerClient, () => 'ne');
      expect(
        await routes.routesTo(
          travellerId: traveller.id,
          placeId: destinationPlace.id,
        ),
        isEmpty,
        reason: 'a fresh database has no verified route for this pair',
      );
      expect(
        await caretakerPlaces.removePlace(
          caretakerId: caretaker.id,
          travellerId: traveller.id,
          placeId: destinationPlace.id,
        ),
        isA<PlaceRemoved>(),
      );
      expect(await travellerPlaces.savedPlaces(traveller.id), hasLength(1));

      final travellerRequests = ApiPlaceRequestService(travellerClient);
      final caretakerRequests = ApiPlaceRequestService(caretakerClient);
      final requestStatus = await travellerRequests.status(traveller.id);
      expect(requestStatus, isA<ReadyToRequest>());
      final target = requestStatus as ReadyToRequest;
      expect(
        await travellerRequests.sendRequest(
          traveller.id,
          targetLinkId: target.linkId,
          requestText: 'Please add the support centre',
        ),
        isA<PlaceRequestSent>(),
      );
      final incoming = await caretakerRequests.incomingRequests(caretaker.id);
      expect(incoming, hasLength(1));
      final fulfilled = await caretakerRequests.fulfillRequest(
        caretakerId: caretaker.id,
        requestId: incoming.single.id,
        draft: const PlaceDraft(kind: PlaceKind.centre),
      );
      expect(fulfilled.resolution, isA<PlaceRequestResolved>());
      expect(fulfilled.place?.kind, PlaceKind.centre);
      expect(await travellerPlaces.savedPlaces(traveller.id), hasLength(2));

      expect(await travellerAuth.restoreSession(), isA<SessionRestored>());
      expect(
        await travellerLinks.unlink(account: traveller, otherId: caretaker.id),
        isA<Unlinked>(),
      );
      expect(await travellerLinks.linkedCaretakers(traveller.id), isEmpty);
      await expectLater(
        caretakerPlaces.placesForCaretaker(
          caretakerId: caretaker.id,
          travellerId: traveller.id,
        ),
        throwsA(isA<PlacesAccessDeniedException>()),
      );

      await travellerAuth.signOut();
      await caretakerAuth.signOut();
    },
    skip: enabled ? false : 'Set SARTHI_RUN_LIVE_FEATURE_TESTS=true.',
  );
}
