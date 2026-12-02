import 'dart:async';

import 'package:sarthi/services/realtime_sync_service.dart';

class FakeRealtimeSyncService implements RealtimeSyncService {
  final _destinations = StreamController<String>.broadcast();
  final _journeys = StreamController<JourneyRealtimeUpdate>.broadcast();
  final _connections = StreamController<bool>.broadcast();
  final watchedDestinations = <String>{};
  final watchedJourneys = <String>{};
  bool _connected = true;

  @override
  Stream<String> get destinationChanges => _destinations.stream;
  @override
  Stream<JourneyRealtimeUpdate> get journeyChanges => _journeys.stream;
  @override
  Stream<bool> get connectionChanges => _connections.stream;
  @override
  bool get connected => _connected;

  void destinationChanged(String travellerId) => _destinations.add(travellerId);
  void journeyChanged(String travellerId, {String? journeyId}) => _journeys.add(
    JourneyRealtimeUpdate(travellerId: travellerId, journeyId: journeyId),
  );
  void setConnected(bool value) {
    _connected = value;
    _connections.add(value);
  }

  @override
  Future<void> watchDestinations(String travellerId) async {
    watchedDestinations.add(travellerId);
  }

  @override
  Future<void> stopWatchingDestinations(String travellerId) async {
    watchedDestinations.remove(travellerId);
  }

  @override
  Future<void> watchJourney(String travellerId) async {
    watchedJourneys.add(travellerId);
  }

  @override
  Future<void> stopWatchingJourney(String travellerId) async {
    watchedJourneys.remove(travellerId);
  }

  @override
  Future<void> reset() async {
    watchedDestinations.clear();
    watchedJourneys.clear();
  }

  Future<void> close() async {
    await _destinations.close();
    await _journeys.close();
    await _connections.close();
  }
}
