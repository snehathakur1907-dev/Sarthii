import 'package:flutter_test/flutter_test.dart';
import 'package:sarthi/mock/mock_account_link_service.dart';
import 'package:sarthi/mock/mock_alert_service.dart';
import 'package:sarthi/mock/mock_journey_monitor_service.dart';
import 'package:sarthi/mock/mock_place_request_service.dart';
import 'package:sarthi/mock/mock_places_service.dart';
import 'package:sarthi/mock/mock_trip_history_service.dart';
import 'package:sarthi/models/linked_caretaker.dart';
import 'package:sarthi/models/saved_place.dart';
import 'package:sarthi/models/signed_in_account.dart';
import 'package:sarthi/models/trip_record.dart';
import 'package:sarthi/models/user_role.dart';
import 'package:sarthi/providers/session_state.dart';
import 'package:sarthi/models/linked_traveller.dart';
import 'package:sarthi/services/account_link_service.dart';
import 'package:sarthi/services/alert_service.dart';
import 'package:sarthi/services/journey_monitor_service.dart';
import 'package:sarthi/services/place_request_service.dart';
import 'package:sarthi/services/places_service.dart';
import 'package:sarthi/services/trip_history_service.dart';

const traveller = SignedInAccount(
  id: 't1',
  role: UserRole.traveller,
  name: 'Asha',
);
const carer = SignedInAccount(id: 'c1', role: UserRole.caretaker, name: 'A');
const second = SignedInAccount(id: 'c2', role: UserRole.caretaker, name: 'B');

/// Test fixture: traveller t1 linked to two caretakers.
MockAccountLinkService twoCaretakers() => MockAccountLinkService.byTraveller(
  const {
    't1': [
      LinkedCaretaker(id: 'c1', name: 'A'),
      LinkedCaretaker(id: 'c2', name: 'B'),
    ],
  },
  travellerNames: const {'t1': 'Asha'},
);

void main() {
  test('either side can unlink their own link; nobody else can', () async {
    final links = twoCaretakers();
    const stranger = SignedInAccount(
      id: 'c9',
      role: UserRole.caretaker,
      name: 'X',
    );
    expect(
      await links.unlink(account: stranger, otherId: 't1'),
      isA<UnlinkNotLinked>(),
    );
    const otherTraveller = SignedInAccount(
      id: 't2',
      role: UserRole.traveller,
      name: 'Y',
    );
    expect(
      await links.unlink(account: otherTraveller, otherId: 'c1'),
      isA<UnlinkNotLinked>(),
    );

    final byTraveller = await links.unlink(account: traveller, otherId: 'c1');
    expect((byTraveller as Unlinked).link.caretakerId, 'c1');
    final byCaretaker = await links.unlink(account: second, otherId: 't1');
    expect((byCaretaker as Unlinked).link.travellerId, 't1');
    expect(await links.linkedCaretakers('t1'), isEmpty);
    expect(
      await links.unlink(account: traveller, otherId: 'c1'),
      isA<UnlinkNotLinked>(),
    );
  });

  test('unlinking one caretaker keeps the other', () async {
    final links = twoCaretakers();
    await links.unlink(account: traveller, otherId: 'c1');
    expect((await links.linkedCaretakers('t1')).single.id, 'c2');
    expect(await links.linkedTravellers('c1'), isEmpty);
    expect((await links.linkedTravellers('c2')).single.id, 't1');
  });

  test('access stops at once; the traveller keeps their own data', () async {
    final links = twoCaretakers();
    final places = MockPlacesService(links: links);
    final trips = MockTripHistoryService(
      trips: {
        't1': [
          TripRecord(
            id: 'trip',
            fromName: 'A',
            toName: 'B',
            startedAt: DateTime(2026, 11, 27, 8),
            outcome: TripOutcome.arrived,
          ),
        ],
      },
      links: links,
    );
    await places.addPlace(
      caretakerId: 'c1',
      travellerId: 't1',
      draft: const PlaceDraft(kind: PlaceKind.other, name: 'Library'),
    );
    await links.unlink(account: carer, otherId: 't1');

    await expectLater(
      places.placesForCaretaker(caretakerId: 'c1', travellerId: 't1'),
      throwsA(isA<PlacesAccessDeniedException>()),
    );
    expect(
      await places.addPlace(
        caretakerId: 'c1',
        travellerId: 't1',
        draft: const PlaceDraft(kind: PlaceKind.home),
      ),
      isA<PlaceChangeDenied>(),
    );
    await expectLater(
      trips.tripsForCaretaker(caretakerId: 'c1', travellerId: 't1'),
      throwsA(isA<TripsAccessDeniedException>()),
    );
    await expectLater(
      MockAlertService(links: links)
          .alerts(caretakerId: 'c1', travellerId: 't1'),
      throwsA(isA<AlertsAccessDeniedException>()),
    );
    await expectLater(
      MockJourneyMonitorService(links: links)
          .currentJourney(caretakerId: 'c1', travellerId: 't1'),
      throwsA(isA<JourneyAccessDeniedException>()),
    );
    // The traveller's own places (including the one the caretaker added)
    // and trips are untouched; the other caretaker still has access.
    expect(
      (await places.savedPlaces('t1')).map((p) => p.name),
      contains('Library'),
    );
    expect(await trips.recentTrips('t1'), hasLength(1));
    expect(
      await places.placesForCaretaker(caretakerId: 'c2', travellerId: 't1'),
      isNotEmpty,
    );
  });

  test(
    'an open request stays with remaining caretakers, closes with none',
    () async {
      final links = twoCaretakers();
      final requests = MockPlaceRequestService(links: links);
      await requests.sendRequest('t1');
      await links.unlink(account: traveller, otherId: 'c1');
      expect(await requests.incomingRequests('c1'), isEmpty);
      expect(await requests.incomingRequests('c2'), hasLength(1));
      expect(await requests.status('t1'), isA<RequestPending>());

      await links.unlink(account: traveller, otherId: 'c2');
      expect(await requests.incomingRequests('c2'), isEmpty);
      expect(await requests.status('t1'), isA<NoCaretakerLinked>());
    },
  );

  test('the caretaker\'s choice is dropped only for that traveller', () {
    final session = SessionState()..signIn(carer);
    session.selectTraveller(const LinkedTraveller(id: 't1', name: 'Asha'));
    session.travellerAccessLost(travellerId: 't9');
    expect(session.selectedTraveller?.id, 't1');
    session.travellerAccessLost(travellerId: 't1');
    expect(session.selectedTraveller, isNull);
  });
}
