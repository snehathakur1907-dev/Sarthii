import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sarthi/config/app_config.dart';
import 'package:sarthi/models/user_role.dart';
import 'package:sarthi/services/api_auth_service.dart';
import 'package:sarthi/services/auth_api.dart';
import 'package:sarthi/services/api_client.dart';
import 'package:sarthi/services/auth_service.dart';
import 'package:sarthi/services/backend_session_service.dart';
import 'package:sarthi/services/secure_token_store.dart';

import 'application_foundation_test.dart' show FakeSecureStorage;

/// Actual HTTP/MySQL integration gate. It is deliberately opt-in so the
/// ordinary Flutter suite stays deterministic and credential-free.
void main() {
  final enabled = Platform.environment['SARTHI_RUN_LIVE_AUTH_TESTS'] == 'true';
  test('register, sign in, me restore and logout over actual HTTP', () async {
    final baseUrl =
        Platform.environment['SARTHI_AUTH_TEST_BASE_URL'] ??
        'http://localhost:3000';
    final client = ApiClient(
      AppConfig(
        apiBaseUrl: baseUrl,
        isProduction: false,
        mode: AppMode.development,
      ),
    );
    addTearDown(client.dispose);
    final storage = FakeSecureStorage();
    final service = ApiAuthService(client, SecureTokenStore(backend: storage));
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final email = 'flutter-auth-$stamp@example.com';
    const passphrase = 'calm river bus journey 2026';

    expect(
      await service.register(
        role: UserRole.traveller,
        name: 'Flutter Integration Traveller',
        email: email,
        mobile: '98${'$stamp'.substring('$stamp'.length - 8)}',
        password: passphrase,
      ),
      isA<RegisterSuccess>(),
    );
    expect(storage.values, isEmpty, reason: 'registration stays signed out');
    expect(
      await service.signIn(
        role: UserRole.traveller,
        identifier: email.toUpperCase(),
        password: passphrase,
      ),
      isA<SignInSuccess>(),
    );
    expect(await service.restoreSession(), isA<SessionRestored>());
    final stored = await SecureTokenStore(backend: storage).readSession();
    final rotated = await AuthApi(client).refresh(stored!.refreshToken);
    expect(rotated.refreshToken, isNot(stored.refreshToken));
    await service.signOut();
    expect(storage.values, isEmpty);
    expect(await service.restoreSession(), isA<NoStoredSession>());
  }, skip: enabled ? false : 'Set SARTHI_RUN_LIVE_AUTH_TESTS=true.');
}
