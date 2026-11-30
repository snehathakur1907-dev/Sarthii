import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarthi/l10n/generated/app_localizations.dart';
import 'package:sarthi/mock/mock_route_service.dart';
import 'package:sarthi/models/travel_route.dart';
import 'package:sarthi/utils/route_format.dart';

import 'fixtures/route_fixtures.dart';

TravelRoute route(List<JourneyStep> steps) =>
    TravelRoute(id: 'r', placeId: 'p', kind: RouteKind.easiest, steps: steps);

void main() {
  group('route completeness', () {
    test('a full bus route and a walking route can start', () {
      expect(easiest('p').isComplete, isTrue);
      expect(walkingOnly('p').isComplete, isTrue);
      expect(
        route(const [walk, board, getOff, walk, board, getOff, arrive])
            .isComplete,
        isTrue,
      );
    });

    test('incomplete routes say why', () {
      expect(route(const []).issues, [RouteIssue.noSteps]);
      expect(incompleteFastest('p').issues, [
        RouteIssue.unmatchedBus,
        RouteIssue.doesNotArrive,
      ]);
      expect(route(const [walk, board, getOff]).issues, [
        RouteIssue.doesNotArrive,
      ]);
      expect(route(const [walk, getOff, arrive]).issues, [
        RouteIssue.unmatchedBus,
      ]);
      expect(route(const [walk, board, board, getOff, arrive]).issues, [
        RouteIssue.unmatchedBus,
      ]);
      expect(
        route(const [
          JourneyStep(kind: StepKind.walkToDestination, instruction: ' '),
        ]).issues,
        [RouteIssue.emptyInstruction],
      );
    });
  });

  group('route summaries show only supplied figures', () {
    final en = lookupAppLocalizations(const Locale('en'));
    final ne = lookupAppLocalizations(const Locale('ne'));

    test('English', () {
      expect(routeButtonLabel(en, 'en', easiest('p')), 'Easiest · 35 min');
      expect(
        routeSummary(en, 'en', easiest('p')),
        '1 bus · 5 min walk · 4 steps',
      );
      expect(
        routeSummary(en, 'en', incompleteFastest('p')),
        '2 buses · change once · 4 steps · Not complete yet',
      );
      expect(routeButtonLabel(en, 'en', walkingOnly('p')), 'Less walking');
      expect(routeSummary(en, 'en', walkingOnly('p')), '1 step');
    });

    test('Nepali uses Nepali words and digits', () {
      expect(
        routeButtonLabel(ne, 'ne', easiest('p')),
        'सबैभन्दा सजिलो · ३५ मिनेट',
      );
      expect(routeSummary(ne, 'ne', easiest('p')), contains('५ मिनेट हिँडाइ'));
    });
  });

  test('the route mock is empty by default and per traveller', () async {
    expect(
      await MockRouteService().routesTo(travellerId: 't1', placeId: 'p'),
      isEmpty,
    );
    final service = MockRouteService(
      routes: {
        't1': {
          'p': [easiest('p')],
        },
      },
    );
    expect(
      await service.routesTo(travellerId: 't1', placeId: 'p'),
      hasLength(1),
    );
    expect(await service.routesTo(travellerId: 't2', placeId: 'p'), isEmpty);
  });
}
