import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarthi/l10n/generated/app_localizations.dart';
import 'package:sarthi/mock/mock_route_service.dart';
import 'package:sarthi/mock/practice_journey.dart';
import 'package:sarthi/models/saved_place.dart';
import 'package:sarthi/models/signed_in_account.dart';
import 'package:sarthi/models/travel_route.dart';
import 'package:sarthi/models/user_role.dart';
import 'package:sarthi/providers/journey_state.dart';
import 'package:sarthi/providers/session_state.dart';

import 'fixtures/route_fixtures.dart';

const place = SavedPlace(id: 'p', kind: PlaceKind.centre);
const asha = SignedInAccount(id: 't1', role: UserRole.traveller, name: 'A');

TravelRoute route(List<JourneyStep> steps) =>
    TravelRoute(id: 'r', placeId: 'p', kind: RouteKind.easiest, steps: steps);

void main() {
  test('riding and changing buses only happen on a bus', () {
    expect(withChange('p').isComplete, isTrue);
    expect(route(const [walk, ride, board, getOff, arrive]).issues, [
      RouteIssue.unmatchedBus,
    ]);
    expect(route(const [walk, change, arrive]).issues, [
      RouteIssue.unmatchedBus,
    ]);
  });

  group('JourneyState', () {
    late SessionState session;
    late JourneyState journey;

    setUp(() {
      session = SessionState()..signIn(asha);
      journey = JourneyState(session);
    });

    test('only a complete route with a traveller can start', () {
      expect(
        journey.start(
          JourneyPlan(
            place: place,
            route: incompleteFastest('p'),
            destinationName: 'Centre',
          ),
        ),
        isFalse,
      );
      expect(journey.isActive, isFalse);
      session.signOut();
      expect(
        journey.start(
          JourneyPlan(
            place: place,
            route: easiest('p'),
            destinationName: 'Centre',
          ),
        ),
        isFalse,
      );
    });

    test('moves on only from the step shown, once per tap', () {
      journey.start(
        JourneyPlan(
          place: place,
          route: easiest('p'),
          destinationName: 'Centre',
        ),
      );
      expect(journey.advance(0), isTrue);
      // A second tap on step 0 (a double tap) is ignored.
      expect(journey.advance(0), isFalse);
      expect(journey.step, 1);
      expect(journey.back(), isTrue);
      expect(journey.back(), isFalse);
      for (var i = 0; i < 4; i++) {
        expect(journey.advance(i), isTrue);
      }
      expect(journey.arrived, isTrue);
      expect(journey.advance(3), isFalse);
      expect(journey.back(), isFalse);
    });

    test('signing out ends the journey', () {
      journey.start(
        JourneyPlan(
          place: place,
          route: easiest('p'),
          destinationName: 'Centre',
        ),
      );
      session.signOut();
      expect(journey.isActive, isFalse);
    });
  });

  test('the practice journey is complete, practice, and not a route', () async {
    final plan = practiceJourney(lookupAppLocalizations(const Locale('en')));
    expect(plan.isPractice, isTrue);
    expect(plan.route.isComplete, isTrue);
    expect(plan.route.steps.map((s) => s.kind), [
      StepKind.walkToStop,
      StepKind.board,
      StepKind.ride,
      StepKind.getOff,
      StepKind.walkToDestination,
    ]);
    expect(
      await MockRouteService().routesTo(
        travellerId: 't1',
        placeId: practicePlaceId,
      ),
      isEmpty,
    );
  });
}
