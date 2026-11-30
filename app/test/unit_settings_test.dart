import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarthi/constants/preference_keys.dart';
import 'package:sarthi/providers/app_state.dart';
import 'package:sarthi/services/preferences_service.dart';
import 'package:sarthi/theme/larger_text_scaler.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FailingPreferences extends PreferencesService {
  _FailingPreferences(super.preferences);

  @override
  Future<void> saveLargeTextEnabled(bool value) =>
      Future.error(StateError('disk full'));

  @override
  Future<void> saveJourneySharingDefault(String accountId, bool value) =>
      Future.error(StateError('disk full'));

  @override
  Future<void> saveSmsUpdates(String accountId, bool value) =>
      Future.error(StateError('disk full'));
}

Future<AppState> restart() async =>
    AppState(preferences: await PreferencesService.create())..loadPreferences();

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Large text scaler', () {
    test('adds 20% to the phone setting', () {
      const scaler = LargerTextScaler(TextScaler.noScaling);
      expect(scaler.scale(24), closeTo(28.8, 0.001));
    });

    test('never makes text smaller than the phone asks for', () {
      for (final phone in [0.85, 1.0, 1.3, 1.5, 2.0, 2.5, 3.0]) {
        final scaler = LargerTextScaler(TextScaler.linear(phone));
        for (final size in [14.0, 24.0, 36.0]) {
          expect(
            scaler.scale(size),
            greaterThanOrEqualTo(size * phone - 0.0001),
            reason: '$phone × $size',
          );
        }
      }
    });

    test('does not add to scaling already at 2× or more', () {
      expect(LargerTextScaler(TextScaler.linear(2)).scale(24), 48);
      expect(LargerTextScaler(TextScaler.linear(3)).scale(24), 72);
      expect(
        LargerTextScaler(TextScaler.linear(1.8)).scale(24),
        closeTo(48, 0.001),
      );
    });
  });

  group('settings persistence', () {
    test('defaults: standard text, sharing on, SMS off', () async {
      final state = await restart();
      expect(state.largeTextEnabled, isFalse);
      expect(state.journeySharingDefault('t1'), isTrue);
      expect(state.smsUpdates('c1'), isFalse);
    });

    test(
      'language, text size and account settings survive a restart',
      () async {
        final first = await restart();
        await first.setLanguagePreference('ne');
        expect(await first.setLargeTextEnabled(true), isTrue);
        expect(await first.setJourneySharingDefault('t1', false), isTrue);
        expect(await first.setSmsUpdates('c1', true), isTrue);
        first.dispose();

        final second = await restart();
        expect(second.languageCode, 'ne');
        expect(second.largeTextEnabled, isTrue);
        expect(second.journeySharingDefault('t1'), isFalse);
        expect(second.smsUpdates('c1'), isTrue);
      },
    );

    test('one account’s settings never apply to another', () async {
      final state = await restart();
      await state.setJourneySharingDefault('t1', false);
      await state.setSmsUpdates('c1', true);
      expect(state.journeySharingDefault('t2'), isTrue);
      expect(state.smsUpdates('c2'), isFalse);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(PreferenceKeys.journeySharingDefault('t1')), false);
      expect(prefs.getBool(PreferenceKeys.journeySharingDefault('t2')), isNull);
      expect(prefs.getBool(PreferenceKeys.smsUpdates('c2')), isNull);
    });

    test('a failed save reports false and keeps the old value', () async {
      final state = AppState(
        preferences: _FailingPreferences(await SharedPreferences.getInstance()),
      );
      expect(await state.setLargeTextEnabled(true), isFalse);
      expect(state.largeTextEnabled, isFalse);
      expect(await state.setJourneySharingDefault('t1', false), isFalse);
      expect(state.journeySharingDefault('t1'), isTrue);
      expect(await state.setSmsUpdates('c1', true), isFalse);
      expect(state.smsUpdates('c1'), isFalse);
    });

    test('stored values of the wrong type fall back to defaults', () async {
      SharedPreferences.setMockInitialValues({
        PreferenceKeys.journeySharingDefault('t1'): 'no',
        PreferenceKeys.smsUpdates('c1'): 1,
      });
      final state = await restart();
      expect(state.journeySharingDefault('t1'), isTrue);
      expect(state.smsUpdates('c1'), isFalse);
    });
  });
}
