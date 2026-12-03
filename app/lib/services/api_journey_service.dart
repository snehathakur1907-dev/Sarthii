import 'dart:math';

import '../models/journey_snapshot.dart';
import '../models/saved_place.dart';
import '../models/travel_route.dart';
import '../models/trip_record.dart';
import 'api_client.dart';
import 'journey_lifecycle_service.dart';
import 'journey_monitor_service.dart';
import 'trip_history_service.dart';

class ApiJourneyService
    implements
        JourneyLifecycleService,
        JourneyMonitorService,
        TripHistoryService {
  ApiJourneyService(this._client, this._languageCode);

  final ApiClient _client;
  final String Function() _languageCode;
  final Random _random = Random.secure();

  String newIdempotencyKey() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    String hex(int value) => value.toRadixString(16).padLeft(2, '0');
    final value = bytes.map(hex).join();
    return '${value.substring(0, 8)}-${value.substring(8, 12)}-'
        '${value.substring(12, 16)}-${value.substring(16, 20)}-'
        '${value.substring(20)}';
  }

  @override
  Future<RestoredJourney> start({
    required JourneyPlan plan,
    required bool sharing,
    required String idempotencyKey,
  }) async {
    final data = await _client.post(
      '/api/journeys',
      body: {
        'routeId': plan.route.id,
        'shareProgress': sharing,
        'idempotencyKey': idempotencyKey,
        'navigationMode':
            plan.navigationMode == JourneyNavigationMode.simulation
            ? 'simulation'
            : 'real_gps',
      },
    );
    return _restored(data['journey']);
  }

  @override
  Future<RestoredJourney?> restoreCurrent() async {
    final data = await _client.get('/api/journeys/current');
    final value = data['journey'];
    return value == null ? null : _restored(value);
  }

  @override
  Future<void> recordEvent({
    required String journeyId,
    required String eventType,
    int? stepIndex,
    required String idempotencyKey,
  }) async {
    final body = <String, Object?>{
      'eventType': eventType,
      'idempotencyKey': idempotencyKey,
    };
    if (stepIndex != null) body['stepIndex'] = stepIndex;
    await _client.post('/api/journeys/$journeyId/events', body: body);
  }

  @override
  Future<void> setSharing(String journeyId, bool enabled) async {
    await _client.patch(
      '/api/journeys/$journeyId/sharing',
      body: {'enabled': enabled},
    );
  }

  @override
  Future<JourneySnapshot?> currentJourney({
    required String caretakerId,
    required String travellerId,
    String? journeyId,
  }) async {
    try {
      final data = await _client.get(
        '/api/journeys/current',
        query: {'travellerId': travellerId, 'journeyId': ?journeyId},
      );
      final value = data['journey'];
      return value == null ? null : _snapshot(value);
    } on ApiFailure catch (failure) {
      if (failure.kind == ApiErrorKind.notFound ||
          failure.kind == ApiErrorKind.forbidden) {
        throw const JourneyAccessDeniedException();
      }
      throw const JourneyUnavailableException();
    }
  }

  @override
  Future<List<TripRecord>> recentTrips(String travellerId) => _history();

  @override
  Future<List<TripRecord>> tripsForCaretaker({
    required String caretakerId,
    required String travellerId,
  }) => _history(travellerId: travellerId);

  Future<List<TripRecord>> _history({String? travellerId}) async {
    try {
      final query = <String, Object>{'limit': 50};
      if (travellerId != null) query['travellerId'] = travellerId;
      final data = await _client.get('/api/journeys/history', query: query);
      final items = data['items'];
      if (items is! List) throw const ApiFailure(ApiErrorKind.serviceFailed);
      return items.map(_trip).toList(growable: false).reversed.toList();
    } on ApiFailure catch (failure) {
      if (failure.kind == ApiErrorKind.notFound ||
          failure.kind == ApiErrorKind.forbidden) {
        throw const TripsAccessDeniedException();
      }
      throw const TripsUnavailableException();
    }
  }

  @override
  Future<void> publish(String travellerId, JourneySnapshot snapshot) async {}

  @override
  Future<void> withdraw(String travellerId) async {}

  @override
  Future<bool> record(String travellerId, TripRecord trip) async => true;

  RestoredJourney _restored(Object? value) {
    final map = _map(value);
    final routeData = _map(map['route']);
    final destination = routeData['destinationName'];
    final routeId = map['routeId'];
    final steps = _steps(map['steps']);
    if (destination is! String ||
        routeId is! String ||
        map['id'] is! String ||
        map['currentStepIndex'] is! int ||
        map['sharingEnabled'] is! bool ||
        map['startedAt'] is! String) {
      throw const ApiFailure(ApiErrorKind.serviceFailed);
    }
    final kind = switch (routeData['routeType']) {
      'easiest' => RouteKind.easiest,
      'fastest' => RouteKind.fastest,
      'less_walking' => RouteKind.lessWalking,
      'walking' => RouteKind.walking,
      'walking_bus' => RouteKind.walkingBus,
      _ => throw const ApiFailure(ApiErrorKind.serviceFailed),
    };
    final route = TravelRoute(
      id: routeId,
      placeId: '',
      kind: kind,
      steps: steps,
      durationMinutes: routeData['estimatedMinutes'] as int?,
      geometry: _geometry(routeData['geometry']),
    );
    return RestoredJourney(
      id: map['id'] as String,
      plan: JourneyPlan(
        place: SavedPlace(id: '', kind: PlaceKind.other, name: destination),
        route: route,
        destinationName: destination,
        navigationMode: map['navigationMode'] == 'simulation'
            ? JourneyNavigationMode.simulation
            : JourneyNavigationMode.realGps,
      ),
      currentStep: map['currentStepIndex'] as int,
      status: switch (map['status']) {
        'active' => JourneyLifecycleStatus.active,
        'paused' => JourneyLifecycleStatus.paused,
        'delayed' => JourneyLifecycleStatus.delayed,
        'completed' => JourneyLifecycleStatus.completed,
        'ended' => JourneyLifecycleStatus.ended,
        _ => throw const ApiFailure(ApiErrorKind.serviceFailed),
      },
      sharing: map['sharingEnabled'] as bool,
      startedAt: DateTime.parse(map['startedAt'] as String),
    );
  }

  JourneySnapshot _snapshot(Object? value) {
    final map = _map(value);
    final route = _map(map['route']);
    final steps = _steps(map['steps']);
    return JourneySnapshot(
      id: map['id'] as String,
      fromName: route['originName'] as String,
      toName: route['destinationName'] as String,
      steps: steps.map((step) => step.instruction).toList(growable: false),
      currentStep: map['currentStepIndex'] as int,
      updatedAt: DateTime.parse(map['lastProgressAt'] as String),
      status: switch (map['status']) {
        'paused' => JourneyStatus.paused,
        'delayed' => JourneyStatus.delayed,
        'completed' => JourneyStatus.arrived,
        'ended' => JourneyStatus.ended,
        _ => JourneyStatus.active,
      },
      geometry: _geometry(route['geometry']),
      stepPositions: steps.map((step) => step.position).toList(),
      navigationMode: map['navigationMode'] == 'simulation'
          ? JourneyNavigationMode.simulation
          : JourneyNavigationMode.realGps,
    );
  }

  TripRecord _trip(Object? value) {
    final map = _map(value);
    final route = _map(map['route']);
    return TripRecord(
      id: map['id'] as String,
      fromName: route['originName'] as String,
      toName: route['destinationName'] as String,
      startedAt: DateTime.parse(map['startedAt'] as String),
      endedAt: DateTime.parse(map['endedAt'] as String),
      outcome: map['status'] == 'completed'
          ? TripOutcome.arrived
          : TripOutcome.endedEarly,
      shared: map['sharingEnabled'] == true,
    );
  }

  List<JourneyStep> _steps(Object? value) {
    if (value is! List) throw const ApiFailure(ApiErrorKind.serviceFailed);
    final result = <JourneyStep>[];
    for (var index = 0; index < value.length; index++) {
      final step = _map(value[index]);
      final instructions = _map(step['instruction']);
      final text = instructions[_languageCode() == 'ne' ? 'ne' : 'en'];
      final type = step['type'];
      if (text is! String || type is! String) {
        throw const ApiFailure(ApiErrorKind.serviceFailed);
      }
      result.add(
        JourneyStep(
          kind: switch (type) {
            'walk' =>
              index == value.length - 1
                  ? StepKind.walkToDestination
                  : StepKind.walkToStop,
            'wait' => StepKind.walkToStop,
            'board' => StepKind.board,
            'ride' => StepKind.ride,
            'transfer' => StepKind.transfer,
            'alight' => StepKind.getOff,
            'arrive' => StepKind.walkToDestination,
            _ => throw const ApiFailure(ApiErrorKind.serviceFailed),
          },
          instruction: text,
          position: step['latitude'] is num && step['longitude'] is num
              ? GeoPoint(
                  (step['latitude'] as num).toDouble(),
                  (step['longitude'] as num).toDouble(),
                )
              : null,
        ),
      );
    }
    return result;
  }

  Map _map(Object? value) {
    if (value is! Map) throw const ApiFailure(ApiErrorKind.serviceFailed);
    return value;
  }

  List<GeoPoint> _geometry(Object? value) {
    if (value is! List) return const [];
    return value
        .whereType<Map>()
        .map(
          (point) => GeoPoint(
            (point['latitude'] as num).toDouble(),
            (point['longitude'] as num).toDouble(),
          ),
        )
        .toList();
  }
}
