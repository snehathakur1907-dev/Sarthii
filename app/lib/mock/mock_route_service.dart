import '../models/travel_route.dart';
import '../models/saved_place.dart';
import '../services/route_service.dart';

/// TEMPORARY in-memory routes, per traveller and place (FD8, 3G).
///
/// Empty by default: there is no verified route data for Nepal yet, and the
/// Figma routes (Kalanki, Ratnapark, Tripureshwor) are illustrations, so
/// the app says no route is ready instead of showing them as directions.
/// Tests pass [routes] (traveller id → place id → routes) as fixtures.
class MockRouteService implements RouteService {
  MockRouteService({
    Map<String, Map<String, List<TravelRoute>>> routes = const {},
  }) : _routes = {for (final e in routes.entries) e.key: Map.of(e.value)};

  final Map<String, Map<String, List<TravelRoute>>> _routes;

  @override
  Future<List<TravelRoute>> routesTo({
    required String travellerId,
    required String placeId,
  }) async => List.unmodifiable(
    _routes[travellerId]?[placeId] ?? const <TravelRoute>[],
  );

  @override
  Future<TravelRoute> resolveCurrentOrigin({
    required String routeId,
    required String placeId,
    required GeoPoint position,
  }) async {
    for (final route
        in _routes.values
            .expand((places) => places.values)
            .expand((routes) => routes)) {
      if (route.id == routeId) return route;
    }
    throw const RoutesUnavailableException();
  }
}
