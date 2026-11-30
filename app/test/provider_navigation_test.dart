import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:sarthi/app.dart';
import 'package:sarthi/routes/app_route_names.dart';
import 'package:sarthi/providers/app_state.dart';
import 'package:sarthi/screens/common/foundation_screen.dart';
import 'package:sarthi/screens/common/navigation_verification_screen.dart';

void main() {
  testWidgets('Provider updates leave the active router and route intact', (
    tester,
  ) async {
    final state = AppState();
    await tester.pumpWidget(
      SarthiApp(appState: state, initialLocation: AppRoutePaths.foundation),
    );
    await tester.pumpAndSettle();

    final foundationContext = tester.element(find.byType(FoundationScreen));
    final router = GoRouter.of(foundationContext);
    expect(foundationContext.read<AppState>(), same(state));

    await tester.ensureVisible(find.text('Next'));
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationVerificationScreen), findsOneWidget);

    await state.setLargeTextEnabled(true);
    await tester.pumpAndSettle();

    final activeContext = tester.element(
      find.byType(NavigationVerificationScreen),
    );
    expect(activeContext.read<AppState>().largeTextEnabled, true);
    expect(GoRouter.of(activeContext), same(router));
    expect(find.byType(NavigationVerificationScreen), findsOneWidget);

    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(FoundationScreen), findsOneWidget);
  });
}
