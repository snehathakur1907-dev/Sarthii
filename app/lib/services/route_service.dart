import '../models/travel_route.dart';
import '../models/saved_place.dart';

/// Thrown when routes cannot be loaded (for example no connection).
class RoutesUnavailableException implements Exception {
  const RoutesUnavailableException();
}

/// Ways to reach one of a traveller's saved places (J01). Routes will come
/// from verified local travel data and the backend; no endpoints are
/// assumed here, and the app never generates routes itself.
abstract interface class RouteService {
  /// Routes to [placeId] for [travellerId] only, in the order to show them.
  /// Empty when no route is known.
  Future<List<TravelRoute>> routesTo({
    required String travellerId,
    required String placeId,
  });

  Future<TravelRoute> resolveCurrentOrigin({
    required String routeId,
    required String placeId,
    required GeoPoint position,
  });
}
