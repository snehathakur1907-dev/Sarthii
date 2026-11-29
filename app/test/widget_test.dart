import 'package:flutter_test/flutter_test.dart';

import 'package:sarthi/app.dart';

void main() {
  testWidgets('App starts and shows the Sarthi title', (tester) async {
    await tester.pumpWidget(const SarthiApp());

    expect(find.text('Sarthi'), findsOneWidget);
  });
}
