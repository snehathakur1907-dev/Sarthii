import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sarthi/mock/mock_account_link_service.dart';
import 'package:sarthi/mock/mock_alert_service.dart';
import 'package:sarthi/mock/mock_journey_monitor_service.dart';
import 'package:sarthi/mock/mock_place_request_service.dart';
import 'package:sarthi/mock/mock_places_service.dart';
import 'package:sarthi/mock/mock_trip_history_service.dart';
import 'package:sarthi/models/account_link.dart';
import 'package:sarthi/models/signed_in_account.dart';
import 'package:sarthi/models/user_role.dart';
import 'package:sarthi/services/account_link_service.dart';
import 'package:sarthi/services/alert_service.dart';
import 'package:sarthi/services/journey_monitor_service.dart';
import 'package:sarthi/services/place_request_service.dart';
import 'package:sarthi/services/places_service.dart';
import 'package:sarthi/services/trip_history_service.dart';

const asha = SignedInAccount(
  id: 'traveller:asha',
  role: UserRole.traveller,
  name: 'Asha',
);
const carer = SignedInAccount(
  id: 'caretaker:carer',
  role: UserRole.caretaker,
  name: 'Carer',
);
const other = SignedInAccount(
  id: 'caretaker:other',
  role: UserRole.caretaker,
  name: 'Other',
);

void main() {
  late DateTime now;
  late MockAccountLinkService links;

  setUp(() {
    now = DateTime(2026, 11, 27, 9);
    links = MockAccountLinkService(clock: () => now, random: Random(1));
  });

  Future<LinkCode> codeFor(SignedInAccount traveller) async =>
      ((await links.createCode(traveller)) as LinkCodeCreated).code;

  Future<AccountLink> request(SignedInAccount caretaker) async {
    final code = await codeFor(asha);
    return ((await links.requestLink(
      caretaker: caretaker,
      code: code.code,
    )) as LinkRequestSent).link;
  }

  test('empty by default and local to this app session', () async {
    final fresh = MockAccountLinkService();
    expect(fresh.isLocalOnly, isTrue);
    expect(await fresh.linkedTravellers(carer.id), isEmpty);
    expect(await fresh.linkedCaretakers(asha.id), isEmpty);
    expect(await fresh.pendingForTraveller(asha.id), isEmpty);
  });

  group('codes', () {
    test('only travellers make codes; random, 10 minutes', () async {
      expect(await links.createCode(carer), isA<LinkCodeNotAllowed>());
      final first = await codeFor(asha);
      expect(
        first.code,
        matches(RegExp(r'^SAR-[0-9A-HJKMNP-TV-Z]{4}-[0-9A-HJKMNP-TV-Z]{4}$')),
      );
      expect(first.expiresAt, now.add(const Duration(minutes: 10)));
      final second = await codeFor(asha);
      expect(second.code, isNot(first.code));
      // A new code replaces the old one.
      expect(
        await links.requestLink(caretaker: carer, code: first.code),
        isA<LinkCodeInvalid>(),
      );
      expect((await links.currentCode(asha.id))!.code, second.code);
    });

    test('codes are read without SAR, spaces, dashes or case', () async {
      final code = await codeFor(asha);
      final digits = code.code.substring(4).replaceAll('-', '');
      expect(
        LinkCode.normalize(
          'sar ${digits.substring(0, 4).toLowerCase()} '
          '${digits.substring(4)}',
        ),
        digits,
      );
      expect(
        await links.requestLink(caretaker: carer, code: digits),
        isA<LinkRequestSent>(),
      );
    });

    test('unknown, expired and used codes are refused', () async {
      expect(
        await links.requestLink(caretaker: carer, code: 'SAR-0000-0000'),
        isA<LinkCodeInvalid>(),
      );
      expect(
        await links.requestLink(caretaker: carer, code: 'hello'),
        isA<LinkCodeInvalid>(),
      );

      final expiring = await codeFor(asha);
      now = now.add(const Duration(minutes: 10));
      expect(
        await links.requestLink(caretaker: carer, code: expiring.code),
        isA<LinkCodeExpired>(),
      );

      final once = await codeFor(asha);
      expect(
        await links.requestLink(caretaker: carer, code: once.code),
        isA<LinkRequestSent>(),
      );
      expect(
        await links.requestLink(caretaker: other, code: once.code),
        isA<LinkCodeAlreadyUsed>(),
      );
    });
  });

  group('requests', () {
    test('wrong role and self-linking are refused', () async {
      final code = await codeFor(asha);
      expect(
        await links.requestLink(caretaker: asha, code: code.code),
        isA<LinkRequestNotAllowed>(),
      );
      const sameId = SignedInAccount(
        id: 'traveller:asha',
        role: UserRole.caretaker,
        name: 'Asha',
      );
      expect(
        await links.requestLink(caretaker: sameId, code: code.code),
        isA<LinkRequestNotAllowed>(),
      );
      // The code is still unused after refusals.
      expect(
        await links.requestLink(caretaker: carer, code: code.code),
        isA<LinkRequestSent>(),
      );
    });

    test('one pending request per pair; the code is kept', () async {
      await request(carer);
      final again = await codeFor(asha);
      final result = await links.requestLink(
        caretaker: carer,
        code: again.code,
      );
      expect((result as LinkAlreadyPending).travellerName, 'Asha');
      expect((await links.currentCode(asha.id))!.code, again.code);
      expect(await links.pendingForTraveller(asha.id), hasLength(1));
    });

    test('a pending request grants no access anywhere', () async {
      await request(carer);
      expect(await links.linkedTravellers(carer.id), isEmpty);
      expect(await links.linkedCaretakers(asha.id), isEmpty);
      await expectLater(
        MockPlacesService(links: links)
            .placesForCaretaker(caretakerId: carer.id, travellerId: asha.id),
        throwsA(isA<PlacesAccessDeniedException>()),
      );
      await expectLater(
        MockTripHistoryService(links: links)
            .tripsForCaretaker(caretakerId: carer.id, travellerId: asha.id),
        throwsA(isA<TripsAccessDeniedException>()),
      );
      await expectLater(
        MockAlertService(links: links)
            .alerts(caretakerId: carer.id, travellerId: asha.id),
        throwsA(isA<AlertsAccessDeniedException>()),
      );
      await expectLater(
        MockJourneyMonitorService(links: links)
            .currentJourney(caretakerId: carer.id, travellerId: asha.id),
        throwsA(isA<JourneyAccessDeniedException>()),
      );
      expect(
        await MockPlaceRequestService(links: links).status(asha.id),
        isA<NoCaretakerLinked>(),
      );
    });
  });

  group('decisions', () {
    test('only that traveller can decide', () async {
      final link = await request(carer);
      const someoneElse = SignedInAccount(
        id: 'traveller:someone',
        role: UserRole.traveller,
        name: 'Someone',
      );
      expect(
        await links.approve(traveller: someoneElse, linkId: link.id),
        isA<LinkDecisionNotPending>(),
      );
      expect(
        await links.approve(traveller: carer, linkId: link.id),
        isA<LinkDecisionNotPending>(),
      );
      expect(await links.linkedTravellers(carer.id), isEmpty);
    });

    test('approval links both sides and every service', () async {
      final link = await request(carer);
      final result = await links.approve(traveller: asha, linkId: link.id);
      expect((result as LinkApproved).link.status, LinkStatus.active);
      expect((await links.linkedTravellers(carer.id)).single.name, 'Asha');
      expect((await links.linkedCaretakers(asha.id)).single.name, 'Carer');
      expect(await links.pendingForTraveller(asha.id), isEmpty);
      expect(
        await MockPlacesService(links: links)
            .placesForCaretaker(caretakerId: carer.id, travellerId: asha.id),
        isNotEmpty,
      );
      expect(
        await MockPlaceRequestService(links: links).status(asha.id),
        isA<ReadyToRequest>(),
      );
      // Deciding twice does nothing.
      expect(
        await links.decline(traveller: asha, linkId: link.id),
        isA<LinkDecisionNotPending>(),
      );
      final code = await codeFor(asha);
      expect(
        await links.requestLink(caretaker: carer, code: code.code),
        isA<LinkAlreadyActive>(),
      );
    });

    test('declining grants nothing; the caretaker sees it', () async {
      final link = await request(carer);
      expect(
        await links.decline(traveller: asha, linkId: link.id),
        isA<LinkDeclined>(),
      );
      expect(await links.linkedTravellers(carer.id), isEmpty);
      expect(await links.linkedCaretakers(asha.id), isEmpty);
      expect(
        (await links.requestsFromCaretaker(carer.id)).single.status,
        LinkStatus.declined,
      );
      // A new code allows a new request.
      expect(await request(carer), isA<AccountLink>());
      expect(
        (await links.requestsFromCaretaker(carer.id)).single.status,
        LinkStatus.pending,
      );
    });
  });
}
