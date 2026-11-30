import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sarthi/models/user_role.dart';
import 'package:sarthi/providers/app_state.dart';
import 'package:sarthi/routes/app_route_names.dart';
import 'package:sarthi/theme/app_spacing.dart';

import '../helpers/pump_app.dart';
import '../helpers/pump_sarthi.dart';
import 'journey_lifecycle_test.dart' show World, carer, field, go, traveller;
import 'settings_test.dart' show open, signIn;

/// Phase 3I.2A sweep: every screen template a route can open without
/// journey data, at three phone widths, three text settings and both
/// languages. Journey steps, arrival and confirmation results need data
/// from earlier screens and are swept in their own module tests.
///
/// Automated layout checks only: TalkBack and device fonts stay manual.
const widths = {
  '320': narrowPhone,
  '412': Size(412, 915),
  '480': Size(480, 1000),
};

/// (label, system text scale, SARTHI Large text).
const textSettings = [
  ('normal text', 1.0, false),
  ('2x text', 2.0, false),
  ('Large text', 1.0, true),
];

final signedOut = <String>[
  AppRoutePaths.welcome,
  AppRoutePaths.roleChoice,
  for (final role in UserRole.values) ...[
    AppRoutePaths.auth(role, AuthStep.signIn),
    AppRoutePaths.auth(role, AuthStep.register),
    AppRoutePaths.auth(role, AuthStep.forgotPassword),
    AppRoutePaths.generalHelpFor(role),
  ],
  AppRoutePaths.generalHelp,
];

final travellerScreens = <String>[
  AppRoutePaths.home(UserRole.traveller),
  AppRoutePaths.travellerDestination('t1-centre'),
  AppRoutePaths.travellerRoute('t1-centre', 'easiest'),
  AppRoutePaths.travellerNewPlace,
  AppRoutePaths.travellerPlaceRequest,
  AppRoutePaths.travellerProfile,
  AppRoutePaths.travellerTrips,
  AppRoutePaths.travellerLink,
  AppRoutePaths.travellerCaretaker('c1'),
  AppRoutePaths.travellerUnlink('c1'),
  AppRoutePaths.travellerHelp,
  for (final kind in AssistKind.values) AppRoutePaths.travellerAssist(kind),
  AppRoutePaths.travellerCall,
  AppRoutePaths.settings(UserRole.traveller),
  AppRoutePaths.settingsLanguage(UserRole.traveller),
  AppRoutePaths.settingsTextSize(UserRole.traveller),
  AppRoutePaths.travellerSharingSettings,
  AppRoutePaths.travellerCaretakers,
  AppRoutePaths.signOut(UserRole.traveller),
];

final caretakerScreens = <String>[
  AppRoutePaths.home(UserRole.caretaker),
  AppRoutePaths.caretakerProfile,
  AppRoutePaths.caretakerTools,
  AppRoutePaths.caretakerPlaces,
  AppRoutePaths.caretakerNewPlace,
  AppRoutePaths.caretakerRequests,
  AppRoutePaths.caretakerJourney,
  AppRoutePaths.caretakerAlerts,
  AppRoutePaths.caretakerHistory,
  AppRoutePaths.caretakerLink,
  AppRoutePaths.caretakerTraveller('t1'),
  AppRoutePaths.caretakerUnlink('t1'),
  AppRoutePaths.caretakerHelp,
  AppRoutePaths.caretakerCall,
  AppRoutePaths.settings(UserRole.caretaker),
  AppRoutePaths.settingsLanguage(UserRole.caretaker),
  AppRoutePaths.settingsTextSize(UserRole.caretaker),
  AppRoutePaths.caretakerSms,
  AppRoutePaths.signOut(UserRole.caretaker),
];

String currentPath(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(Scaffold).last))
        .routerDelegate
        .currentConfiguration
        .uri
        .toString();

/// Opens [location] and checks the layout of the screen it shows.
Future<void> checkScreen(WidgetTester tester, String location) async {
  go(tester, location);
  await tester.pumpAndSettle();
  // The route opened (no guard redirect) and laid out without overflow.
  expect(currentPath(tester), location, reason: 'redirected from $location');
  expect(tester.takeException(), isNull, reason: 'layout error on $location');

  final view = tester.view.physicalSize / tester.view.devicePixelRatio;
  final buttons = find.byWidgetPredicate(
    (w) => w is ButtonStyleButton || w is IconButton,
  );
  final count = buttons.evaluate().length;
  expect(count, greaterThan(0), reason: '$location has no action');
  for (var i = 0; i < count; i++) {
    final button = buttons.at(i);
    // Every action can be scrolled onto the screen and is large enough.
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    final rect = tester.getRect(button);
    expect(
      rect.top >= -0.5 && rect.bottom <= view.height + 0.5,
      isTrue,
      reason: 'action $i on $location cannot be reached ($rect)',
    );
    expect(rect.left >= -0.5 && rect.right <= view.width + 0.5, isTrue);
    expect(
      rect.height,
      greaterThanOrEqualTo(AppSpacing.minimumTapTarget),
      reason: 'action $i on $location is too small',
    );
  }
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
}

Future<AppState> start(
  WidgetTester tester,
  World w,
  Size size,
  String language,
  double scale,
  bool large,
) async {
  final state = await open(
    tester,
    w,
    size: size,
    language: language,
    textScale: scale,
  );
  if (large) {
    await state.setLargeTextEnabled(true);
    await tester.pumpAndSettle();
  }
  return state;
}

void main() {
  for (final language in ['en', 'ne']) {
    for (final MapEntry(key: width, value: size) in widths.entries) {
      for (final (label, scale, large) in textSettings) {
        final name = '$language, $width dp, $label';

        testWidgets('signed-out screens fit: $name', (tester) async {
          await start(tester, World(), size, language, scale, large);
          for (final location in signedOut) {
            await checkScreen(tester, location);
          }
        });

        testWidgets('traveller screens fit: $name', (tester) async {
          final w = World();
          await start(tester, w, size, language, scale, large);
          await signIn(tester, w, traveller);
          for (final location in travellerScreens) {
            await checkScreen(tester, location);
          }
        });

        testWidgets('caretaker screens fit: $name', (tester) async {
          final w = World();
          await start(tester, w, size, language, scale, large);
          await signIn(tester, w, carer);
          for (final location in caretakerScreens) {
            await checkScreen(tester, location);
          }
        });
      }
    }
  }

  // With the on-screen keyboard open, form submit buttons stay reachable.
  for (final language in ['en', 'ne']) {
    testWidgets('forms scroll above the keyboard: $language', (tester) async {
      await pumpApp(
        tester,
        AppRoutePaths.welcome,
        language: language,
        size: narrowPhone,
        textScale: 2,
        keyboardHeight: 300,
      );
      for (final (location, fieldKey, submit) in [
        (AppRoutePaths.travellerSignIn, 'sign-in-identifier', 'sign-in-submit'),
        (
          AppRoutePaths.auth(UserRole.caretaker, AuthStep.forgotPassword),
          null,
          'reset-send',
        ),
      ]) {
        go(tester, location);
        await tester.pumpAndSettle();
        if (fieldKey != null) {
          await tester.ensureVisible(field(fieldKey));
          await tester.pumpAndSettle();
          await tester.tap(field(fieldKey));
          await tester.pumpAndSettle();
        }
        expect(tester.takeException(), isNull);
        final button = find.byKey(Key(submit));
        await tester.scrollUntilVisible(
          button,
          100,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(tester.getRect(button).bottom, lessThanOrEqualTo(640 - 300));
      }
    });
  }
}
