/// Non-sensitive settings only. Authentication values belong in secure storage.
abstract final class PreferenceKeys {
  static const languageCode = 'language_code';
  static const largeTextEnabled = 'large_text_enabled';

  /// Per-account settings (3H.3), keyed by the account id so one person's
  /// choice never applies to another account on the same phone.
  static String journeySharingDefault(String accountId) =>
      'journey_sharing_default.$accountId';
  static String smsUpdates(String accountId) => 'sms_updates.$accountId';
}
