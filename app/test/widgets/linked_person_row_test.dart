import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarthi/theme/app_spacing.dart';
import 'package:sarthi/widgets/linked_person_row.dart';

import '../helpers/pump_sarthi.dart';

void main() {
  testWidgets('tappable row is one button with a chevron', (tester) async {
    var taps = 0;
    await pumpSarthi(
      tester,
      LinkedPersonRow(name: 'Name', status: 'Status', onTap: () => taps++),
    );

    expect(find.byIcon(Icons.chevron_right), findsOneWidget);
    expect(
      tester.getSemantics(find.text('Name')),
      isSemantics(label: 'Name\nStatus', isButton: true),
    );
    expect(
      tester.getSize(find.byType(LinkedPersonRow)).height,
      greaterThanOrEqualTo(AppSpacing.linkedPersonMinHeight),
    );
    await tester.tap(find.byType(LinkedPersonRow));
    expect(taps, 1);
    await expectAccessibleGuidelines(tester);
  });

  testWidgets('information-only row is not a button', (tester) async {
    await pumpSarthi(
      tester,
      const LinkedPersonRow(name: 'Name', status: 'Status'),
    );
    expect(find.byIcon(Icons.chevron_right), findsNothing);
    expect(
      tester.getSemantics(find.text('Name')),
      isSemantics(label: 'Name\nStatus', isButton: false),
    );
  });

  testWidgets('grows with 2x text at 320 dp', (tester) async {
    await pumpSarthi(
      tester,
      LinkedPersonRow(
        name: 'नमूना व्यक्ति',
        status: 'जोडिएको (नमूना डाटा)',
        onTap: () {},
      ),
      language: 'ne',
      size: narrowPhone,
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byType(LinkedPersonRow)).height,
      greaterThan(AppSpacing.linkedPersonMinHeight),
    );
  });
}
