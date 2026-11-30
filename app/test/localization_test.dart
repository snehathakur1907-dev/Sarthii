import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sarthi/app.dart';
import 'package:sarthi/routes/app_route_names.dart';
import 'package:sarthi/l10n/generated/app_localizations.dart';
import 'package:sarthi/providers/app_state.dart';
import 'package:sarthi/screens/common/foundation_screen.dart';
import 'package:sarthi/screens/common/navigation_verification_screen.dart';

void useTestLocale(WidgetTester tester, Locale locale) {
  tester.platformDispatcher.localeTestValue = locale;
  tester.platformDispatcher.localesTestValue = [locale];
  addTearDown(tester.platformDispatcher.clearLocaleTestValue);
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
}

void main() {
  test('English and Nepali ARBs cover every current temporary-view key', () {
    const keys = {
      'sarthiBrand',
      'travelGuideTagline',
      'applicationFoundation',
      'logoSemantics',
      'nextAction',
      'namedRouteAction',
      'routeIconLabel',
      'navigationCheckTitle',
      'routesConnected',
      'pageUnavailable',
      'returnToFoundation',
      'homeAction',
      'backAction',
      'languageLabel',
      'englishOption',
      'nepaliOption',
      'selectedLanguage',
      'languageSaveFailed',
    };
    for (final language in ['en', 'ne']) {
      final arb = jsonDecode(
        File('lib/l10n/app_$language.arb').readAsStringSync(),
      ) as Map<String, dynamic>;
      expect(arb['@@locale'], language);
      expect(arb.keys.where((key) => !key.startsWith('@')), containsAll(keys));
      for (final key in keys) {
        expect(arb[key], isA<String>());
        expect((arb[key] as String).trim(), isNotEmpty);
      }
    }
  });

  test('English and Nepali ARBs have exactly the same non-empty keys', () {
    Map<String, dynamic> read(String language) =>
        jsonDecode(File('lib/l10n/app_$language.arb').readAsStringSync())
            as Map<String, dynamic>;
    Set<String> messages(Map<String, dynamic> arb) =>
        arb.keys.where((key) => !key.startsWith('@')).toSet();
    final en = read('en');
    final ne = read('ne');
    expect(messages(ne), messages(en));
    for (final key in messages(en)) {
      expect((en[key] as String).trim(), isNotEmpty, reason: key);
      expect((ne[key] as String).trim(), isNotEmpty, reason: key);
    }
  });

  test('Flutter delegates support both configured locales', () {
    expect(AppLocalizations.supportedLocales, const [
      Locale('en'),
      Locale('ne'),
    ]);
    for (final locale in AppLocalizations.supportedLocales) {
      expect(GlobalMaterialLocalizations.delegate.isSupported(locale), true);
      expect(GlobalWidgetsLocalizations.delegate.isSupported(locale), true);
      expect(GlobalCupertinoLocalizations.delegate.isSupported(locale), true);
    }
  });

  testWidgets('English resources render on both temporary views', (
    tester,
  ) async {
    useTestLocale(tester, const Locale('en'));
    await tester.pumpWidget(
      const SarthiApp(initialLocation: AppRoutePaths.foundation),
    );
    await tester.pumpAndSettle();

    final context = tester.element(find.byType(FoundationScreen));
    expect(Localizations.localeOf(context).languageCode, 'en');
    expect(
      AppLocalizations.of(context).travelGuideTagline,
      'Your Travel Guide',
    );
    expect(find.text('Application foundation'), findsOneWidget);

    await tester.ensureVisible(find.text('Next'));
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationVerificationScreen), findsOneWidget);
    expect(find.text('Navigation check'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Nepali resources render on temporary and unknown views', (
    tester,
  ) async {
    useTestLocale(tester, const Locale('en'));
    final state = AppState();
    await state.setLanguagePreference('ne');
    await tester.pumpWidget(
      SarthiApp(appState: state, initialLocation: AppRoutePaths.foundation),
    );
    await tester.pumpAndSettle();

    var context = tester.element(find.byType(FoundationScreen));
    expect(Localizations.localeOf(context).languageCode, 'ne');
    expect(find.text('SARTHI'), findsOneWidget);
    expect(find.text('तपाईंको यात्रा साथी'), findsOneWidget);
    expect(find.text('सार्थी एपको आधार'), findsOneWidget);

    await tester.ensureVisible(find.text('अर्को'));
    await tester.tap(find.text('अर्को'));
    await tester.pumpAndSettle();
    expect(find.text('पृष्ठ जाँच'), findsOneWidget);
    expect(find.text('पृष्ठहरू जोडिएका छन्।'), findsOneWidget);

    await tester.tap(find.text('पछाडि'));
    await tester.pumpAndSettle();
    context = tester.element(find.byType(FoundationScreen));
    GoRouter.of(context).go('/missing-route');
    await tester.pumpAndSettle();
    expect(find.text('यो पृष्ठ उपलब्ध छैन'), findsOneWidget);
    expect(find.text('सुरु'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('bundled Nepali font is registered and text lays out at 2x', (
    tester,
  ) async {
    useTestLocale(tester, const Locale('en'));
    final state = AppState();
    await state.setLanguagePreference('ne');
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

    final context = tester.element(find.byType(FoundationScreen));
    expect(MediaQuery.textScalerOf(context).scale(24), 48);
    expect(
      Theme.of(context).textTheme.bodyLarge!.fontFamilyFallback,
      contains('Noto Sans Devanagari'),
    );
    final fonts = await rootBundle.loadString('FontManifest.json');
    expect(fonts, contains('assets/fonts/NotoSansDevanagari.ttf'));
    expect(
      (await rootBundle.load('assets/fonts/NotoSansDevanagari.ttf'))
          .lengthInBytes,
      greaterThan(0),
    );
    expect(find.text('तपाईंको यात्रा साथी'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.text('अर्को'));
    await tester.tap(find.text('अर्को'));
    await tester.pumpAndSettle();
    expect(find.text('पृष्ठ जाँच'), findsOneWidget);
    expect(tester.takeException(), isNull);

    GoRouter.of(tester.element(find.byType(NavigationVerificationScreen)))
        .go('/missing-route');
    await tester.pumpAndSettle();
    expect(find.text('यो पृष्ठ उपलब्ध छैन'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
