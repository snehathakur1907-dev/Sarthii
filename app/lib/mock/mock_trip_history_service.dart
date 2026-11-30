import '../models/trip_record.dart';
import '../services/linked_traveller_service.dart';
import '../services/trip_history_service.dart';
import 'link_check.dart';

/// TEMPORARY in-memory trip history, kept per traveller id (FD8).
///
/// Empty by default: only finished real journeys are recorded (3G.3), and
/// trips are never invented. Tests pass [trips] as fixtures. Travellers and
/// caretakers read the same records; caretaker reads need [links] and see
/// shared trips only.
class MockTripHistoryService implements TripHistoryService {
  MockTripHistoryService({
    Map<String, List<TripRecord>> trips = const {},
    this.links,
  }) {
    trips.forEach((id, list) => _trips[id] = List.of(list));
  }

  /// Caretaker → traveller links, asked on every caretaker call.
  final LinkedTravellerService? links;
  final Map<String, List<TripRecord>> _trips = {};

  @override
  Future<List<TripRecord>> recentTrips(String travellerId) async {
    final trips = List.of(_trips[travellerId] ?? const <TripRecord>[])
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    return List.unmodifiable(trips);
  }

  @override
  Future<List<TripRecord>> tripsForCaretaker({
    required String caretakerId,
    required String travellerId,
  }) async {
    if (!await isLinked(links, caretakerId, travellerId)) {
      throw const TripsAccessDeniedException();
    }
    return List.unmodifiable(
      (await recentTrips(travellerId)).where((t) => t.shared),
    );
  }

  @override
  Future<bool> record(String travellerId, TripRecord trip) async {
    final trips = _trips.putIfAbsent(travellerId, () => []);
    if (trips.any((t) => t.id == trip.id)) return false;
    trips.add(trip);
    return true;
  }
}
