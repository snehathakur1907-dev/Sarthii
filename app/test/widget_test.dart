import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarthi/app.dart';
import 'package:sarthi/routes/app_route_names.dart';
import 'package:sarthi/constants/app_assets.dart';
import 'package:sarthi/screens/common/foundation_screen.dart';
import 'package:sarthi/theme/app_colors.dart';
import 'package:sarthi/theme/app_spacing.dart';

void main() {
  testWidgets('Sarthi foundation loads', (WidgetTester tester) async {
    await tester.pumpWidget(
      const SarthiApp(initialLocation: AppRoutePaths.foundation),
    );
    await tester.pumpAndSettle();

    expect(
      (await rootBundle.load(AppAssets.logo)).lengthInBytes,
      greaterThan(0),
    );

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.byType(FoundationScreen), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName == AppAssets.logo,
      ),
      findsOneWidget,
    );
    expect(find.text('SARTHI'), findsOneWidget);
    expect(find.text('Your Travel Guide'), findsOneWidget);
    expect(find.text('Application foundation'), findsOneWidget);
    expect(find.byIcon(Icons.add), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Sarthi theme and large text fit a narrow screen', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2)),
        child: const SarthiApp(initialLocation: AppRoutePaths.foundation),
      ),
    );
    await tester.pumpAndSettle();

    final context = tester.element(find.byType(FoundationScreen));
    final theme = Theme.of(context);
    expect(theme.scaffoldBackgroundColor, AppColors.background);
    expect(MediaQuery.textScalerOf(context).scale(24), 48);
    expect(
      theme.filledButtonTheme.style!.minimumSize!.resolve({})!.height,
      AppSpacing.mainButtonHeight,
    );
    expect(tester.takeException(), isNull);
  });
}
