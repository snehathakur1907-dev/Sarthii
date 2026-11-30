import '../models/signed_in_account.dart';
import '../models/user_role.dart';
import 'account_profile_service.dart';
import 'api_client.dart';

class ApiAccountProfileService implements AccountProfileService {
  const ApiAccountProfileService(this._client);

  final ApiClient _client;

  @override
  Future<SignedInAccount> profile() async =>
      _account((await _client.get('/api/profile'))['profile']);

  @override
  Future<SignedInAccount> updateDisplayName(String displayName) async =>
      _account(
        (await _client.patch(
          '/api/profile',
          body: {'displayName': displayName.trim()},
        ))['profile'],
      );

  @override
  Future<AccountPreferences> preferences() async => _preferences(
    (await _client.get('/api/profile/preferences'))['preferences'],
  );

  @override
  Future<AccountPreferences> updatePreferences({
    String? locale,
    bool? largeTextEnabled,
    bool? audioGuidanceEnabled,
    bool? smsUpdatesEnabled,
  }) async {
    final body = <String, Object?>{
      'locale': ?locale,
      'largeTextEnabled': ?largeTextEnabled,
      'audioGuidanceEnabled': ?audioGuidanceEnabled,
      'smsUpdatesEnabled': ?smsUpdatesEnabled,
    };
    if (body.isEmpty) return preferences();
    return _preferences(
      (await _client.patch(
        '/api/profile/preferences',
        body: body,
      ))['preferences'],
    );
  }

  static SignedInAccount _account(Object? value) {
    if (value is! Map) throw const ApiFailure(ApiErrorKind.serviceFailed);
    final id = value['id'];
    final roleName = value['role'];
    final displayName = value['displayName'];
    final email = value['email'];
    final mobile = value['mobile'];
    final role = UserRole.values
        .where((item) => item.name == roleName)
        .firstOrNull;
    if (id is! String ||
        role == null ||
        displayName is! String ||
        (email is! String && mobile is! String)) {
      throw const ApiFailure(ApiErrorKind.serviceFailed);
    }
    return SignedInAccount(
      id: id,
      role: role,
      name: displayName,
      identifier: email is String ? email : mobile as String,
    );
  }

  static AccountPreferences _preferences(Object? value) {
    if (value is! Map ||
        value['locale'] is! String ||
        value['largeTextEnabled'] is! bool ||
        value['audioGuidanceEnabled'] is! bool ||
        value['smsUpdatesEnabled'] is! bool) {
      throw const ApiFailure(ApiErrorKind.serviceFailed);
    }
    return AccountPreferences(
      locale: value['locale'] as String,
      largeTextEnabled: value['largeTextEnabled'] as bool,
      audioGuidanceEnabled: value['audioGuidanceEnabled'] as bool,
      smsUpdatesEnabled: value['smsUpdatesEnabled'] as bool,
    );
  }
}
