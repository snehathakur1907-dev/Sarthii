import 'package:shared_preferences/shared_preferences.dart';

import '../constants/preference_keys.dart';

class PreferencesService {
  const PreferencesService(this._preferences);

  final SharedPreferences _preferences;

  static const defaultLanguageCode = 'en';
  static const defaultLargeTextEnabled = false;

  /// Journey sharing starts on for linked caretakers (approved FD40); the
  /// traveller can turn the default off.
  static const defaultJourneySharing = true;

  /// SMS updates are off until a caretaker turns them on (and none can be
  /// sent yet).
  static const defaultSmsUpdates = false;

  static Future<PreferencesService> create() async =>
      PreferencesService(await SharedPreferences.getInstance());

  String get languageCode {
    final value = _preferences.get(PreferenceKeys.languageCode);
    return value == 'en' || value == 'ne'
        ? value as String
        : defaultLanguageCode;
  }

  bool get largeTextEnabled {
    final value = _preferences.get(PreferenceKeys.largeTextEnabled);
    return value is bool ? value : defaultLargeTextEnabled;
  }

  bool journeySharingDefault(String accountId) {
    final value = _preferences.get(
      PreferenceKeys.journeySharingDefault(accountId),
    );
    return value is bool ? value : defaultJourneySharing;
  }

  bool smsUpdates(String accountId) {
    final value = _preferences.get(PreferenceKeys.smsUpdates(accountId));
    return value is bool ? value : defaultSmsUpdates;
  }

  Future<void> saveJourneySharingDefault(String accountId, bool value) async {
    if (!await _preferences.setBool(
      PreferenceKeys.journeySharingDefault(accountId),
      value,
    )) {
      throw StateError('Could not save journey-sharing preference');
    }
  }

  Future<void> saveSmsUpdates(String accountId, bool value) async {
    if (!await _preferences.setBool(
      PreferenceKeys.smsUpdates(accountId),
      value,
    )) {
      throw StateError('Could not save SMS preference');
    }
  }

  Future<void> saveLanguageCode(String value) async {
    if (value != 'en' && value != 'ne') {
      throw ArgumentError.value(value, 'value', 'Use en or ne');
    }
    if (!await _preferences.setString(PreferenceKeys.languageCode, value)) {
      throw StateError('Could not save language preference');
    }
  }

  Future<void> saveLargeTextEnabled(bool value) async {
    if (!await _preferences.setBool(PreferenceKeys.largeTextEnabled, value)) {
      throw StateError('Could not save text-size preference');
    }
  }
}
