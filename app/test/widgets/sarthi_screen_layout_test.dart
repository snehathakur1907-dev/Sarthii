import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarthi/widgets/brand_header.dart';
import 'package:sarthi/widgets/listen_help_row.dart';
import 'package:sarthi/widgets/sarthi_button.dart';
import 'package:sarthi/widgets/sarthi_screen_layout.dart';

import '../helpers/pump_sarthi.dart';

void main() {
  const contentKey = Key('content');
  const actionKey = Key('action');

  Widget layout({double contentHeight = 40, bool showListenHelp = true}) =>
      SarthiScreenLayout(
        title: 'Title',
        showListenHelp: showListenHelp,
        onListen: () {},
        onHelp: () {},
        content: SizedBox(key: contentKey, height: contentHeight),
        actions: [
          SarthiButton(
            key: actionKey,
            label: 'Next',
            icon: Icons.arrow_forward,
            onPressed: () {},
          ),
        ],
      );

  testWidgets('order is header, Listen/HELP, title, content, actions', (
    tester,
  ) async {
    await pumpSarthi(tester, layout(), screen: true);

    final header = tester.getRect(find.byType(BrandHeader));
    final row = tester.getRect(find.byType(ListenHelpRow));
    final title = tester.getRect(find.text('Title'));
    final content = tester.getRect(find.byKey(contentKey));
    final action = tester.getRect(find.byKey(actionKey));
    expect(header.bottom, lessThan(row.top));
    expect(row.bottom, lessThan(title.top));
    expect(title.bottom, lessThan(content.top));
    expect(content.bottom, lessThan(action.top));
    expect(
      tester.getSemantics(find.text('Title')),
      isSemantics(label: 'Title', isHeader: true),
    );
    await expectAccessibleGuidelines(tester);
  });

  testWidgets('short content keeps actions at the bottom', (tester) async {
    await pumpSarthi(tester, layout(), screen: true);
    final action = tester.getRect(find.byKey(actionKey));
    expect(action.bottom, closeTo(figmaPhone.height - 24, 1));
  });

  testWidgets('long content scrolls with actions after it, no overlap', (
    tester,
  ) async {
    await pumpSarthi(tester, layout(contentHeight: 1500), screen: true);
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(
      find.byKey(actionKey),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    final content = tester.getRect(find.byKey(contentKey));
    final action = tester.getRect(find.byKey(actionKey));
    expect(action.top, greaterThan(content.bottom));
  });

  testWidgets('Listen/HELP hidden only when showListenHelp is false', (
    tester,
  ) async {
    await pumpSarthi(tester, layout(showListenHelp: false), screen: true);
    expect(find.byType(ListenHelpRow), findsNothing);
    expect(find.byType(BrandHeader), findsOneWidget);
  });

  for (final language in ['en', 'ne']) {
    testWidgets('$language layout has no overflow at 320 dp and 2x text', (
      tester,
    ) async {
      await pumpSarthi(
        tester,
        layout(),
        language: language,
        size: narrowPhone,
        textScale: 2,
        screen: true,
      );
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.byKey(actionKey),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.byKey(actionKey));
      await tester.pumpAndSettle();
      expect(find.byKey(actionKey).hitTestable(), findsOneWidget);
    });
  }
}
