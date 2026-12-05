import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarthi/app.dart';
import 'package:sarthi/providers/app_state.dart';
import 'package:sarthi/screens/common/component_gallery/component_gallery_screen.dart';

import '../helpers/pump_sarthi.dart';

void main() {
  testWidgets('welcome screen does not expose the component gallery', (
    tester,
  ) async {
    await tester.pumpWidget(SarthiApp(appState: AppState()));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('welcome-start')), findsOneWidget);
    expect(find.byKey(const Key('open-component-gallery')), findsNothing);
    expect(find.text('Component gallery'), findsNothing);
  });

  for (final language in ['en', 'ne']) {
    testWidgets('$language gallery renders every component at 320 dp, 2x', (
      tester,
    ) async {
      await pumpSarthi(
        tester,
        const ComponentGalleryScreen(),
        language: language,
        size: narrowPhone,
        textScale: 2,
        screen: true,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('gallery meets tap-target and label guidelines', (tester) async {
    await pumpSarthi(tester, const ComponentGalleryScreen(), screen: true);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  });
}
