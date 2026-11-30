import '../models/travel_route.dart';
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
      for (final value in items) {
        if (value is Map && value['name'] == 'home' && value['id'] != placeId) {
          home = value;
          break;
        }
      }
      if (home == null || home['id'] is! String) return const [];

      final options = await _client.get(
        '/api/routes',
        query: {
          'originPlaceId': home['id'] as String,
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
        final details = await _client.get('/api/routes/${option['id']}');
        routes.add(_route(details['route'], placeId));
      }
      return routes;
    } on ApiFailure catch (failure) {
      if (failure.kind == ApiErrorKind.notFound) return const [];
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
        JourneyStep(kind: stepKind, instruction: step[language] as String),
      );
    }
    return TravelRoute(
      id: value['id'] as String,
      placeId: placeId,
      kind: kind,
      steps: steps,
      durationMinutes: value['estimatedMinutes'] as int?,
    );
  }
}
