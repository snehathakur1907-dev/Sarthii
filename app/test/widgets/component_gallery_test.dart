import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarthi/app.dart';
import 'package:sarthi/providers/app_state.dart';
import 'package:sarthi/screens/common/component_gallery/component_gallery_screen.dart';
import 'package:sarthi/screens/onboarding/welcome/welcome_screen.dart';

import '../helpers/pump_sarthi.dart';

void main() {
  testWidgets('debug gallery opens from the welcome screen and returns', (
    tester,
  ) async {
    await tester.pumpWidget(SarthiApp(appState: AppState()));
    await tester.pumpAndSettle();

    final open = find.byKey(const Key('open-component-gallery'));
    await tester.ensureVisible(open);
    await tester.tap(open);
    await tester.pumpAndSettle();
    expect(find.byType(ComponentGalleryScreen), findsOneWidget);
    expect(find.text('No action yet'), findsOneWidget);

    await tester.tap(find.byKey(const Key('listen-button')));
    await tester.pump();
    expect(find.text('Last action: Listen'), findsOneWidget);

    final role = find.byKey(const Key('role-traveller'));
    await tester.scrollUntilVisible(
      role,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(role);
    await tester.pumpAndSettle();
    await tester.tap(role);
    await tester.pump();
    expect(find.text('Last action: Traveller'), findsOneWidget);

    final back = find.byKey(const Key('gallery-back'));
    await tester.scrollUntilVisible(
      back,
      500,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(back);
    await tester.pumpAndSettle();
    await tester.tap(back);
    await tester.pumpAndSettle();
    expect(find.byType(WelcomeScreen), findsOneWidget);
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
