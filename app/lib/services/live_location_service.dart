import 'package:flutter/foundation.dart';

import '../models/live_location.dart';
import '../models/saved_place.dart';

enum TrackingStatus {
  off,
  starting,
  active,
  permissionDenied,
  gpsUnavailable,
  disconnected,
  unavailable,
}

abstract class LiveLocationService extends ChangeNotifier {
  TrackingStatus get status;
  Stream<LiveLocation?> get locations;
  Future<void> startTracking(String journeyId);
  Future<void> stopTracking();
  Future<void> watchTraveller(String travellerId);
  Future<void> stopWatching();
  Future<void> updateSimulation(String journeyId, int stepIndex);
  Future<GeoPoint?> currentPosition();
}

class LocalLiveLocationService extends LiveLocationService {
  @override
  TrackingStatus get status => TrackingStatus.off;
  @override
  Stream<LiveLocation?> get locations => const Stream.empty();
  @override
  Future<void> startTracking(String journeyId) async {}
  @override
  Future<void> stopTracking() async {}
  @override
  Future<void> watchTraveller(String travellerId) async {}
  @override
  Future<void> stopWatching() async {}
  @override
  Future<void> updateSimulation(String journeyId, int stepIndex) async {}
  @override
  Future<GeoPoint?> currentPosition() async => null;
}
