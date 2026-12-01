import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sarthi/models/linked_caretaker.dart';
import 'package:sarthi/mock/mock_account_link_service.dart';
import 'package:sarthi/mock/mock_place_request_service.dart';
import 'package:sarthi/mock/mock_trip_history_service.dart';
import 'package:sarthi/models/signed_in_account.dart';
import 'package:sarthi/models/trip_record.dart';
import 'package:sarthi/models/user_role.dart';
import 'package:sarthi/routes/app_route_names.dart';
import 'package:sarthi/screens/traveller/home/traveller_home_screen.dart';
import 'package:sarthi/screens/traveller/new_place/new_place_screen.dart';
import 'package:sarthi/screens/traveller/place_request/place_request_screen.dart';
import 'package:sarthi/screens/traveller/trip_history/trip_history_screen.dart';
import 'package:sarthi/services/auth_service.dart';
import 'package:sarthi/services/place_request_service.dart';
import 'package:sarthi/services/trip_history_service.dart';

import '../helpers/fake_auth_service.dart';
import '../helpers/pump_app.dart';
import '../helpers/pump_sarthi.dart';

Finder field(String key) =>
    find.descendant(of: find.byKey(Key(key)), matching: find.byType(TextField));

String path(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(Scaffold).last))
        .routerDelegate
        .currentConfiguration
        .uri
        .path;

void go(WidgetTester tester, String location) =>
    GoRouter.of(tester.element(find.byType(Scaffold).last)).go(location);

Future<void> systemBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

Future<void> signInAs(
  WidgetTester tester, {
  String id = 't1',
  PlaceRequestService? requests,
  TripHistoryService? trips,
  String language = 'en',
  Size size = figmaPhone,
  double textScale = 1,
}) async {
  await pumpApp(
    tester,
    AppRoutePaths.travellerSignIn,
    language: language,
    size: size,
    textScale: textScale,
    placeRequestService: requests,
    tripHistoryService: trips,
    authService: FakeAuthService()
      ..signInResult = SignInSuccess(
        SignedInAccount(id: id, role: UserRole.traveller, name: 'Test Person'),
      ),
  );
  await tester.enterText(field('sign-in-identifier'), 'me@example.com');
  await tester.enterText(field('sign-in-password'), 'any password');
  await tapVisible(tester, find.byKey(const Key('sign-in-submit')));
}

// Traveller-side fake: caretaker calls are not used here.
class _ScriptedRequests extends Fake implements PlaceRequestService {
  _ScriptedRequests(this.statusResult, this.sendResult);

  PlaceRequestStatus statusResult;
  PlaceRequestResult sendResult;
  int sends = 0;

  /// When set, sends wait for it, keeping the first request in flight.
  Completer<void>? hold;

  @override
  Future<PlaceRequestStatus> status(String travellerId) async => statusResult;

  @override
  Future<PlaceRequestResult> sendRequest(
    String travellerId, {
    String? targetLinkId,
    String? requestText,
  }) async {
    sends++;
    await hold?.future;
    return sendResult;
  }
}

// Traveller-side fake: caretaker calls are not used here.
class _FlakyTrips extends Fake implements TripHistoryService {
  int calls = 0;

  @override
  Future<List<TripRecord>> recentTrips(String travellerId) async {
    calls++;
    if (calls == 1) throw const TripsUnavailableException();
    return const [];
  }
}

final now = DateTime.now();

List<TripRecord> sampleTrips(String owner) => [
  TripRecord(
    id: '$owner-old',
    fromName: 'Place A',
    toName: 'Place B',
    // A fixed time yesterday, so the test passes at any hour (now − 25 h
    // fell two days back just after midnight).
    startedAt: DateTime(now.year, now.month, now.day - 1, 8, 5),
    endedAt: DateTime(now.year, now.month, now.day - 1, 8, 40),
    outcome: TripOutcome.endedEarly,
  ),
  TripRecord(
    id: '$owner-new',
    fromName: 'Place C',
    toName: 'Work / Centre',
    startedAt: DateTime(now.year, now.month, now.day, 8, 5),
    endedAt: DateTime(now.year, now.month, now.day, 8, 40),
    outcome: TripOutcome.arrived,
    placeId: '$owner-centre',
  ),
];

/// Test fixture: traveller t1 actively linked to "Carer One" in the shared
/// link store, which the request service reads.
MockPlaceRequestService carerOneRequests() => MockPlaceRequestService(
  links: MockAccountLinkService.byTraveller(const {
    't1': [LinkedCaretaker(id: 'c-1', name: 'Carer One')],
  }),
);

void main() {
  group('N02/N03 new-place request', () {
    testWidgets('linked caretaker: request, confirmation, then pending', (
      tester,
    ) async {
      final requests = carerOneRequests();
      await signInAs(tester, requests: requests);
      await tapVisible(tester, find.byKey(const Key('new-place-card')));
      await tapVisible(tester, find.byKey(const Key('ask-caretaker-place')));

      expect(find.text('Ask Carer One for a place'), findsOneWidget);
      expect(find.text('Send a request to Carer One.'), findsOneWidget);
      await expectAccessibleGuidelines(tester);

      await tapVisible(tester, find.byKey(const Key('place-request-send')));
      expect(find.text('Request sent'), findsOneWidget);
      expect(
        find.text('Carer One can now see your request to add a place.'),
        findsOneWidget,
      );

      // Back from N03 goes home and cannot resend the request.
      await systemBack(tester);
      expect(find.byType(TravellerHomeScreen), findsOneWidget);

      await tapVisible(tester, find.byKey(const Key('new-place-card')));
      await tapVisible(tester, find.byKey(const Key('ask-caretaker-place')));
      expect(find.text('Request already sent'), findsOneWidget);
      expect(find.byKey(const Key('place-request-send')), findsNothing);
    });

    testWidgets('requests are kept per traveller', (tester) async {
      final requests = carerOneRequests();
      await signInAs(tester, id: 't2', requests: requests);
      go(tester, AppRoutePaths.travellerPlaceRequest);
      await tester.pumpAndSettle();
      expect(find.text('No caretaker linked'), findsOneWidget);
      expect(find.text('Carer One'), findsNothing);
    });

    testWidgets('a failed send says so and offers Send again', (tester) async {
      final requests = _ScriptedRequests(
        const ReadyToRequest('Carer One'),
        const PlaceRequestUnavailable(),
      )..hold = Completer<void>();
      await signInAs(tester, requests: requests);
      go(tester, AppRoutePaths.travellerPlaceRequest);
      await tester.pumpAndSettle();
      final send = find.byKey(const Key('place-request-send'));
      await tester.ensureVisible(send);
      await tester.pumpAndSettle();
      // A second tap while the first request is in flight is ignored.
      await tester.tap(send);
      await tester.pump();
      await tester.tap(send, warnIfMissed: false);
      await tester.pump();
      expect(requests.sends, 1);
      requests.hold!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Request sent'), findsNothing);
      expect(
        find.text(
          'Your request could not be sent right now. Please try again later.',
        ),
        findsOneWidget,
      );
      await tapVisible(tester, find.byKey(const Key('place-request-cancel')));
      expect(find.byType(PlaceRequestScreen), findsNothing);
    });

    testWidgets('pending reported on send shows the pending state', (
      tester,
    ) async {
      final requests = _ScriptedRequests(
        const ReadyToRequest('Carer One'),
        const PlaceRequestAlreadyPending('Carer One'),
      );
      await signInAs(tester, requests: requests);
      go(tester, AppRoutePaths.travellerPlaceRequest);
      await tester.pumpAndSettle();
      requests.statusResult = const RequestPending('Carer One');
      await tapVisible(tester, find.byKey(const Key('place-request-send')));
      expect(find.text('Request already sent'), findsOneWidget);
      expect(find.text('Request sent'), findsNothing);
    });

    testWidgets('"Request sent" cannot be opened without confirmation', (
      tester,
    ) async {
      await signInAs(tester);
      go(tester, AppRoutePaths.travellerPlaceRequestSent);
      await tester.pumpAndSettle();
      expect(path(tester), AppRoutePaths.travellerPlaceRequest);
      expect(find.text('Request sent'), findsNothing);
    });

    testWidgets('Nepali request screen uses the caretaker name', (
      tester,
    ) async {
      await signInAs(tester, language: 'ne', requests: carerOneRequests());
      go(tester, AppRoutePaths.travellerPlaceRequest);
      await tester.pumpAndSettle();
      expect(find.text('Carer Oneलाई ठाउँ माग्नुहोस्'), findsOneWidget);
    });
  });

  group('Y01/Y02 recent trips', () {
    testWidgets('lists this traveller\'s trips newest first', (tester) async {
      final trips = MockTripHistoryService(
        trips: {'t1': sampleTrips('t1'), 't2': sampleTrips('t2')},
      );
      await signInAs(tester, trips: trips);
      await tapVisible(tester, find.byKey(const Key('recent-trips')));

      expect(find.byType(TripHistoryScreen), findsOneWidget);
      final newest = tester.getRect(find.byKey(const ValueKey('trip-t1-new')));
      final older = tester.getRect(find.byKey(const ValueKey('trip-t1-old')));
      expect(newest.top, lessThan(older.top));
      expect(find.text('Place C → Work / Centre'), findsOneWidget);
      expect(find.text('Today · Arrived'), findsOneWidget);
      expect(find.text('Yesterday · Ended early'), findsOneWidget);
      expect(find.byKey(const ValueKey('trip-t2-new')), findsNothing);
      expect(find.text('Repeat Work / Centre trip'), findsOneWidget);
      await expectAccessibleGuidelines(tester);
    });

    testWidgets('Y02 clears the previous trip when the link changes', (
      tester,
    ) async {
      final trips = MockTripHistoryService(
        trips: {'t1': sampleTrips('t1'), 't2': sampleTrips('t2')},
      );
      await signInAs(tester, trips: trips);
      go(tester, AppRoutePaths.travellerTrip('t1-new'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Place C → Work / Centre'), findsOneWidget);

      // Same screen, new id: the other trip, never the old one.
      go(tester, AppRoutePaths.travellerTrip('t1-old'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Place A → Place B'), findsOneWidget);
      expect(find.textContaining('Place C'), findsNothing);

      // Another traveller's trip: not found, and nothing stale is shown.
      go(tester, AppRoutePaths.travellerTrip('t2-new'));
      await tester.pumpAndSettle();
      expect(find.text('Trip not found'), findsOneWidget);
      expect(find.textContaining('Place A'), findsNothing);
      expect(find.textContaining('Place C'), findsNothing);
    });

    testWidgets('View last trip and a row open Y02', (tester) async {
      await signInAs(
        tester,
        trips: MockTripHistoryService(trips: {'t1': sampleTrips('t1')}),
      );
      go(tester, AppRoutePaths.travellerTrips);
      await tester.pumpAndSettle();

      await tapVisible(tester, find.byKey(const Key('view-last-trip')));
      expect(find.text('Trip completed'), findsOneWidget);
      expect(
        find.text('Place C → Work / Centre\nToday · 08:05–08:40'),
        findsOneWidget,
      );
      await tapVisible(tester, find.byKey(const Key('trip-back')));

      await tapVisible(tester, find.byKey(const ValueKey('trip-t1-old')));
      expect(find.text('Trip ended'), findsOneWidget);
      expect(find.textContaining('Place A → Place B'), findsOneWidget);
      await systemBack(tester);
      expect(find.byType(TripHistoryScreen), findsOneWidget);
    });

    testWidgets('Repeat opens route choice for the last destination', (
      tester,
    ) async {
      await signInAs(
        tester,
        trips: MockTripHistoryService(trips: {'t1': sampleTrips('t1')}),
      );
      go(tester, AppRoutePaths.travellerTrips);
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byKey(const Key('repeat-trip')));
      // The sample places mock gives t1 a "t1-centre" place.
      expect(find.text('Going to Work / Centre'), findsOneWidget);
      expect(find.byKey(const Key('no-routes')), findsOneWidget);
    });

    testWidgets('no Repeat once the destination is no longer saved', (
      tester,
    ) async {
      final trips = sampleTrips('t1');
      await signInAs(
        tester,
        trips: MockTripHistoryService(
          trips: {
            't1': [
              ...trips.take(1),
              TripRecord(
                id: 't1-removed',
                fromName: 'Place C',
                toName: 'Old place',
                startedAt: now,
                outcome: TripOutcome.arrived,
                placeId: 't1-no-longer-saved',
              ),
            ],
          },
        ),
      );
      go(tester, AppRoutePaths.travellerTrips);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('repeat-trip')), findsNothing);
      expect(find.byKey(const Key('view-last-trip')), findsOneWidget);
    });

    testWidgets('another traveller\'s trip id is not shown', (tester) async {
      await signInAs(
        tester,
        trips: MockTripHistoryService(trips: {'t2': sampleTrips('t2')}),
      );
      go(tester, AppRoutePaths.travellerTrip('t2-new'));
      await tester.pumpAndSettle();
      expect(find.text('Trip not found'), findsOneWidget);
      expect(find.textContaining('Place C'), findsNothing);
    });

    testWidgets('empty history has only Back', (tester) async {
      await signInAs(tester);
      go(tester, AppRoutePaths.travellerTrips);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('no-trips')), findsOneWidget);
      expect(find.byKey(const Key('repeat-trip')), findsNothing);
      expect(find.byKey(const Key('view-last-trip')), findsNothing);
    });

    testWidgets('a loading failure can be retried', (tester) async {
      final trips = _FlakyTrips();
      await signInAs(tester, trips: trips);
      go(tester, AppRoutePaths.travellerTrips);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('trips-load-failed')), findsOneWidget);
      await tapVisible(tester, find.byKey(const Key('trips-retry')));
      expect(find.byKey(const Key('no-trips')), findsOneWidget);
      expect(trips.calls, 2);
    });

    testWidgets('Nepali trip rows use Nepali words and digits', (tester) async {
      await signInAs(
        tester,
        language: 'ne',
        trips: MockTripHistoryService(trips: {'t1': sampleTrips('t1')}),
      );
      go(tester, AppRoutePaths.travellerTrip('t1-new'));
      await tester.pumpAndSettle();
      expect(find.text('यात्रा पूरा भयो'), findsOneWidget);
      expect(find.textContaining('आज · ०८:०५–०८:४०'), findsOneWidget);
    });
  });

  for (final language in ['en', 'ne']) {
    for (final location in [
      AppRoutePaths.travellerTrips,
      AppRoutePaths.travellerPlaceRequest,
      AppRoutePaths.travellerTrip('t1-new'),
    ]) {
      testWidgets('$language $location fits at 320 dp and 2x text', (
        tester,
      ) async {
        await signInAs(
          tester,
          language: language,
          size: narrowPhone,
          textScale: 2,
          requests: carerOneRequests(),
          trips: MockTripHistoryService(trips: {'t1': sampleTrips('t1')}),
        );
        go(tester, location);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.drag(
          find.byType(Scrollable).first,
          const Offset(0, -6000),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('signed out: request and trip screens are guarded', (
    tester,
  ) async {
    await pumpApp(tester, AppRoutePaths.travellerTrips);
    expect(path(tester), AppRoutePaths.travellerSignIn);
    expect(find.byType(NewPlaceScreen), findsNothing);
  });
}
