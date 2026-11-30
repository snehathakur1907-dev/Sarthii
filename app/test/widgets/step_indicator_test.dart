import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarthi/theme/app_colors.dart';
import 'package:sarthi/widgets/step_indicator.dart';

import '../helpers/pump_sarthi.dart';

void main() {
  testWidgets('English label, bold burgundy, one semantics node', (
    tester,
  ) async {
    await pumpSarthi(tester, const StepIndicator(current: 1, total: 4));

    expect(find.text('STEP 1 OF 4'), findsOneWidget);
    expect(find.bySemanticsLabel('Step 1 of 4'), findsOneWidget);
    final style = tester.widget<Text>(find.text('STEP 1 OF 4')).style!;
    expect(style.fontWeight, FontWeight.w700);
    expect(style.color, AppColors.brand);
  });

  testWidgets('Nepali uses Devanagari digits', (tester) async {
    await pumpSarthi(
      tester,
      const StepIndicator(current: 2, total: 4),
      language: 'ne',
    );
    expect(find.text('चरण २ / ४'), findsOneWidget);
    expect(find.bySemanticsLabel('चरण २, जम्मा ४'), findsOneWidget);
  });

  test('rejects steps outside 1..total', () {
    expect(() => StepIndicator(current: 0, total: 4), throwsAssertionError);
    expect(() => StepIndicator(current: 5, total: 4), throwsAssertionError);
    expect(() => StepIndicator(current: 1, total: 0), throwsAssertionError);
  });
}
