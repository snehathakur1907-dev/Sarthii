import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sarthi/constants/preference_keys.dart';
import 'package:sarthi/l10n/generated/app_localizations.dart';
import 'package:sarthi/providers/app_state.dart';
import 'package:sarthi/services/preferences_service.dart';
import 'package:sarthi/theme/app_spacing.dart';
import 'package:sarthi/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Narrow phone used for the overflow checks required by the component guide.
const narrowPhone = Size(320, 640);

/// Width of the Figma reference frame.
const figmaPhone = Size(440, 956);

/// Loads the bundled Inter and Noto Sans Devanagari fonts so responsive
/// layout decisions are tested with real glyph widths, not the test font.
/// Call from `setUpAll`; see `test/widgets/flutter_test_config.dart`.
Future<void> loadSarthiFonts() async {
  Future<ByteData> read(String path) async =>
      ByteData.sublistView(await File(path).readAsBytes());
  await (FontLoader(
    'Inter',
  )..addFont(read('assets/fonts/InterVariable.ttf'))).load();
  await (FontLoader(
    'Noto Sans Devanagari',
  )..addFont(read('assets/fonts/NotoSansDevanagari.ttf'))).load();
}

/// Pumps [child] with the app theme, both localizations and a Provider
/// [AppState] backed by in-memory preferences. Returns the state.
///
/// [screen] true means [child] builds its own Scaffold; otherwise it is placed
/// in a padded scrolling page like a real screen's content area.
Future<AppState> pumpSarthi(
  WidgetTester tester,
  Widget child, {
  String language = 'en',
  Size size = figmaPhone,
  double textScale = 1,
  bool screen = false,
  PreferencesService? preferences,
}) async {
  SharedPreferences.setMockInitialValues({
    PreferenceKeys.languageCode: language,
  });
  final prefs = preferences ?? await PreferencesService.create();
  final state = AppState(preferences: prefs)..loadPreferences();
  if (preferences != null && language != state.languageCode) {
    await state.setLanguagePreference(language);
  }
  addTearDown(state.dispose);

  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ChangeNotifierProvider<AppState>.value(
      value: state,
      child: Consumer<AppState>(
        builder: (context, appState, _) => MaterialApp(
          theme: AppTheme.light,
          locale: Locale(appState.languageCode),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, app) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: app!,
          ),
          home: screen
              ? child
              : Scaffold(
                  body: SafeArea(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.screenHorizontal,
                        vertical: AppSpacing.large,
                      ),
                      child: child,
                    ),
                  ),
                ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return state;
}

/// Runs the Flutter accessibility guidelines the component guide requires.
Future<void> expectAccessibleGuidelines(WidgetTester tester) async {
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(textContrastGuideline));
}
