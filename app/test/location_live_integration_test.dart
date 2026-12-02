import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sarthi/config/app_config.dart';
import 'package:sarthi/models/live_location.dart';
import 'package:sarthi/models/user_role.dart';
import 'package:sarthi/services/api_auth_service.dart';
import 'package:sarthi/services/api_client.dart';
import 'package:sarthi/services/api_journey_service.dart';
import 'package:sarthi/services/api_live_location_service.dart';
import 'package:sarthi/services/auth_service.dart';
import 'package:sarthi/services/secure_token_store.dart';

import 'application_foundation_test.dart' show FakeSecureStorage;

/// Actual Flutter Socket.IO adapter -> Express -> MySQL acceptance gate. The
/// backend location suite creates the isolated active shared fixture first.
void main() {
  final enabled =
      Platform.environment['SARTHI_RUN_LIVE_LOCATION_TESTS'] == 'true';

  test(
    'caretaker receives an authorized MySQL-backed location over Socket.IO',
    () async {
      final baseUrl =
          Platform.environment['SARTHI_LOCATION_TEST_BASE_URL'] ??
          'http://localhost:3000';
      final config = AppConfig(
        apiBaseUrl: baseUrl,
        isProduction: false,
        mode: AppMode.development,
      );
      final travellerClient = ApiClient(config);
      final caretakerClient = ApiClient(config);
      final liveLocations = ApiLiveLocationService(
        caretakerClient,
        config,
        () => 'en',
      );
      addTearDown(travellerClient.dispose);
      addTearDown(caretakerClient.dispose);
      addTearDown(liveLocations.dispose);
      const password = 'calm river window garden';
      final travellerSignIn =
          await ApiAuthService(
            travellerClient,
            SecureTokenStore(backend: FakeSecureStorage()),
          ).signIn(
            role: UserRole.traveller,
            identifier: 'phase8.traveller@location.sarthi.invalid',
            password: password,
          );
      final caretakerSignIn =
          await ApiAuthService(
            caretakerClient,
            SecureTokenStore(backend: FakeSecureStorage()),
          ).signIn(
            role: UserRole.caretaker,
            identifier: 'phase8.caretaker-one@location.sarthi.invalid',
            password: password,
          );
      expect(travellerSignIn, isA<SignInSuccess>());
      expect(caretakerSignIn, isA<SignInSuccess>());
      final traveller = (travellerSignIn as SignInSuccess).account;
      final journey = await ApiJourneyService(
        travellerClient,
        () => 'en',
      ).restoreCurrent();
      expect(journey, isNotNull);

      final received = Completer<LiveLocation>();
      final ready = Completer<void>();
      final subscription = liveLocations.locations.listen((location) {
        if (!ready.isCompleted) ready.complete();
        if (location != null && !received.isCompleted) {
          received.complete(location);
        }
      });
      addTearDown(subscription.cancel);
      await liveLocations.watchTraveller(traveller.id);
      await ready.future.timeout(const Duration(seconds: 5));
      final observedAt = DateTime.now().toUtc().toIso8601String();
      await travellerClient.post(
        '/api/locations/journeys/${journey!.id}',
        body: {
          'latitude': 27.7172,
          'longitude': 85.324,
          'accuracyMetres': 7.5,
          'observedAt': observedAt,
        },
      );
      final location = await received.future.timeout(
        const Duration(seconds: 5),
      );
      expect(location.journeyId, journey.id);
      expect(location.latitude, 27.7172);
      expect(location.longitude, 85.324);
      expect(location.accuracyMetres, 7.5);
    },
    skip: enabled ? false : 'Set SARTHI_RUN_LIVE_LOCATION_TESTS=true.',
  );
}
