import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sarthi/config/app_config.dart';
import 'package:sarthi/mock/mock_account_link_service.dart';
import 'package:sarthi/models/linked_caretaker.dart';
import 'package:sarthi/models/saved_place.dart';
import 'package:sarthi/models/signed_in_account.dart';
import 'package:sarthi/models/travel_route.dart';
import 'package:sarthi/models/user_role.dart';
import 'package:sarthi/providers/journey_state.dart';
import 'package:sarthi/providers/session_state.dart';
import 'package:sarthi/providers/speech_controller.dart';
import 'package:sarthi/routes/help_launcher.dart';
import 'package:sarthi/screens/traveller/help/help_screen.dart';
import 'package:sarthi/screens/traveller/journey_step/journey_step_screen.dart';
import 'package:sarthi/services/api_failure.dart';
import 'package:sarthi/services/account_link_service.dart';
import 'package:sarthi/services/caretaker_link_service.dart';
import 'package:sarthi/services/journey_lifecycle_service.dart';
import 'package:sarthi/services/live_location_service.dart';
import 'package:sarthi/services/offline_journey_service.dart';

import '../fixtures/route_fixtures.dart';
import '../helpers/fake_speech_call.dart';
import '../helpers/pump_sarthi.dart';

class _Store implements OfflineJourneyStore {
  Map<String, dynamic>? value;

  @override
  Future<void> clear(String accountId) async => value = null;

  @override
  Future<Map<String, dynamic>?> read(String accountId) async => value;

  @override
  Future<void> write(String accountId, Map<String, dynamic> next) async {
    value = next;
  }
}

class _Offline implements NetworkMonitor {
  @override
  bool get online => false;
  @override
  Stream<bool> get changes => const Stream.empty();
  @override
  Future<void> initialize() async {}
}

class _UnusedRemote implements JourneyLifecycleService {
  @override
  Future<void> recordEvent({
    required String journeyId,
    required String eventType,
    int? stepIndex,
    required String idempotencyKey,
  }) => throw const ApiFailure(ApiErrorKind.noConnection);

  @override
  Future<RestoredJourney?> restoreCurrent() =>
      throw const ApiFailure(ApiErrorKind.noConnection);

  @override
  Future<void> setSharing(String journeyId, bool enabled) =>
      throw const ApiFailure(ApiErrorKind.noConnection);

  @override
  Future<RestoredJourney> start({
    required JourneyPlan plan,
    required bool sharing,
    required String idempotencyKey,
  }) => throw const ApiFailure(ApiErrorKind.noConnection);
}

({
  SessionState session,
  JourneyState journey,
  OfflineJourneyService offline,
  SpeechController speech,
  MockAccountLinkService links,
})
_world() {
  final session = SessionState()
    ..signIn(
      const SignedInAccount(id: '5', role: UserRole.traveller, name: 'Asha'),
    );
  final offline = OfflineJourneyService(
    _UnusedRemote(),
    _Store(),
    () => session.account?.id,
    network: _Offline(),
  );
  final journey = JourneyState(session, lifecycle: offline);
  final speech = SpeechController(FakeSpeechService());
  final links = MockAccountLinkService.byTraveller(
    const {
      '5': [LinkedCaretaker(id: '8', name: 'Maya')],
    },
    phones: const {'8': '9800000000'},
  );
  journey.start(
    JourneyPlan(
      place: const SavedPlace(
        id: '10',
        kind: PlaceKind.centre,
        name: 'GPS Point',
      ),
      route: easiest('10'),
      destinationName: 'GPS Point',
    ),
  );
  return (
    session: session,
    journey: journey,
    offline: offline,
    speech: speech,
    links: links,
  );
}

Widget _provide(
  ({
    SessionState session,
    JourneyState journey,
    OfflineJourneyService offline,
    SpeechController speech,
    MockAccountLinkService links,
  })
  world,
  Widget child,
) => MultiProvider(
  providers: [
    ChangeNotifierProvider<SessionState>.value(value: world.session),
    ChangeNotifierProvider<JourneyState>.value(value: world.journey),
    ChangeNotifierProvider<SpeechController>.value(value: world.speech),
    Provider<CaretakerLinkService>.value(value: world.links),
    Provider<AccountLinkService>.value(value: world.links),
    ChangeNotifierProvider<LiveLocationService>(
      create: (_) => LocalLiveLocationService(),
    ),
    Provider<HelpLauncher>.value(value: HelpLauncher(world.session)),
    Provider<AppConfig>.value(
      value: AppConfig(
        apiBaseUrl: AppConfig.localApiBaseUrl,
        isProduction: false,
      ),
    ),
  ],
  child: child,
);

void main() {
  testWidgets('journey remains usable and announces offline delivery limits', (
    tester,
  ) async {
    final world = _world();
    addTearDown(world.journey.dispose);
    addTearDown(world.offline.dispose);
    addTearDown(world.speech.dispose);
    addTearDown(world.session.dispose);
    await pumpSarthi(
      tester,
      _provide(world, const JourneyStepScreen()),
      screen: true,
    );

    expect(find.byKey(const Key('journey-sync-offline')), findsOneWidget);
    expect(find.byKey(const Key('step-done')), findsOneWidget);
    expect(
      find.textContaining('HELP alerts and live location cannot reach'),
      findsOneWidget,
    );
    await expectAccessibleGuidelines(tester);
  });

  testWidgets('offline HELP guidance never offers to send an alert', (
    tester,
  ) async {
    final world = _world();
    addTearDown(world.journey.dispose);
    addTearDown(world.offline.dispose);
    addTearDown(world.speech.dispose);
    addTearDown(world.session.dispose);
    await pumpSarthi(tester, _provide(world, const HelpScreen()), screen: true);

    expect(
      find.textContaining('HELP requests and live location cannot reach'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('help-send')), findsNothing);
    expect(find.byKey(const Key('call-caretaker')), findsOneWidget);
    await expectAccessibleGuidelines(tester);
  });
}
