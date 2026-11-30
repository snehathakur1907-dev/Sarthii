import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarthi/widgets/listen_help_row.dart';

import '../helpers/pump_sarthi.dart';

void main() {
  const listen = Key('listen-button');
  const help = Key('help-button');

  testWidgets('side by side with equal width on the Figma frame', (
    tester,
  ) async {
    var listens = 0;
    var helps = 0;
    await pumpSarthi(
      tester,
      ListenHelpRow(onListen: () => listens++, onHelp: () => helps++),
    );

    expect(find.text('Listen'), findsOneWidget);
    expect(find.text('HELP'), findsOneWidget);
    expect(find.byIcon(ListenHelpRow.listenIcon), findsOneWidget);
    expect(find.byIcon(ListenHelpRow.helpIcon), findsOneWidget);
    final listenRect = tester.getRect(find.byKey(listen));
    final helpRect = tester.getRect(find.byKey(help));
    expect(listenRect.top, helpRect.top);
    expect(listenRect.width, closeTo(helpRect.width, 0.01));
    expect(helpRect.left, greaterThan(listenRect.right));

    await tester.tap(find.byKey(listen));
    await tester.tap(find.byKey(help));
    expect((listens, helps), (1, 1));
    await expectAccessibleGuidelines(tester);
  });

  for (final language in ['en', 'ne']) {
    testWidgets('$language stacks at 320 dp and 2x text, HELP visible', (
      tester,
    ) async {
      await pumpSarthi(
        tester,
        ListenHelpRow(onListen: () {}, onHelp: () {}),
        language: language,
        size: narrowPhone,
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
      final listenRect = tester.getRect(find.byKey(listen));
      final helpRect = tester.getRect(find.byKey(help));
      expect(helpRect.top, greaterThan(listenRect.bottom));
      expect(helpRect.right, lessThanOrEqualTo(narrowPhone.width));
      if (language == 'ne') {
        expect(find.text('सुन्नुहोस्'), findsOneWidget);
        expect(find.text('सहयोग'), findsOneWidget);
      }
    });
  }
}
