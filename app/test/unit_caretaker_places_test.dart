import 'package:flutter_test/flutter_test.dart';
import 'package:sarthi/services/account_link_service.dart';
import 'package:sarthi/mock/mock_account_link_service.dart';
import 'package:sarthi/mock/mock_place_request_service.dart';
import 'package:sarthi/mock/mock_places_service.dart';
import 'package:sarthi/models/linked_traveller.dart';
import 'package:sarthi/models/saved_place.dart';
import 'package:sarthi/services/linked_traveller_service.dart';
import 'package:sarthi/services/place_request_service.dart';
import 'package:sarthi/services/places_service.dart';
import 'package:sarthi/utils/place_draft_validator.dart';

// Test fixtures only: the app's own mocks link nobody (3F).
const asha = LinkedTraveller(id: 't-asha', name: 'Asha');
const other = LinkedTraveller(id: 't-other', name: 'Other');

MockAccountLinkService links() => MockAccountLinkService.byCaretaker(const {
  'c1': [asha],
  'c3': [other],
});

const library = PlaceDraft(kind: PlaceKind.other, name: 'Library');

class _BrokenLinks implements LinkedTravellerService {
  @override
  Future<List<LinkedTraveller>> linkedTravellers(String caretakerId) =>
      Future.error(Exception('offline'));
}

void main() {
  group('PlaceDraftValidator', () {
    test('every place needs a distinguishing short name', () {
      expect(
        PlaceDraftValidator.check(const PlaceDraft(kind: PlaceKind.other)),
        PlaceDraftIssue.nameMissing,
      );
      expect(
        PlaceDraftValidator.check(
          const PlaceDraft(kind: PlaceKind.other, name: '   '),
        ),
        PlaceDraftIssue.nameMissing,
      );
      expect(
        PlaceDraftValidator.check(const PlaceDraft(kind: PlaceKind.home)),
        PlaceDraftIssue.nameMissing,
      );
      expect(
        PlaceDraftValidator.check(
          const PlaceDraft(kind: PlaceKind.home, name: 'Main Home'),
        ),
        isNull,
      );
    });

    test('names are limited to 40 characters, counted as letters', () {
      expect(
        PlaceDraftValidator.check(
          PlaceDraft(kind: PlaceKind.other, name: 'a' * 40),
        ),
        isNull,
      );
      expect(
        PlaceDraftValidator.check(
          PlaceDraft(kind: PlaceKind.other, name: 'a' * 41),
        ),
        PlaceDraftIssue.nameTooLong,
      );
      // 20 Devanagari letters with vowel signs are 40 code units but 20
      // characters, so they are accepted.
      expect(
        PlaceDraftValidator.check(
          PlaceDraft(kind: PlaceKind.other, name: 'की' * 20),
        ),
        isNull,
      );
    });
  });

  group('MockPlacesService for caretakers', () {
    test('a linked caretaker reads the traveller\'s own places', () async {
      final service = MockPlacesService(links: links());
      final forTraveller = await service.savedPlaces('t-asha');
      final forCaretaker = await service.placesForCaretaker(
        caretakerId: 'c1',
        travellerId: 't-asha',
      );
      expect(forCaretaker.map((p) => p.id), forTraveller.map((p) => p.id));
    });

    test('unlinked caretakers and no link service are refused', () async {
      final service = MockPlacesService(links: links());
      await expectLater(
        service.placesForCaretaker(caretakerId: 'c3', travellerId: 't-asha'),
        throwsA(isA<PlacesAccessDeniedException>()),
      );
      await expectLater(
        MockPlacesService().placesForCaretaker(
          caretakerId: 'c1',
          travellerId: 't-asha',
        ),
        throwsA(isA<PlacesAccessDeniedException>()),
      );
      expect(
        await service.addPlace(
          caretakerId: 'c3',
          travellerId: 't-asha',
          draft: library,
        ),
        isA<PlaceChangeDenied>(),
      );
      expect(await service.savedPlaces('t-asha'), hasLength(3));
    });

    test('add, edit and remove reach the traveller\'s places', () async {
      final service = MockPlacesService(links: links());
      final added = await service.addPlace(
        caretakerId: 'c1',
        travellerId: 't-asha',
        draft: const PlaceDraft(kind: PlaceKind.other, name: '  Library  '),
      );
      final place = (added as PlaceSaved).place;
      expect(place.name, 'Library');
      expect((await service.savedPlaces('t-asha')).last.id, place.id);

      final edited = await service.updatePlace(
        caretakerId: 'c1',
        travellerId: 't-asha',
        placeId: place.id,
        draft: const PlaceDraft(kind: PlaceKind.centre, name: 'Library'),
      );
      expect((edited as PlaceSaved).place.kind, PlaceKind.centre);
      expect((await service.savedPlaces('t-asha')).last.kind, PlaceKind.centre);

      final removed = await service.removePlace(
        caretakerId: 'c1',
        travellerId: 't-asha',
        placeId: place.id,
      );
      expect((removed as PlaceRemoved).place.id, place.id);
      expect(
        (await service.savedPlaces('t-asha')).map((p) => p.id),
        isNot(contains(place.id)),
      );
      expect(
        await service.removePlace(
          caretakerId: 'c1',
          travellerId: 't-asha',
          placeId: place.id,
        ),
        isA<PlaceNotFound>(),
      );
    });

    test('names are unique per traveller, ignoring case', () async {
      final service = MockPlacesService(links: links());
      final first = await service.addPlace(
        caretakerId: 'c1',
        travellerId: 't-asha',
        draft: library,
      );
      expect(
        await service.addPlace(
          caretakerId: 'c1',
          travellerId: 't-asha',
          draft: const PlaceDraft(kind: PlaceKind.market, name: 'LIBRARY'),
        ),
        isA<PlaceNameTaken>(),
      );
      // Keeping its own name while editing is fine.
      expect(
        await service.updatePlace(
          caretakerId: 'c1',
          travellerId: 't-asha',
          placeId: (first as PlaceSaved).place.id,
          draft: library,
        ),
        isA<PlaceSaved>(),
      );
    });

    test('invalid drafts change nothing', () async {
      final service = MockPlacesService(links: links());
      expect(
        await service.addPlace(
          caretakerId: 'c1',
          travellerId: 't-asha',
          draft: const PlaceDraft(kind: PlaceKind.other),
        ),
        isA<PlaceDraftInvalid>(),
      );
      expect(await service.savedPlaces('t-asha'), hasLength(3));
    });

    test('a removed link is refused at once, for every change', () async {
      final linkService = links();
      final service = MockPlacesService(links: linkService);
      final home = (await service.savedPlaces('t-asha')).first;
      linkService.removeLink('c1', 't-asha');

      await expectLater(
        service.placesForCaretaker(caretakerId: 'c1', travellerId: 't-asha'),
        throwsA(isA<PlacesAccessDeniedException>()),
      );
      for (final result in [
        await service.addPlace(
          caretakerId: 'c1',
          travellerId: 't-asha',
          draft: library,
        ),
        await service.updatePlace(
          caretakerId: 'c1',
          travellerId: 't-asha',
          placeId: home.id,
          draft: library,
        ),
        await service.removePlace(
          caretakerId: 'c1',
          travellerId: 't-asha',
          placeId: home.id,
        ),
      ]) {
        expect(result, isA<PlaceChangeDenied>());
      }
      expect(await service.savedPlaces('t-asha'), hasLength(3));
    });

    test('a link check that fails reports unavailable', () async {
      final service = MockPlacesService(links: _BrokenLinks());
      expect(
        await service.addPlace(
          caretakerId: 'c1',
          travellerId: 't-asha',
          draft: library,
        ),
        isA<PlaceChangeUnavailable>(),
      );
    });
  });

  group('MockPlaceRequestService for caretakers', () {
    MockPlaceRequestService requests(AccountLinkService links) =>
        MockPlaceRequestService(links: links);

    test('the default service has no incoming requests', () async {
      expect(await MockPlaceRequestService().incomingRequests('c1'), isEmpty);
    });

    test('only linked caretakers see a traveller\'s request', () async {
      final service = requests(links());
      await service.sendRequest('t-asha');
      await service.sendRequest('t-other');
      final forC1 = await service.incomingRequests('c1');
      expect(forC1.map((r) => r.travellerId), ['t-asha']);
      expect((await service.incomingRequests('c3')).map((r) => r.travellerId), [
        't-other',
      ]);
      expect(await service.incomingRequests('nobody'), isEmpty);
    });

    test(
      'resolving closes the request so the traveller can ask again',
      () async {
        final service = requests(links());
        await service.sendRequest('t-asha');
        expect(await service.status('t-asha'), isA<RequestPending>());
        final id = (await service.incomingRequests('c1')).single.id;

        expect(
          await service.resolveRequest(
            caretakerId: 'c3',
            requestId: id,
            outcome: PlaceRequestOutcome.closed,
          ),
          isA<PlaceRequestDenied>(),
        );
        expect(await service.status('t-asha'), isA<RequestPending>());

        expect(
          await service.resolveRequest(
            caretakerId: 'c1',
            requestId: id,
            outcome: PlaceRequestOutcome.placeAdded,
          ),
          isA<PlaceRequestResolved>(),
        );
        expect(await service.status('t-asha'), isA<ReadyToRequest>());
        expect(await service.incomingRequests('c1'), isEmpty);
        expect(
          await service.resolveRequest(
            caretakerId: 'c1',
            requestId: id,
            outcome: PlaceRequestOutcome.closed,
          ),
          isA<PlaceRequestNotOpen>(),
        );
      },
    );

    test('a removed link hides and protects the request', () async {
      final linkService = links();
      final service = requests(linkService);
      await service.sendRequest('t-asha');
      final id = (await service.incomingRequests('c1')).single.id;
      linkService.removeLink('c1', 't-asha');
      expect(await service.incomingRequests('c1'), isEmpty);
      // With no caretaker left the request is closed, not kept for a
      // caretaker linked later (FD37); the old one can no longer act on it.
      expect(
        await service.resolveRequest(
          caretakerId: 'c1',
          requestId: id,
          outcome: PlaceRequestOutcome.closed,
        ),
        isA<PlaceRequestNotOpen>(),
      );
      expect(await service.status('t-asha'), isA<NoCaretakerLinked>());
    });
  });
}
