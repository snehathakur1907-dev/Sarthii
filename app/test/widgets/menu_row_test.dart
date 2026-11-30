import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarthi/theme/app_spacing.dart';
import 'package:sarthi/widgets/menu_row.dart';

import '../helpers/pump_sarthi.dart';

void main() {
  testWidgets('menu row is one 68 dp button with icon and chevron', (
    tester,
  ) async {
    var taps = 0;
    await pumpSarthi(
      tester,
      MenuRow(
        icon: Icons.history,
        label: 'Journey history',
        onTap: () => taps++,
      ),
    );
    expect(find.byIcon(Icons.history), findsOneWidget);
    expect(find.byIcon(Icons.chevron_right), findsOneWidget);
    expect(
      tester.getSemantics(find.text('Journey history')),
      isSemantics(label: 'Journey history', isButton: true),
    );
    expect(
      tester.getSize(find.byType(MenuRow)).height,
      greaterThanOrEqualTo(AppSpacing.mainButtonHeight),
    );
    await tester.tap(find.byType(MenuRow));
    expect(taps, 1);
    await expectAccessibleGuidelines(tester);
  });

  testWidgets('detail line joins the label for screen readers', (tester) async {
    await pumpSarthi(
      tester,
      MenuRow(
        icon: Icons.place_outlined,
        label: 'Label',
        detail: 'Detail',
        onTap: () {},
      ),
    );
    expect(
      tester.getSemantics(find.text('Label')),
      isSemantics(label: 'Label\nDetail', isButton: true),
    );
  });

  testWidgets('long Nepali label wraps at 320 dp and 2x text', (tester) async {
    await pumpSarthi(
      tester,
      MenuRow(
        icon: Icons.phone_outlined,
        label: 'एपबाट फोन गर्ने सुविधा पछिको संस्करणमा थपिनेछ',
        onTap: () {},
      ),
      language: 'ne',
      size: narrowPhone,
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
    expect(
      tester.getRect(find.byType(MenuRow)).right,
      lessThanOrEqualTo(narrowPhone.width),
    );
  });
}
