import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarthi/theme/app_colors.dart';
import 'package:sarthi/theme/app_spacing.dart';
import 'package:sarthi/widgets/sarthi_button.dart';

import '../helpers/pump_sarthi.dart';

void main() {
  test('variants use the design colours and never white on gold', () {
    expect(SarthiButton.colorsFor(SarthiButtonVariant.primary), (
      background: AppColors.primary,
      foreground: AppColors.textPrimary,
    ));
    expect(SarthiButton.colorsFor(SarthiButtonVariant.secondary), (
      background: AppColors.surface,
      foreground: AppColors.brand,
    ));
    expect(SarthiButton.colorsFor(SarthiButtonVariant.route), (
      background: AppColors.info,
      foreground: AppColors.surface,
    ));
    expect(SarthiButton.colorsFor(SarthiButtonVariant.listen), (
      background: AppColors.listenBackground,
      foreground: AppColors.listenText,
    ));
    expect(SarthiButton.colorsFor(SarthiButtonVariant.help), (
      background: AppColors.brand,
      foreground: AppColors.surface,
    ));
    for (final variant in SarthiButtonVariant.values) {
      final colors = SarthiButton.colorsFor(variant);
      if (colors.background == AppColors.primary) {
        expect(colors.foreground, isNot(AppColors.surface));
      }
    }
  });

  testWidgets('every variant has an icon, 68 dp height and one tap', (
    tester,
  ) async {
    final taps = <SarthiButtonVariant>[];
    await pumpSarthi(
      tester,
      Column(
        children: [
          for (final variant in SarthiButtonVariant.values)
            SarthiButton(
              key: ValueKey(variant),
              label: variant.name,
              icon: Icons.star,
              variant: variant,
              detail: variant == SarthiButtonVariant.route ? 'detail' : null,
              onPressed: () => taps.add(variant),
            ),
        ],
      ),
    );

    for (final variant in SarthiButtonVariant.values) {
      final button = find.byKey(ValueKey(variant));
      expect(
        tester.getSize(button).height,
        greaterThanOrEqualTo(AppSpacing.mainButtonHeight),
      );
      expect(
        find.descendant(of: button, matching: find.byIcon(Icons.star)),
        findsOneWidget,
      );
      expect(
        tester.getSemantics(find.text(variant.name)),
        isSemantics(
          label: variant == SarthiButtonVariant.route
              ? '${variant.name}\ndetail'
              : variant.name,
          isButton: true,
        ),
      );
      await tester.tap(button);
    }
    expect(taps, SarthiButtonVariant.values);
    expect(find.text('detail'), findsOneWidget);
    await expectAccessibleGuidelines(tester);
  });

  testWidgets('long labels wrap at 320 dp and 2x text without overflow', (
    tester,
  ) async {
    await pumpSarthi(
      tester,
      SarthiButton(
        label: 'A much longer button label that must wrap',
        icon: Icons.arrow_forward,
        onPressed: () {},
      ),
      size: narrowPhone,
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byType(SarthiButton)).height,
      greaterThan(AppSpacing.mainButtonHeight),
    );
  });
}
