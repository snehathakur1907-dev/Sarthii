import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:sarthi/config/app_config.dart';
import 'package:sarthi/mock/mock_places_service.dart';
import 'package:sarthi/models/saved_place.dart';
import 'package:sarthi/models/signed_in_account.dart';
import 'package:sarthi/models/travel_route.dart';
import 'package:sarthi/models/user_role.dart';
import 'package:sarthi/routes/app_route_names.dart';
import 'package:sarthi/services/api_client.dart';
import 'package:sarthi/services/api_route_service.dart';
import 'package:sarthi/services/auth_service.dart';
import 'package:sarthi/services/route_service.dart';

import 'helpers/fake_auth_service.dart';
import 'helpers/pump_app.dart';

typedef _RecordedRequest = ({String path, Map<String, Object>? query});

class _FixtureRouteClient extends ApiClient {
  _FixtureRouteClient({
    required this.homeName,
    this.failurePath,
    this.routeAvailable = true,
  }) : super(
         AppConfig(
           apiBaseUrl: 'http://localhost:3000',
           isProduction: false,
           mode: AppMode.development,
         ),
       );

  final String? homeName;
  final String? failurePath;
  final bool routeAvailable;
  final requests = <_RecordedRequest>[];

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, Object>? query,
    bool authenticated = true,
  }) async {
    requests.add((path: path, query: query));
    if (path == failurePath) {
      throw const ApiFailure(ApiErrorKind.noConnection);
    }
    if (path == '/api/destinations') {
      return {
        'success': true,
        'message': 'Destinations retrieved',
        'items': [
          if (homeName case final name?) {'id': '7', 'name': name},
          {'id': '10', 'name': 'Phase 8.3 GPS Test Point'},
        ],
        'nextAfterId': null,
      };
    }
    if (path == '/api/routes') {
      return {
        'success': true,
        'message': 'Route options retrieved',
        'items': [
          if (routeAvailable)
            {
              'id': '6',
              'travellerId': '5',
              'origin': {'id': '7', 'name': 'Home'},
              'destination': {'id': '10', 'name': 'Phase 8.3 GPS Test Point'},
              'routeType': 'walking_bus',
              'displayName': 'Navigation Demo Walking + Bus',
              'estimatedMinutes': 8,
              'transportSummary':
                  'Fictional emulator journey; no live transport service',
              'version': 1,
              'verificationStatus': 'verified',
              'verificationSource':
                  'SARTHI Phase 8.3 fictional emulator-only fixture',
              'verifiedAt': '2026-11-29T00:00:00.000Z',
            },
        ],
        'nextAfterId': null,
      };
    }
    if (path == '/api/routes/6') {
      return {
        'success': true,
        'message': 'Route details retrieved',
        'route': {
          'id': '6',
          'travellerId': '5',
          'origin': {'id': '7', 'name': 'Home'},
          'destination': {'id': '10', 'name': 'Phase 8.3 GPS Test Point'},
          'routeType': 'walking_bus',
          'displayName': 'Navigation Demo Walking + Bus',
          'estimatedMinutes': 8,
          'transportSummary':
              'Fictional emulator journey; no live transport service',
          'version': 1,
          'verificationStatus': 'verified',
          'verificationSource':
              'SARTHI Phase 8.3 fictional emulator-only fixture',
          'verifiedAt': '2026-11-29T00:00:00.000Z',
          'steps': const [
            {
              'id': '1',
              'sequence': 1,
              'stepType': 'walk',
              'instructionEn': 'Walk to the test stop.',
              'instructionNe': 'परीक्षण बिसौनीसम्म हिँड्नुहोस्।',
              'landmarkName': 'Fictional test stop',
            },
            {
              'id': '2',
              'sequence': 2,
              'stepType': 'wait',
              'instructionEn': 'Wait at the test stop.',
              'instructionNe': 'परीक्षण बिसौनीमा पर्खनुहोस्।',
              'landmarkName': 'Fictional test stop',
            },
            {
              'id': '3',
              'sequence': 3,
              'stepType': 'board',
              'instructionEn': 'Get on the fictional test bus.',
              'instructionNe': 'काल्पनिक परीक्षण बस चढ्नुहोस्।',
              'landmarkName': 'Fictional test stop',
            },
            {
              'id': '4',
              'sequence': 4,
              'stepType': 'ride',
              'instructionEn': 'Stay on the test bus.',
              'instructionNe': 'परीक्षण बसमै बसिरहनुहोस्।',
              'landmarkName': 'Fictional test street',
            },
            {
              'id': '5',
              'sequence': 5,
              'stepType': 'alight',
              'instructionEn': 'Get off at the test point.',
              'instructionNe': 'परीक्षण स्थानमा ओर्लनुहोस्।',
              'landmarkName': 'Fictional GPS test point',
            },
            {
              'id': '6',
              'sequence': 6,
              'stepType': 'arrive',
              'instructionEn': 'You have reached the GPS test point.',
              'instructionNe': 'तपाईं GPS परीक्षण स्थानमा पुग्नुभयो।',
              'landmarkName': 'Fictional GPS test point',
            },
          ],
        },
      };
    }
    throw StateError('Unexpected request: $path');
  }
}

void main() {
  group('API route origin normalization', () {
    for (final homeName in ['Home', 'home', 'HOME', '  Home  ']) {
      test('discovers the fixture route when origin is "$homeName"', () async {
        final client = _FixtureRouteClient(homeName: homeName);
        final routes = await ApiRouteService(
          client,
          () => 'en',
        ).routesTo(travellerId: '5', placeId: '10');

        expect(routes, hasLength(1));
        expect(routes.single.id, '6');
        expect(routes.single.placeId, '10');
        expect(routes.single.kind, RouteKind.walkingBus);
        expect(routes.single.durationMinutes, 8);
        expect(routes.single.steps, hasLength(6));
        expect(routes.single.steps.first.instruction, 'Walk to the test stop.');
        expect(routes.single.steps.last.kind, StepKind.walkToDestination);
        expect(routes.single.isComplete, isTrue);
        expect(client.requests, hasLength(3));
        expect(client.requests[1].path, '/api/routes');
        expect(client.requests[1].query, {
          'originPlaceId': '7',
          'destinationPlaceId': '10',
          'limit': 50,
        });
        expect(client.requests[2].path, '/api/routes/6');
      });
    }

    test('keeps the honest empty state when no home origin exists', () async {
      final client = _FixtureRouteClient(homeName: null);

      expect(
        await ApiRouteService(
          client,
          () => 'en',
        ).routesTo(travellerId: '5', placeId: '10'),
        isEmpty,
      );
      expect(client.requests.map((request) => request.path), [
        '/api/destinations',
      ]);
    });

    test('parses the fixture steps in Nepali', () async {
      final client = _FixtureRouteClient(homeName: 'Home');
      final routes = await ApiRouteService(
        client,
        () => 'ne',
      ).routesTo(travellerId: '5', placeId: '10');

      expect(routes.single.steps, hasLength(6));
      expect(
        routes.single.steps.first.instruction,
        'परीक्षण बिसौनीसम्म हिँड्नुहोस्।',
      );
      expect(
        routes.single.steps.last.instruction,
        'तपाईं GPS परीक्षण स्थानमा पुग्नुभयो।',
      );
    });

    test('keeps the honest empty state when the API has no route', () async {
      final client = _FixtureRouteClient(
        homeName: 'Home',
        routeAvailable: false,
      );

      expect(
        await ApiRouteService(
          client,
          () => 'en',
        ).routesTo(travellerId: '5', placeId: '10'),
        isEmpty,
      );
      expect(client.requests.map((request) => request.path), [
        '/api/destinations',
        '/api/routes',
      ]);
    });

    test('keeps API failures retryable', () async {
      final client = _FixtureRouteClient(
        homeName: 'Home',
        failurePath: '/api/routes',
      );

      expect(
        () => ApiRouteService(
          client,
          () => 'en',
        ).routesTo(travellerId: '5', placeId: '10'),
        throwsA(isA<RoutesUnavailableException>()),
      );
    });
  });

  testWidgets('displays the parsed Phase 8.3 fixture route on J01', (
    tester,
  ) async {
    final client = _FixtureRouteClient(homeName: 'Home');
    await pumpApp(
      tester,
      AppRoutePaths.travellerSignIn,
      authService: FakeAuthService()
        ..signInResult = const SignInSuccess(
          SignedInAccount(
            id: '5',
            role: UserRole.traveller,
            name: 'Test Traveller',
          ),
        ),
      placesService: MockPlacesService(
        seedSamplePlaces: false,
        places: const {
          '5': [
            SavedPlace(
              id: '10',
              kind: PlaceKind.other,
              name: 'Phase 8.3 GPS Test Point',
            ),
          ],
        },
      ),
      routeService: ApiRouteService(client, () => 'en'),
    );
    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('sign-in-identifier')),
        matching: find.byType(EditableText),
      ),
      'traveller@example.com',
    );
    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('sign-in-password')),
        matching: find.byType(EditableText),
      ),
      'test password',
    );
    await tapVisible(tester, find.byKey(const Key('sign-in-submit')));
    await tapVisible(tester, find.byKey(const ValueKey('place-10')));

    expect(find.text('Going to Phase 8.3 GPS Test Point'), findsOneWidget);
    expect(find.text('Walking + Bus · 8 min'), findsOneWidget);
    expect(find.textContaining('6 steps'), findsOneWidget);
    expect(find.byKey(const Key('route-6')), findsOneWidget);
    expect(find.byKey(const Key('no-routes')), findsNothing);
    expect(find.byKey(const Key('routes-load-failed')), findsNothing);
  });
}
