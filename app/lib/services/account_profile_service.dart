import '../models/signed_in_account.dart';

class AccountPreferences {
  const AccountPreferences({
    required this.locale,
    required this.largeTextEnabled,
    required this.audioGuidanceEnabled,
    required this.smsUpdatesEnabled,
  });

  final String locale;
  final bool largeTextEnabled;
  final bool audioGuidanceEnabled;
  final bool smsUpdatesEnabled;
}

abstract interface class AccountProfileService {
  Future<SignedInAccount> profile();

  Future<SignedInAccount> updateDisplayName(String displayName);

  Future<AccountPreferences> preferences();

  Future<AccountPreferences> updatePreferences({
    String? locale,
    bool? largeTextEnabled,
    bool? audioGuidanceEnabled,
    bool? smsUpdatesEnabled,
  });
}

class LocalAccountProfileService implements AccountProfileService {
  const LocalAccountProfileService();

  @override
  Future<SignedInAccount> profile() =>
      Future.error(const AccountProfileUnavailableException());

  @override
  Future<SignedInAccount> updateDisplayName(String displayName) =>
      Future.error(const AccountProfileUnavailableException());

  @override
  Future<AccountPreferences> preferences() =>
      Future.error(const AccountProfileUnavailableException());

  @override
  Future<AccountPreferences> updatePreferences({
    String? locale,
    bool? largeTextEnabled,
    bool? audioGuidanceEnabled,
    bool? smsUpdatesEnabled,
  }) => Future.error(const AccountProfileUnavailableException());
}

class AccountProfileUnavailableException implements Exception {
  const AccountProfileUnavailableException();
}
