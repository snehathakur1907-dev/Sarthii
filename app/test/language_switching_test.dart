import 'dart:async';
import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sarthi/app.dart';
import 'package:sarthi/routes/app_route_names.dart';
import 'package:sarthi/constants/preference_keys.dart';
import 'package:sarthi/providers/app_state.dart';
import 'package:sarthi/screens/common/foundation_screen.dart';
import 'package:sarthi/screens/common/navigation_verification_screen.dart';
import 'package:sarthi/services/preferences_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FailingPreferencesService extends PreferencesService {
  FailingPreferencesService(super.preferences);

  @override
  Future<void> saveLanguageCode(String value) async {
    throw StateError('Test write failure');
  }
}

class DelayedPreferencesService extends PreferencesService {
  DelayedPreferencesService(super.preferences);

  final firstWriteGate = Completer<void>();
  final startedWrites = <String>[];

  @override
  Future<void> saveLanguageCode(String value) async {
    startedWrites.add(value);
    if (startedWrites.length == 1) await firstWriteGate.future;
    await super.saveLanguageCode(value);
  }
}

void main() {
  testWidgets('English and Nepali switch immediately and persist', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    SharedPreferences.setMockInitialValues({});
    final preferences = await PreferencesService.create();
    final state = AppState(preferences: preferences)..loadPreferences();
    await tester.pumpWidget(
      SarthiApp(appState: state, initialLocation: AppRoutePaths.foundation),
    );
    await tester.pumpAndSettle();

    expect(find.text('Selected language: English'), findsOneWidget);
    expect(find.text('Your Travel Guide'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('language-ne')));
    await tester.tap(find.byKey(const Key('language-ne')));
    await tester.pumpAndSettle();

    expect(state.languageCode, 'ne');
    expect(find.text('तपाईंको यात्रा साथी'), findsOneWidget);
    expect(find.text('छानिएको भाषा: नेपाली'), findsOneWidget);
    expect(preferences.languageCode, 'ne');
    expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
    expect(
      tester
          .getSemantics(find.byKey(const Key('language-ne')))
          .flagsCollection
          .isSelected,
      Tristate.isTrue,
    );
    expect(find.bySemanticsLabel('नेपाली'), findsWidgets);

    await tester.ensureVisible(find.byKey(const Key('language-en')));
    await tester.tap(find.byKey(const Key('language-en')));
    await tester.pumpAndSettle();

    expect(state.languageCode, 'en');
    expect(find.text('Your Travel Guide'), findsOneWidget);
    expect(find.text('Selected language: English'), findsOneWidget);
    expect(preferences.languageCode, 'en');
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('saved Nepali is restored before the app is shown', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({PreferenceKeys.languageCode: 'ne'});
    final preferences = await PreferencesService.create();
    final state = AppState(preferences: preferences)..loadPreferences();
    await tester.pumpWidget(
      SarthiApp(appState: state, initialLocation: AppRoutePaths.foundation),
    );
    await tester.pumpAndSettle();

    expect(state.languageCode, 'ne');
    expect(find.text('तपाईंको यात्रा साथी'), findsOneWidget);
    expect(find.text('छानिएको भाषा: नेपाली'), findsOneWidget);
    expect(
      Localizations.localeOf(tester.element(find.byType(FoundationScreen)))
          .languageCode,
      'ne',
    );
  });

  test('missing and invalid saved language fall back to English', () async {
    for (final stored in <Object?>[null, 'unsupported', 42]) {
      SharedPreferences.setMockInitialValues(
        stored == null ? {} : {PreferenceKeys.languageCode: stored},
      );
      final preferences = await PreferencesService.create();
      final state = AppState(preferences: preferences)..loadPreferences();
      expect(state.languageCode, 'en');
      state.dispose();
    }
  });

  testWidgets('failed storage leaves the chosen language usable with warning', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final backing = await SharedPreferences.getInstance();
    final preferences = FailingPreferencesService(backing);
    final state = AppState(preferences: preferences);
    await tester.pumpWidget(
      SarthiApp(appState: state, initialLocation: AppRoutePaths.foundation),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('language-ne')));
    await tester.tap(find.byKey(const Key('language-ne')));
    await tester.pumpAndSettle();

    expect(state.languageCode, 'ne');
    expect(state.languageSaveFailed, true);
    expect(find.text('तपाईंको यात्रा साथी'), findsOneWidget);
    expect(
      find.text('भाषा सेभ हुन सकेन। फेरि छानेर प्रयास गर्नुहोस्।'),
      findsOneWidget,
    );
    expect(preferences.languageCode, 'en');
    expect(tester.takeException(), isNull);
  });

  test('rapid changes persist the final selection in order', () async {
    SharedPreferences.setMockInitialValues({});
    final backing = await SharedPreferences.getInstance();
    final preferences = DelayedPreferencesService(backing);
    final state = AppState(preferences: preferences);
    addTearDown(state.dispose);

    final first = state.setLanguagePreference('ne');
    expect(state.languageCode, 'ne');
    final second = state.setLanguagePreference('en');
    expect(state.languageCode, 'en');

    await Future<void>.delayed(Duration.zero);
    expect(preferences.startedWrites, ['ne']);
    preferences.firstWriteGate.complete();
    expect(await first, true);
    expect(await second, true);
    expect(preferences.startedWrites, ['ne', 'en']);
    expect(preferences.languageCode, 'en');
    expect(state.languageSaveFailed, false);
  });

  testWidgets('language changes preserve the router, route and Back history', (
    tester,
  ) async {
    final state = AppState();
    await tester.pumpWidget(
      SarthiApp(appState: state, initialLocation: AppRoutePaths.foundation),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Next'));
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(NavigationVerificationScreen));
    final router = GoRouter.of(context);
    expect(context.canPop(), true);

    await state.setLanguagePreference('ne');
    await tester.pumpAndSettle();
    final changedContext = tester.element(
      find.byType(NavigationVerificationScreen),
    );
    expect(GoRouter.of(changedContext), same(router));
    expect(find.text('पृष्ठ जाँच'), findsOneWidget);
    expect(changedContext.canPop(), true);

    await tester.tap(find.text('पछाडि'));
    await tester.pumpAndSettle();
    expect(find.byType(FoundationScreen), findsOneWidget);
    expect(find.text('तपाईंको यात्रा साथी'), findsOneWidget);

    GoRouter.of(tester.element(find.byType(FoundationScreen)))
        .go('/missing-route');
    await tester.pumpAndSettle();
    expect(find.text('यो पृष्ठ उपलब्ध छैन'), findsOneWidget);
    expect(find.text('सुरु'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final language in ['en', 'ne']) {
    testWidgets('$language control fits at 320 dp and 2x text scale', (
      tester,
    ) async {
      final state = AppState();
      if (language == 'ne') await state.setLanguagePreference('ne');
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: SarthiApp(
            appState: state,
            initialLocation: AppRoutePaths.foundation,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('language-en')), findsOneWidget);
      expect(find.byKey(const Key('language-ne')), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(find.byKey(const Key('language-ne')));
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.byKey(const Key('language-en')));
      expect(tester.takeException(), isNull);
    });
  }
}
