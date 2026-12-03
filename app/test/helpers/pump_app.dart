import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarthi/app.dart';
import 'package:sarthi/constants/preference_keys.dart';
import 'package:sarthi/providers/app_state.dart';
import 'package:sarthi/services/alert_service.dart';
import 'package:sarthi/services/auth_service.dart';
import 'package:sarthi/services/account_link_service.dart';
import 'package:sarthi/services/journey_monitor_service.dart';
import 'package:sarthi/services/journey_lifecycle_service.dart';
import 'package:sarthi/services/place_request_service.dart';
import 'package:sarthi/services/places_service.dart';
import 'package:sarthi/services/call_service.dart';
import 'package:sarthi/services/route_service.dart';
import 'package:sarthi/services/realtime_sync_service.dart';
import 'package:sarthi/services/live_location_service.dart';
import 'package:sarthi/services/speech_service.dart';
import 'package:sarthi/services/trip_history_service.dart';
import 'package:sarthi/services/preferences_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_speech_call.dart';
import 'pump_sarthi.dart';

/// Pumps the whole app (real router and providers) opened at [location].
Future<AppState> pumpApp(
  WidgetTester tester,
  String location, {
  String language = 'en',
  Size size = figmaPhone,
  double textScale = 1,

  /// Height of a simulated on-screen keyboard.
  double keyboardHeight = 0,
  AuthService? authService,
  PlacesService? placesService,
  PlaceRequestService? placeRequestService,
  TripHistoryService? tripHistoryService,
  AccountLinkService? accountLinkService,
  JourneyMonitorService? journeyMonitorService,
  JourneyLifecycleService? journeyLifecycleService,
  AlertService? alertService,
  RouteService? routeService,
  RealtimeSyncService? realtimeSyncService,
  LiveLocationService? liveLocationService,
  SpeechService? speechService,
  CallService? callService,
}) async {
  SharedPreferences.setMockInitialValues({
    PreferenceKeys.languageCode: language,
  });
  final state = AppState(preferences: await PreferencesService.create())
    ..loadPreferences();

  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(
        textScaler: TextScaler.linear(textScale),
        viewInsets: EdgeInsets.only(bottom: keyboardHeight),
      ),
      child: SarthiApp(
        appState: state,
        authService: authService,
        placesService: placesService,
        placeRequestService: placeRequestService,
        tripHistoryService: tripHistoryService,
        accountLinkService: accountLinkService,
        journeyMonitorService: journeyMonitorService,
        journeyLifecycleService: journeyLifecycleService,
        alertService: alertService,
        routeService: routeService,
        realtimeSyncService: realtimeSyncService,
        liveLocationService: liveLocationService,
        // Fakes by default: tests never reach the native plugins.
        speechService: speechService ?? FakeSpeechService(),
        callService: callService ?? FakeCallService(),
        initialLocation: location,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return state;
}

/// Scrolls the page until [finder] can be tapped, then taps it.
Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  // Action slivers on long map forms are built lazily. Scroll the page until
  // the target exists before asking its scrollable ancestor to reveal it.
  for (
    var attempt = 0;
    attempt < 12 && finder.hitTestable().evaluate().isEmpty;
    attempt++
  ) {
    final page = find.byType(CustomScrollView);
    if (page.evaluate().isEmpty) break;
    final rect = tester.getRect(page.first);
    await tester.dragFrom(
      Offset(rect.left + 4, rect.center.dy),
      const Offset(0, -500),
    );
    await tester.pumpAndSettle();
  }
  final target = finder.hitTestable();
  if (target.evaluate().isEmpty) {
    throw StateError('The requested widget was not reachable after scrolling.');
  }
  await tester.tap(target);
  await tester.pumpAndSettle();
}
