import '../models/travel_route.dart';
import '../models/saved_place.dart';
import 'api_client.dart';
import 'route_service.dart';

/// Uses the saved `home` destination as the only honest origin available to
/// the current UI. If no home is stored, the screen receives the required
/// empty state rather than routes from an invented starting point.
class ApiRouteService implements RouteService {
  const ApiRouteService(this._client, this._languageCode);

  final ApiClient _client;
  final String Function() _languageCode;

  @override
  Future<List<TravelRoute>> routesTo({
    required String travellerId,
    required String placeId,
  }) async {
    try {
      final destinations = await _client.get(
        '/api/destinations',
        query: const {'limit': 50},
      );
      final items = destinations['items'];
      if (items is! List) throw const ApiFailure(ApiErrorKind.serviceFailed);
      Map? home;
      Map? destination;
      for (final value in items) {
        if (value is Map && value['id'] == placeId) destination = value;
        if (value is Map &&
            value['name'] is String &&
            (value['name'] as String).trim().toLowerCase() == 'home' &&
            value['id'] != placeId) {
          home = value;
          break;
        }
      }
      final configuredOriginId = destination?['originPlaceId'];
      final originId = configuredOriginId is String
          ? configuredOriginId
          : home?['id'];
      if (originId is! String) return const [];

      final options = await _client.get(
        '/api/routes',
        query: {
          'originPlaceId': originId,
          'destinationPlaceId': placeId,
          'limit': 50,
        },
      );
      final values = options['items'];
      if (values is! List) throw const ApiFailure(ApiErrorKind.serviceFailed);
      final routes = <TravelRoute>[];
      for (final option in values) {
        if (option is! Map || option['id'] is! String) {
          throw const ApiFailure(ApiErrorKind.serviceFailed);
        }
        if (option['routeType'] != 'walking' &&
            option['routeType'] != 'walking_bus') {
          continue;
        }
        final details = await _client.get('/api/routes/${option['id']}');
        routes.add(_route(details['route'], placeId));
      }
      return routes;
    } on ApiFailure catch (failure) {
      if (failure.kind == ApiErrorKind.notFound) return const [];
      throw const RoutesUnavailableException();
    }
  }

  @override
  Future<TravelRoute> resolveCurrentOrigin({
    required String routeId,
    required String placeId,
    required GeoPoint position,
  }) async {
    try {
      final data = await _client.post(
        '/api/routes/$routeId/current-origin',
        body: {'latitude': position.latitude, 'longitude': position.longitude},
      );
      return _route(data['route'], placeId);
    } on ApiFailure {
      throw const RoutesUnavailableException();
    }
  }

  TravelRoute _route(Object? value, String placeId) {
    if (value is! Map ||
        value['id'] is! String ||
        value['routeType'] is! String ||
        value['verificationStatus'] != 'verified' ||
        value['verificationSource'] is! String ||
        value['verifiedAt'] is! String ||
        value['steps'] is! List) {
      throw const ApiFailure(ApiErrorKind.serviceFailed);
    }
    final kind = switch (value['routeType']) {
      'easiest' => RouteKind.easiest,
      'fastest' => RouteKind.fastest,
      'less_walking' => RouteKind.lessWalking,
      'walking' => RouteKind.walking,
      'walking_bus' => RouteKind.walkingBus,
      _ => throw const ApiFailure(ApiErrorKind.serviceFailed),
    };
    final rawSteps = (value['steps'] as List).cast<Object?>();
    final language = _languageCode() == 'ne'
        ? 'instructionNe'
        : 'instructionEn';
    final steps = <JourneyStep>[];
    for (var index = 0; index < rawSteps.length; index++) {
      final step = rawSteps[index];
      if (step is! Map ||
          step[language] is! String ||
          step['stepType'] is! String) {
        throw const ApiFailure(ApiErrorKind.serviceFailed);
      }
      final type = step['stepType'] as String;
      final isLast = index == rawSteps.length - 1;
      final stepKind = switch (type) {
        'walk' => isLast ? StepKind.walkToDestination : StepKind.walkToStop,
        'wait' => StepKind.walkToStop,
        'board' => StepKind.board,
        'ride' => StepKind.ride,
        'transfer' => StepKind.transfer,
        'alight' => StepKind.getOff,
        'arrive' => StepKind.walkToDestination,
        _ => throw const ApiFailure(ApiErrorKind.serviceFailed),
      };
      steps.add(
        JourneyStep(
          kind: stepKind,
          instruction: step[language] as String,
          position: step['latitude'] is num && step['longitude'] is num
              ? GeoPoint(
                  (step['latitude'] as num).toDouble(),
                  (step['longitude'] as num).toDouble(),
                )
              : null,
        ),
      );
    }
    return TravelRoute(
      id: value['id'] as String,
      placeId: placeId,
      kind: kind,
      steps: steps,
      durationMinutes: value['estimatedMinutes'] as int?,
      busCount: kind == RouteKind.walkingBus ? 1 : 0,
      geometry: value['geometry'] is List
          ? (value['geometry'] as List)
                .whereType<Map>()
                .map(
                  (point) => GeoPoint(
                    (point['latitude'] as num).toDouble(),
                    (point['longitude'] as num).toDouble(),
                  ),
                )
                .toList()
          : const [],
      originMode:
          value['origin'] is Map &&
              (value['origin'] as Map)['currentLocation'] == true
          ? PlaceOriginMode.travellerCurrent
          : PlaceOriginMode.savedPlace,
    );
  }
}
