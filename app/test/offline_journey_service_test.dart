import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sarthi/models/saved_place.dart';
import 'package:sarthi/models/travel_route.dart';
import 'package:sarthi/services/api_failure.dart';
import 'package:sarthi/services/journey_lifecycle_service.dart';
import 'package:sarthi/services/offline_journey_service.dart';

import 'fixtures/route_fixtures.dart';

class _MemoryStore implements OfflineJourneyStore {
  final rows = <String, Map<String, dynamic>>{};

  Map<String, dynamic> _copy(Map<String, dynamic> value) =>
      jsonDecode(jsonEncode(value)) as Map<String, dynamic>;

  @override
  Future<Map<String, dynamic>?> read(String accountId) async {
    final value = rows[accountId];
    return value == null ? null : _copy(value);
  }

  @override
  Future<void> write(String accountId, Map<String, dynamic> value) async {
    rows[accountId] = _copy(value);
  }

  @override
  Future<void> clear(String accountId) async => rows.remove(accountId);
}

class _Network implements NetworkMonitor {
  _Network(this.online);
  @override
  bool online;
  final controller = StreamController<bool>.broadcast();

  @override
  Stream<bool> get changes => controller.stream;

  @override
  Future<void> initialize() async {}

  void setOnline(bool value) {
    online = value;
    controller.add(value);
  }
}

class _Remote implements JourneyLifecycleService {
  final calls = <String>[];
  final acceptedKeys = <String>{};
  bool failAfterAcceptOnce = false;
  ApiFailure? failure;
  RestoredJourney? restored;

  @override
  Future<RestoredJourney> start({
    required JourneyPlan plan,
    required bool sharing,
    required String idempotencyKey,
  }) async {
    calls.add('start:$idempotencyKey');
    if (failure case final error?) throw error;
    return RestoredJourney(
      id: '91',
      plan: plan,
      currentStep: 0,
      status: JourneyLifecycleStatus.active,
      sharing: sharing,
      startedAt: DateTime.utc(2026, 11, 29),
    );
  }

  @override
  Future<void> recordEvent({
    required String journeyId,
    required String eventType,
    int? stepIndex,
    required String idempotencyKey,
  }) async {
    calls.add('event:$journeyId:$eventType:$stepIndex:$idempotencyKey');
    if (failure case final error?) throw error;
    acceptedKeys.add(idempotencyKey);
    if (failAfterAcceptOnce) {
      failAfterAcceptOnce = false;
      throw const ApiFailure(ApiErrorKind.noConnection);
    }
  }

  @override
  Future<RestoredJourney?> restoreCurrent() async => restored;

  @override
  Future<void> setSharing(String journeyId, bool enabled) async {
    calls.add('sharing:$journeyId:$enabled');
    if (failure case final error?) throw error;
  }
}

JourneyPlan _plan() => JourneyPlan(
  place: const SavedPlace(id: '10', kind: PlaceKind.centre, name: 'GPS Point'),
  route: easiest('10'),
  destinationName: 'GPS Point',
);

void main() {
  test('offline progress is restored after reopening', () async {
    final store = _MemoryStore();
    final network = _Network(false);
    final remote = _Remote()
      ..failure = const ApiFailure(ApiErrorKind.noConnection);
    var account = '5';
    final first = OfflineJourneyService(
      remote,
      store,
      () => account,
      network: network,
    );

    final started = await first.start(
      plan: _plan(),
      sharing: true,
      idempotencyKey: 'start-key',
    );
    await first.recordEvent(
      journeyId: started.id,
      eventType: 'step_completed',
      stepIndex: 0,
      idempotencyKey: 'step-key',
    );
    await first.recordEvent(
      journeyId: started.id,
      eventType: 'paused',
      idempotencyKey: 'pause-key',
    );
    expect(first.status, JourneySyncStatus.offline);
    expect(remote.calls, isNotEmpty);
    expect(remote.calls, everyElement('start:start-key'));

    final reopened = OfflineJourneyService(
      remote,
      store,
      () => account,
      network: network,
    );
    final restored = await reopened.restoreCurrent();
    expect(restored, isNotNull);
    expect(restored!.currentStep, 1);
    expect(restored.status, JourneyLifecycleStatus.paused);
    expect(restored.plan.route.steps.map((step) => step.instruction), [
      'Walk to your bus stop',
      'Get on the blue bus',
      'Get off at your stop',
      'Walk to the Centre',
    ]);

    account = '6';
    expect(
      await reopened.restoreCurrent(),
      isNull,
      reason: 'another account cannot read account 5 cache',
    );
  });

  test('reconnection preserves event order and idempotency keys', () async {
    final store = _MemoryStore();
    final network = _Network(false);
    final remote = _Remote()
      ..failure = const ApiFailure(ApiErrorKind.noConnection);
    final service = OfflineJourneyService(
      remote,
      store,
      () => '5',
      network: network,
    );
    final started = await service.start(
      plan: _plan(),
      sharing: true,
      idempotencyKey: 'start-key',
    );
    await service.recordEvent(
      journeyId: started.id,
      eventType: 'step_completed',
      stepIndex: 0,
      idempotencyKey: 'step-key',
    );
    await service.recordEvent(
      journeyId: started.id,
      eventType: 'paused',
      idempotencyKey: 'pause-key',
    );
    await service.setSharing(started.id, false);

    remote.failure = null;
    remote.calls.clear();
    network.setOnline(true);
    await service.synchronize();
    expect(remote.calls, [
      'start:start-key',
      'event:91:step_completed:0:step-key',
      'event:91:paused:null:pause-key',
      'sharing:91:false',
    ]);
    expect(service.status, JourneySyncStatus.online);
    expect(service.serverJourneyId, '91');
    expect((store.rows['5']!['operations'] as List), isEmpty);
  });

  test(
    'a reachable ADB backend overrides an offline interface signal',
    () async {
      final store = _MemoryStore();
      final remote = _Remote();
      final service = OfflineJourneyService(
        remote,
        store,
        () => '5',
        network: _Network(false),
      );

      final started = await service.start(
        plan: _plan(),
        sharing: true,
        idempotencyKey: 'adb-start',
      );

      expect(started.id, '91');
      expect(remote.calls, ['start:adb-start']);
      expect(service.serverJourneyId, '91');
      expect(service.status, JourneySyncStatus.online);
    },
  );

  test(
    'ambiguous failure retries the same key and does not lose the event',
    () async {
      final store = _MemoryStore();
      final network = _Network(true);
      final remote = _Remote();
      final service = OfflineJourneyService(
        remote,
        store,
        () => '5',
        network: network,
      );
      final started = await service.start(
        plan: _plan(),
        sharing: true,
        idempotencyKey: 'start-key',
      );
      remote.failAfterAcceptOnce = true;
      await service.recordEvent(
        journeyId: started.id,
        eventType: 'step_completed',
        stepIndex: 0,
        idempotencyKey: 'stable-key',
      );
      expect(service.status, JourneySyncStatus.offline);
      expect((store.rows['5']!['operations'] as List), hasLength(1));

      await service.synchronize();
      final attempts = remote.calls
          .where((call) => call.endsWith(':stable-key'))
          .toList();
      expect(attempts, hasLength(2));
      expect(remote.acceptedKeys, {'stable-key'});
      expect((store.rows['5']!['operations'] as List), isEmpty);
    },
  );

  test('conflict keeps local progress and account clear removes it', () async {
    final store = _MemoryStore();
    final network = _Network(false);
    final remote = _Remote()
      ..failure = const ApiFailure(ApiErrorKind.noConnection);
    final service = OfflineJourneyService(
      remote,
      store,
      () => '5',
      network: network,
    );
    final started = await service.start(
      plan: _plan(),
      sharing: true,
      idempotencyKey: 'start-key',
    );
    await service.recordEvent(
      journeyId: started.id,
      eventType: 'paused',
      idempotencyKey: 'pause-key',
    );
    remote.failure = const ApiFailure(ApiErrorKind.conflict);
    network.online = true;
    await service.synchronize();
    expect(service.status, JourneySyncStatus.conflict);
    expect((store.rows['5']!['operations'] as List), hasLength(1));

    await service.clearAccount('5');
    expect(store.rows, isEmpty);
  });

  test('a new trip cannot overwrite an older pending journey', () async {
    final store = _MemoryStore();
    final service = OfflineJourneyService(
      _Remote()..failure = const ApiFailure(ApiErrorKind.noConnection),
      store,
      () => '5',
      network: _Network(false),
    );
    final first = await service.start(
      plan: _plan(),
      sharing: true,
      idempotencyKey: 'first-start',
    );
    await service.recordEvent(
      journeyId: first.id,
      eventType: 'paused',
      idempotencyKey: 'pending-pause',
    );

    await expectLater(
      service.start(
        plan: _plan(),
        sharing: true,
        idempotencyKey: 'second-start',
      ),
      throwsA(
        isA<ApiFailure>().having(
          (failure) => failure.kind,
          'kind',
          ApiErrorKind.conflict,
        ),
      ),
    );
    expect(store.rows['5']!['localId'], 'offline-first-start');
    expect((store.rows['5']!['operations'] as List), hasLength(1));
  });

  test(
    'a synchronized completed trip can be replaced by the next trip',
    () async {
      final store = _MemoryStore();
      final remote = _Remote();
      final service = OfflineJourneyService(
        remote,
        store,
        () => '5',
        network: _Network(true),
      );
      final first = await service.start(
        plan: _plan(),
        sharing: true,
        idempotencyKey: 'first-start',
      );
      await service.recordEvent(
        journeyId: first.id,
        eventType: 'arrived',
        idempotencyKey: 'first-arrival',
      );

      final second = await service.start(
        plan: _plan(),
        sharing: true,
        idempotencyKey: 'second-start',
      );

      expect(second.status, JourneyLifecycleStatus.active);
      expect(remote.calls.where((call) => call.startsWith('start:')), [
        'start:first-start',
        'start:second-start',
      ]);
    },
  );

  test(
    'a rejected new start restores the authoritative server journey',
    () async {
      final store = _MemoryStore();
      final remote = _Remote()
        ..failure = const ApiFailure(ApiErrorKind.conflict)
        ..restored = RestoredJourney(
          id: 'server-active',
          plan: _plan(),
          currentStep: 2,
          status: JourneyLifecycleStatus.active,
          sharing: true,
          startedAt: DateTime.utc(2026, 12, 1),
        );
      final service = OfflineJourneyService(
        remote,
        store,
        () => '5',
        network: _Network(true),
      );

      await expectLater(
        service.start(
          plan: _plan(),
          sharing: true,
          idempotencyKey: 'rejected-start',
        ),
        throwsA(isA<ApiFailure>()),
      );

      expect(service.status, JourneySyncStatus.online);
      final restored = await service.restoreCurrent();
      expect(restored?.id, 'server-active');
      expect(restored?.currentStep, 2);
    },
  );
}
