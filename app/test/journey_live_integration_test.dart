import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sarthi/config/app_config.dart';
import 'package:sarthi/models/travel_route.dart';
import 'package:sarthi/models/user_role.dart';
import 'package:sarthi/services/api_auth_service.dart';
import 'package:sarthi/services/api_client.dart';
import 'package:sarthi/services/api_journey_service.dart';
import 'package:sarthi/services/api_places_service.dart';
import 'package:sarthi/services/api_route_service.dart';
import 'package:sarthi/services/auth_service.dart';
import 'package:sarthi/services/journey_lifecycle_service.dart';
import 'package:sarthi/services/secure_token_store.dart';

import 'application_foundation_test.dart' show FakeSecureStorage;

/// Actual Flutter journey adapter -> Express -> MySQL acceptance gate. The
/// backend journey acceptance suite creates its isolated verified fixture.
void main() {
  final enabled =
      Platform.environment['SARTHI_RUN_LIVE_JOURNEY_TESTS'] == 'true';

  test(
    'journey lifecycle, consent, monitoring and history use actual HTTP',
    () async {
      final baseUrl =
          Platform.environment['SARTHI_JOURNEY_TEST_BASE_URL'] ??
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
      const password = 'calm river window garden';
      final travellerSignIn = await travellerAuth.signIn(
        role: UserRole.traveller,
        identifier: 'phase7.traveller@journey.sarthi.invalid',
        password: password,
      );
      final caretakerSignIn = await caretakerAuth.signIn(
        role: UserRole.caretaker,
        identifier: 'phase7.caretaker@journey.sarthi.invalid',
        password: password,
      );
      expect(travellerSignIn, isA<SignInSuccess>());
      expect(caretakerSignIn, isA<SignInSuccess>());
      final traveller = (travellerSignIn as SignInSuccess).account;
      final caretaker = (caretakerSignIn as SignInSuccess).account;

      final places = await ApiPlacesService(travellerClient)
          .savedPlaces(traveller.id);
      final destination = places.singleWhere(
        (place) => place.name == 'Phase 7 Test Centre',
      );
      final routes = await ApiRouteService(
        travellerClient,
        () => 'ne',
      ).routesTo(travellerId: traveller.id, placeId: destination.id);
      expect(routes, hasLength(1));
      expect(routes.single.steps.first.instruction, contains('परीक्षण'));

      final travellerJourneys = ApiJourneyService(travellerClient, () => 'ne');
      final caretakerJourneys = ApiJourneyService(caretakerClient, () => 'en');
      final plan = JourneyPlan(
        place: destination,
        route: routes.single,
        destinationName: destination.name!,
      );
      final started = await travellerJourneys.start(
        plan: plan,
        sharing: true,
        idempotencyKey: travellerJourneys.newIdempotencyKey(),
      );
      expect(started.currentStep, 0);
      expect((await travellerJourneys.restoreCurrent())?.id, started.id);
      expect(
        (await caretakerJourneys.currentJourney(
          caretakerId: caretaker.id,
          travellerId: traveller.id,
        ))?.id,
        started.id,
      );

      await travellerJourneys.recordEvent(
        journeyId: started.id,
        eventType: 'step_completed',
        stepIndex: 0,
        idempotencyKey: travellerJourneys.newIdempotencyKey(),
      );
      expect((await travellerJourneys.restoreCurrent())?.currentStep, 1);
      await travellerJourneys.recordEvent(
        journeyId: started.id,
        eventType: 'paused',
        idempotencyKey: travellerJourneys.newIdempotencyKey(),
      );
      expect(
        (await travellerJourneys.restoreCurrent())?.status,
        JourneyLifecycleStatus.paused,
      );
      await travellerJourneys.setSharing(started.id, false);
      expect(
        await caretakerJourneys.currentJourney(
          caretakerId: caretaker.id,
          travellerId: traveller.id,
        ),
        isNull,
      );
      await travellerJourneys.setSharing(started.id, true);
      await travellerJourneys.recordEvent(
        journeyId: started.id,
        eventType: 'ended',
        idempotencyKey: travellerJourneys.newIdempotencyKey(),
      );
      expect(await travellerJourneys.restoreCurrent(), isNull);
      expect(
        (await travellerJourneys.recentTrips(traveller.id))
            .map((trip) => trip.id),
        contains(started.id),
      );
      expect(
        (await caretakerJourneys.tripsForCaretaker(
          caretakerId: caretaker.id,
          travellerId: traveller.id,
        )).map((trip) => trip.id),
        contains(started.id),
      );
    },
    skip: enabled ? false : 'Set SARTHI_RUN_LIVE_JOURNEY_TESTS=true.',
  );
}
