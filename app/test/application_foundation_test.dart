import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarthi/config/app_config.dart';
import 'package:sarthi/constants/preference_keys.dart';
import 'package:sarthi/l10n/generated/app_localizations.dart';
import 'package:sarthi/providers/app_state.dart';
import 'package:sarthi/services/api_client.dart';
import 'package:sarthi/services/preferences_service.dart';
import 'package:sarthi/services/secure_token_store.dart';
import 'package:sarthi/utils/api_error_labels.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeSecureStorage implements SecureStorageBackend {
  final values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    values.remove(key);
  }
}

void main() {
  test('AppState notifies only when a setting changes', () async {
    final state = AppState();
    addTearDown(state.dispose);
    var notifications = 0;
    state.addListener(() => notifications++);

    expect(state.languageCode, 'en');
    expect(state.largeTextEnabled, false);
    await state.setLargeTextEnabled(true);
    await state.setLargeTextEnabled(true);
    await state.setLanguagePreference('ne');

    expect(state.largeTextEnabled, true);
    expect(state.languageCode, 'ne');
    expect(notifications, 2);
  });

  test('preferences persist non-sensitive settings', () async {
    SharedPreferences.setMockInitialValues({});
    final service = await PreferencesService.create();
    await service.saveLargeTextEnabled(true);
    await service.saveLanguageCode('ne');

    final reopened = await PreferencesService.create();
    expect(reopened.largeTextEnabled, true);
    expect(reopened.languageCode, 'ne');

    final state = AppState(preferences: reopened)..loadPreferences();
    addTearDown(state.dispose);
    expect(state.largeTextEnabled, true);
    expect(state.languageCode, 'ne');
    await state.setLargeTextEnabled(false);
    expect(reopened.largeTextEnabled, false);
  });

  test('missing or invalid preferences use safe defaults', () async {
    SharedPreferences.setMockInitialValues({});
    var service = await PreferencesService.create();
    expect(service.languageCode, PreferencesService.defaultLanguageCode);
    expect(
      service.largeTextEnabled,
      PreferencesService.defaultLargeTextEnabled,
    );

    SharedPreferences.setMockInitialValues({
      PreferenceKeys.languageCode: 'unsupported',
      PreferenceKeys.largeTextEnabled: 'yes',
    });
    service = await PreferencesService.create();
    expect(service.languageCode, 'en');
    expect(service.largeTextEnabled, false);
    expect(() => service.saveLanguageCode('unsupported'), throwsArgumentError);
  });

  test('secure token store uses a mocked backend', () async {
    final backend = FakeSecureStorage();
    final store = SecureTokenStore(backend: backend);

    expect(await store.readAccessToken(), isNull);
    await store.saveAccessToken('test-only-token');
    expect(backend.values.keys, contains(SecureTokenStore.accessTokenKey));
    expect(await store.readAccessToken(), 'test-only-token');
    await store.deleteAccessToken();
    expect(await store.readAccessToken(), isNull);
    expect(() => store.saveAccessToken(''), throwsArgumentError);
  });

  test('environment config accepts local debug and HTTPS production', () {
    final local = AppConfig(
      apiBaseUrl: AppConfig.localApiBaseUrl,
      isProduction: false,
    );
    expect(local.apiBaseUrl, 'http://localhost:3000');
    expect(
      AppConfig.fromEnvironment().apiBaseUrl,
      AppConfig.environmentApiBaseUrl,
    );

    final production = AppConfig(
      apiBaseUrl: 'https://api.example.org/v1',
      isProduction: true,
    );
    expect(production.apiBaseUrl, 'https://api.example.org/v1');
    expect(
      () => AppConfig(apiBaseUrl: 'http://localhost:3000', isProduction: true),
      throwsStateError,
    );
    expect(
      () => AppConfig(apiBaseUrl: 'ftp://example.org', isProduction: false),
      throwsFormatException,
    );
    expect(
      () => AppConfig(
        apiBaseUrl: 'https://user:pass@example.org',
        isProduction: true,
      ),
      throwsFormatException,
    );
  });

  test('Dio client is configured without making requests', () {
    final client = ApiClient(
      AppConfig(apiBaseUrl: 'https://api.example.org', isProduction: true),
    );
    addTearDown(client.dispose);

    expect(client.dio.options.baseUrl, 'https://api.example.org');
    expect(client.dio.options.connectTimeout, const Duration(seconds: 10));
    expect(client.dio.options.receiveTimeout, const Duration(seconds: 15));
    ApiErrorKind kindOf(DioExceptionType type) => ApiFailure.fromDio(
      DioException(
        requestOptions: RequestOptions(path: '/'),
        type: type,
      ),
    ).kind;
    expect(kindOf(DioExceptionType.connectionTimeout), ApiErrorKind.timeout);
    expect(kindOf(DioExceptionType.receiveTimeout), ApiErrorKind.timeout);
    expect(kindOf(DioExceptionType.connectionError), ApiErrorKind.noConnection);
    expect(kindOf(DioExceptionType.cancel), ApiErrorKind.cancelled);
    expect(kindOf(DioExceptionType.badCertificate), ApiErrorKind.serviceFailed);
    expect(kindOf(DioExceptionType.unknown), ApiErrorKind.unknown);
  });

  test('network error wording follows the app language', () async {
    final en = await AppLocalizations.delegate.load(const Locale('en'));
    final ne = await AppLocalizations.delegate.load(const Locale('ne'));
    for (final kind in ApiErrorKind.values) {
      final english = apiErrorMessage(en, kind);
      final nepali = apiErrorMessage(ne, kind);
      expect(english, isNotEmpty);
      expect(nepali, isNot(english), reason: '$kind has no Nepali text');
      // No technical detail reaches the user.
      expect(english, isNot(contains('http')));
      expect(english, isNot(contains('Dio')));
    }
  });
}
