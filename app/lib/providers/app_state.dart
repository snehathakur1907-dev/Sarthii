import 'package:flutter/foundation.dart';

import '../services/preferences_service.dart';

/// Stores preferences; the root app applies language and retains route state.
class AppState extends ChangeNotifier {
  AppState({this.preferences});

  final PreferencesService? preferences;
  String _languageCode = PreferencesService.defaultLanguageCode;
  bool _largeTextEnabled = PreferencesService.defaultLargeTextEnabled;
  bool _languageSaveFailed = false;
  Future<void> _languageWrites = Future<void>.value();
  int _latestLanguageChange = 0;
  bool _disposed = false;

  String get languageCode => _languageCode;
  bool get largeTextEnabled => _largeTextEnabled;
  bool get languageSaveFailed => _languageSaveFailed;

  void loadPreferences() {
    final storedPreferences = preferences;
    if (storedPreferences == null) return;
    final languageCode = storedPreferences.languageCode;
    final largeTextEnabled = storedPreferences.largeTextEnabled;
    if (languageCode == _languageCode &&
        largeTextEnabled == _largeTextEnabled) {
      return;
    }
    _languageCode = languageCode;
    _largeTextEnabled = largeTextEnabled;
    notifyListeners();
  }

  Future<bool> setLanguagePreference(String value) async {
    if (value != 'en' && value != 'ne') {
      throw ArgumentError.value(value, 'value', 'Use en or ne');
    }
    if (value == _languageCode && !_languageSaveFailed) {
      await _languageWrites;
      return !_languageSaveFailed;
    }

    // Show the chosen language immediately, while serializing disk writes.
    _languageCode = value;
    _languageSaveFailed = false;
    final changeId = ++_latestLanguageChange;
    notifyListeners();

    final write = _languageWrites.then((_) async {
      try {
        await preferences?.saveLanguageCode(value);
        return true;
      } catch (_) {
        return false;
      }
    });
    _languageWrites = write.then((_) {});
    final saved = await write;
    if (!saved && changeId == _latestLanguageChange && !_disposed) {
      _languageSaveFailed = true;
      notifyListeners();
    }
    return saved;
  }

  /// Saves the text-size choice; false when it could not be saved (the
  /// shown setting then stays as it was).
  Future<bool> setLargeTextEnabled(bool value) async {
    if (value == _largeTextEnabled) return true;
    try {
      await preferences?.saveLargeTextEnabled(value);
    } catch (_) {
      return false;
    }
    _largeTextEnabled = value;
    notifyListeners();
    return true;
  }

  // Per-account settings (3H.3). Kept in the same preference store, keyed by
  // account id; held in memory when there is no store (tests).
  final Map<String, bool> _sharingDefaults = {};
  final Map<String, bool> _smsUpdates = {};

  /// Whether this traveller's new journeys start with sharing on.
  bool journeySharingDefault(String accountId) =>
      _sharingDefaults[accountId] ??
      preferences?.journeySharingDefault(accountId) ??
      PreferencesService.defaultJourneySharing;

  /// This caretaker's SMS preference (stored only; nothing is sent yet).
  bool smsUpdates(String accountId) =>
      _smsUpdates[accountId] ??
      preferences?.smsUpdates(accountId) ??
      PreferencesService.defaultSmsUpdates;

  Future<bool> setJourneySharingDefault(String accountId, bool value) =>
      _saveAccountSetting(
        _sharingDefaults,
        accountId,
        value,
        (p) => p.saveJourneySharingDefault(accountId, value),
      );

  Future<bool> setSmsUpdates(String accountId, bool value) =>
      _saveAccountSetting(
        _smsUpdates,
        accountId,
        value,
        (p) => p.saveSmsUpdates(accountId, value),
      );

  Future<bool> _saveAccountSetting(
    Map<String, bool> cache,
    String accountId,
    bool value,
    Future<void> Function(PreferencesService) save,
  ) async {
    final store = preferences;
    try {
      if (store != null) await save(store);
    } catch (_) {
      return false;
    }
    cache[accountId] = value;
    if (!_disposed) notifyListeners();
    return true;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
