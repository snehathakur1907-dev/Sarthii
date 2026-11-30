import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarthi/services/preferences_service.dart';
import 'package:sarthi/widgets/brand_header.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/pump_sarthi.dart';

class _FailingPreferences extends PreferencesService {
  _FailingPreferences(super.preferences);

  @override
  Future<void> saveLanguageCode(String value) async =>
      throw StateError('Test write failure');
}

void main() {
  const pill = Key('language-pill');

  testWidgets('logo, wordmark and pill share one row on the Figma frame', (
    tester,
  ) async {
    await pumpSarthi(tester, const BrandHeader());

    expect(find.text('Sarthi'), findsOneWidget);
    expect(find.text('EN / नेपाली'), findsOneWidget);
    expect(find.byIcon(BrandHeader.pillIcon), findsOneWidget);
    expect(
      find.bySemanticsLabel('Sarthi logo: route line with two pins'),
      findsOneWidget,
    );
    expect(
      tester.getSemantics(find.text('EN / नेपाली')),
      isSemantics(label: 'Change language', value: 'English', isButton: true),
    );
    final logo = tester.getRect(find.byType(Image));
    final pillRect = tester.getRect(find.byKey(pill));
    expect(pillRect.center.dy, closeTo(logo.center.dy, 4));
    expect(pillRect.height, greaterThanOrEqualTo(56));
    await expectAccessibleGuidelines(tester);
  });

  testWidgets('tapping the pill switches language and saves it', (
    tester,
  ) async {
    final state = await pumpSarthi(tester, const BrandHeader());
    await tester.tap(find.byKey(pill));
    await tester.pumpAndSettle();

    expect(state.languageCode, 'ne');
    expect(state.preferences!.languageCode, 'ne');
    expect(find.text('Sarthi'), findsOneWidget);
    expect(
      tester.getSemantics(find.text('EN / नेपाली')),
      isSemantics(label: 'भाषा बदल्नुहोस्', value: 'नेपाली'),
    );

    await tester.tap(find.byKey(pill));
    await tester.pumpAndSettle();
    expect(state.languageCode, 'en');
  });

  testWidgets('a failed save shows the localized message', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final failing = _FailingPreferences(await SharedPreferences.getInstance());
    final state = await pumpSarthi(
      tester,
      const BrandHeader(),
      preferences: failing,
    );
    await tester.tap(find.byKey(pill));
    await tester.pumpAndSettle();

    expect(state.languageCode, 'ne');
    expect(
      find.text('भाषा सेभ हुन सकेन। फेरि छानेर प्रयास गर्नुहोस्।'),
      findsOneWidget,
    );
  });

  for (final language in ['en', 'ne']) {
    testWidgets('$language pill moves below and stays whole at 320 dp, 2x', (
      tester,
    ) async {
      await pumpSarthi(
        tester,
        const BrandHeader(),
        language: language,
        size: narrowPhone,
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
      final logo = tester.getRect(find.byType(Image));
      final pillRect = tester.getRect(find.byKey(pill));
      expect(pillRect.top, greaterThan(logo.bottom));
      expect(pillRect.left, greaterThanOrEqualTo(0));
      expect(pillRect.right, lessThanOrEqualTo(narrowPhone.width));
    });
  }
}
