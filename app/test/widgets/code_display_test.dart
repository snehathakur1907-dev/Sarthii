import 'package:flutter_test/flutter_test.dart';
import 'package:sarthi/widgets/code_display.dart';

import '../helpers/pump_sarthi.dart';

void main() {
  test('codes are spoken one character at a time', () {
    expect(CodeDisplay.spoken('SAR-482731'), 'S A R, 4 8 2 7 3 1');
    expect(CodeDisplay.spoken('SAR-7K3M-P9Q2'), 'S A R, 7 K 3 M, P 9 Q 2');
  });

  testWidgets('screen readers hear the label, code and note', (tester) async {
    await pumpSarthi(
      tester,
      const CodeDisplay(label: 'Code', code: 'SAR-123456', note: 'Note'),
    );
    expect(find.text('SAR-123456'), findsOneWidget);
    expect(
      tester.getSemantics(find.byType(CodeDisplay)),
      matchesSemantics(label: 'Code: S A R, 1 2 3 4 5 6\nNote'),
    );
    await expectAccessibleGuidelines(tester);
  });

  testWidgets('the code stays whole at 320 dp and 2x text', (tester) async {
    await pumpSarthi(
      tester,
      const CodeDisplay(label: 'Code', code: 'SAR-123456'),
      size: narrowPhone,
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
    final code = tester.getRect(find.text('SAR-123456'));
    expect(code.right, lessThanOrEqualTo(narrowPhone.width));
  });
}
