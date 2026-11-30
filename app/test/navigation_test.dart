import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sarthi/app.dart';
import 'package:sarthi/routes/app_route_names.dart';
import 'package:sarthi/screens/common/foundation_screen.dart';
import 'package:sarthi/screens/common/navigation_verification_screen.dart';

String currentPath(WidgetTester tester) {
  final context = tester.element(find.byType(Scaffold).last);
  final delegate = GoRouter.of(context).routerDelegate;
  return delegate.currentConfiguration.matches.isEmpty
      ? delegate.currentConfiguration.uri.path
      : delegate.state.uri.path;
}

void main() {
  testWidgets('starts on the Sarthi foundation route', (tester) async {
    await tester.pumpWidget(
      const SarthiApp(initialLocation: AppRoutePaths.foundation),
    );
    await tester.pumpAndSettle();

    expect(currentPath(tester), AppRoutePaths.foundation);
    expect(find.byType(FoundationScreen), findsOneWidget);
    expect(find.text('SARTHI'), findsOneWidget);
  });

  testWidgets('path navigation opens the check view and Back returns', (
    tester,
  ) async {
    await tester.pumpWidget(
      const SarthiApp(initialLocation: AppRoutePaths.foundation),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Next'));
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(currentPath(tester), AppRoutePaths.navigationCheck);
    expect(find.byType(NavigationVerificationScreen), findsOneWidget);
    expect(find.text('Navigation check'), findsOneWidget);

    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();

    expect(currentPath(tester), AppRoutePaths.foundation);
    expect(find.byType(FoundationScreen), findsOneWidget);
  });

  testWidgets('named navigation opens the check view', (tester) async {
    await tester.pumpWidget(
      const SarthiApp(initialLocation: AppRoutePaths.foundation),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('By name'));
    await tester.tap(find.text('By name'));
    await tester.pumpAndSettle();

    expect(currentPath(tester), AppRoutePaths.navigationCheck);
    expect(find.text('Navigation check'), findsOneWidget);
  });

  testWidgets('unknown path gives a safe return to the entry point', (
    tester,
  ) async {
    await tester.pumpWidget(
      const SarthiApp(initialLocation: AppRoutePaths.foundation),
    );
    await tester.pumpAndSettle();

    GoRouter.of(tester.element(find.byType(FoundationScreen)))
        .go('/missing-route');
    await tester.pumpAndSettle();

    expect(currentPath(tester), '/missing-route');
    expect(find.text('Page unavailable'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);

    // Since 3C.3 Home leads to the real entry point (Welcome), not the
    // debug-only foundation view.
    await tester.ensureVisible(find.text('Home'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();

    expect(currentPath(tester), AppRoutePaths.welcome);
    expect(tester.takeException(), isNull);
  });
}
