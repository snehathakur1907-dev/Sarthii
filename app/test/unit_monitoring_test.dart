import 'package:flutter_test/flutter_test.dart';
import 'package:sarthi/mock/mock_alert_service.dart';
import 'package:sarthi/mock/mock_journey_monitor_service.dart';
import 'package:sarthi/mock/mock_account_link_service.dart';
import 'package:sarthi/mock/mock_trip_history_service.dart';
import 'package:sarthi/models/caretaker_alert.dart';
import 'package:sarthi/models/journey_snapshot.dart';
import 'package:sarthi/models/linked_traveller.dart';
import 'package:sarthi/models/trip_record.dart';
import 'package:sarthi/services/alert_service.dart';
import 'package:sarthi/services/journey_monitor_service.dart';
import 'package:sarthi/services/trip_history_service.dart';

// Test fixtures only: the app's own mocks hold no journeys or alerts.
const asha = LinkedTraveller(id: 't-asha', name: 'Asha');
final at = DateTime(2026, 11, 27, 8);

MockAccountLinkService links() => MockAccountLinkService.byCaretaker(const {
  'c1': [asha],
});

JourneySnapshot journey(DateTime updatedAt) => JourneySnapshot(
  id: 'j1',
  fromName: 'Place A',
  toName: 'Place B',
  steps: const ['Step one', 'Step two', 'Step three', 'Step four'],
  currentStep: 1,
  updatedAt: updatedAt,
);

CaretakerAlert alert(String id, {DateTime? seen}) => CaretakerAlert(
  id: id,
  travellerId: 't-asha',
  kind: AlertKind.helpRequested,
  raisedAt: at,
  acknowledgedAt: seen,
);

void main() {
  test('a snapshot older than 10 minutes is stale', () {
    final snapshot = journey(at);
    expect(snapshot.isStale(at.add(const Duration(minutes: 10))), isFalse);
    expect(snapshot.isStale(at.add(const Duration(minutes: 11))), isTrue);
  });

  test('steps are completed, now, next or then', () {
    expect(
      [for (var i = 0; i < 4; i++) stepState(i, 1)],
      [
        JourneyStepState.done,
        JourneyStepState.now,
        JourneyStepState.next,
        JourneyStepState.later,
      ],
    );
  });

  group('mocks are empty by default and check the link', () {
    test('journeys', () async {
      final linkService = links();
      expect(
        await MockJourneyMonitorService(links: linkService)
            .currentJourney(caretakerId: 'c1', travellerId: 't-asha'),
        isNull,
      );
      final service = MockJourneyMonitorService(
        journeys: {'t-asha': journey(at)},
        links: linkService,
      );
      expect(
        (await service.currentJourney(
          caretakerId: 'c1',
          travellerId: 't-asha',
        ))!.id,
        'j1',
      );
      await expectLater(
        service.currentJourney(caretakerId: 'c3', travellerId: 't-asha'),
        throwsA(isA<JourneyAccessDeniedException>()),
      );
      linkService.removeLink('c1', 't-asha');
      await expectLater(
        service.currentJourney(caretakerId: 'c1', travellerId: 't-asha'),
        throwsA(isA<JourneyAccessDeniedException>()),
      );
    });

    test('trips are the traveller\'s own records', () async {
      final linkService = links();
      final trip = TripRecord(
        id: 'trip-1',
        fromName: 'Place A',
        toName: 'Place B',
        startedAt: at,
        outcome: TripOutcome.arrived,
      );
      final service = MockTripHistoryService(
        trips: {
          't-asha': [trip],
        },
        links: linkService,
      );
      expect(
        (await service.tripsForCaretaker(
          caretakerId: 'c1',
          travellerId: 't-asha',
        )).single.id,
        (await service.recentTrips('t-asha')).single.id,
      );
      await expectLater(
        service.tripsForCaretaker(caretakerId: 'c3', travellerId: 't-asha'),
        throwsA(isA<TripsAccessDeniedException>()),
      );
      await expectLater(
        MockTripHistoryService().tripsForCaretaker(
          caretakerId: 'c1',
          travellerId: 't-asha',
        ),
        throwsA(isA<TripsAccessDeniedException>()),
      );
    });

    test('alerts: newest first, acknowledged only when allowed', () async {
      final linkService = links();
      final seenAt = at.add(const Duration(hours: 1));
      final service = MockAlertService(
        alerts: {
          't-asha': [
            alert('old'),
            CaretakerAlert(
              id: 'new',
              travellerId: 't-asha',
              kind: AlertKind.runningLate,
              raisedAt: at.add(const Duration(minutes: 5)),
            ),
          ],
        },
        links: linkService,
        clock: () => seenAt,
      );
      expect(
        await MockAlertService(links: linkService)
            .alerts(caretakerId: 'c1', travellerId: 't-asha'),
        isEmpty,
      );
      final list = await service.alerts(
        caretakerId: 'c1',
        travellerId: 't-asha',
      );
      expect(list.map((a) => a.id), ['new', 'old']);

      expect(
        await service.acknowledge(caretakerId: 'c3', alertId: 'old'),
        isA<AlertAckDenied>(),
      );
      final result = await service.acknowledge(
        caretakerId: 'c1',
        alertId: 'old',
      );
      expect((result as AlertAcknowledged).alert.acknowledgedAt, seenAt);
      expect(
        await service.acknowledge(caretakerId: 'c1', alertId: 'old'),
        isA<AlertAlreadyAcknowledged>(),
      );
      expect(
        await service.acknowledge(caretakerId: 'c1', alertId: 'missing'),
        isA<AlertNotFound>(),
      );

      linkService.removeLink('c1', 't-asha');
      expect(
        await service.acknowledge(caretakerId: 'c1', alertId: 'new'),
        isA<AlertAckDenied>(),
      );
      await expectLater(
        service.alerts(caretakerId: 'c1', travellerId: 't-asha'),
        throwsA(isA<AlertsAccessDeniedException>()),
      );
    });
  });
}
