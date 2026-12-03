import '../models/saved_place.dart';
import '../models/travel_route.dart';
import 'api_client.dart';
import 'places_service.dart';

class ApiPlacesService implements PlacesService {
  const ApiPlacesService(this._client, [this._languageCode]);

  final ApiClient _client;
  final String Function()? _languageCode;

  @override
  Future<List<SavedPlace>> savedPlaces(String travellerId) async {
    try {
      return await _list();
    } on ApiFailure {
      throw const PlacesUnavailableException();
    }
  }

  @override
  Future<List<SavedPlace>> placesForCaretaker({
    required String caretakerId,
    required String travellerId,
  }) async {
    try {
      return await _list(travellerId: travellerId);
    } on ApiFailure catch (failure) {
      if (failure.code == 'TRAVELLER_SCOPE_NOT_FOUND' ||
          failure.kind == ApiErrorKind.forbidden ||
          failure.kind == ApiErrorKind.notFound) {
        throw const PlacesAccessDeniedException();
      }
      throw const PlacesUnavailableException();
    }
  }

  @override
  Future<List<SavedPlace>> searchPlaces({
    required String travellerId,
    required String query,
    String? caretakerId,
  }) async {
    try {
      return await _list(
        path: '/api/destinations/search',
        travellerId: caretakerId == null ? null : travellerId,
        extraQuery: {'q': query},
      );
    } on ApiFailure catch (failure) {
      if (caretakerId != null &&
          (failure.code == 'TRAVELLER_SCOPE_NOT_FOUND' ||
              failure.kind == ApiErrorKind.forbidden ||
              failure.kind == ApiErrorKind.notFound)) {
        throw const PlacesAccessDeniedException();
      }
      throw const PlacesUnavailableException();
    }
  }

  Future<List<SavedPlace>> _list({
    String path = '/api/destinations',
    String? travellerId,
    Map<String, Object> extraQuery = const {},
  }) async {
    final all = <SavedPlace>[];
    String? cursor;
    do {
      final reply = await _client.get(
        path,
        query: {
          ...extraQuery,
          'limit': 50,
          'travellerId': ?travellerId,
          'afterId': ?cursor,
        },
      );
      final items = reply['items'];
      if (items is! List) throw const ApiFailure(ApiErrorKind.serviceFailed);
      all.addAll(items.map(_place));
      final next = reply['nextAfterId'];
      if (next != null && next is! String) {
        throw const ApiFailure(ApiErrorKind.serviceFailed);
      }
      cursor = next as String?;
    } while (cursor != null);
    return all;
  }

  @override
  Future<PlaceChangeResult> addPlace({
    required String caretakerId,
    required String travellerId,
    required PlaceDraft draft,
  }) async {
    if (!_valid(draft)) return const PlaceDraftInvalid();
    try {
      final reply = await _client.post(
        '/api/destinations',
        body: _body(draft, travellerId),
      );
      return PlaceSaved(_place(reply['destination']));
    } on ApiFailure catch (failure) {
      return _changeFailure(failure, draft);
    }
  }

  @override
  Future<PlaceChangeResult> updatePlace({
    required String caretakerId,
    required String travellerId,
    required String placeId,
    required PlaceDraft draft,
  }) async {
    if (!_valid(draft)) return const PlaceDraftInvalid();
    try {
      final reply = await _client.patch(
        '/api/destinations/$placeId',
        body: _body(draft),
      );
      return PlaceSaved(_place(reply['destination']));
    } on ApiFailure catch (failure) {
      return _changeFailure(failure, draft);
    }
  }

  @override
  Future<PlaceChangeResult> removePlace({
    required String caretakerId,
    required String travellerId,
    required String placeId,
  }) async {
    try {
      await _client.post('/api/destinations/$placeId/remove', body: const {});
      return PlaceRemoved(SavedPlace(id: placeId, kind: PlaceKind.other));
    } on ApiFailure catch (failure) {
      if (failure.code == 'DESTINATION_NOT_FOUND') return const PlaceNotFound();
      if (failure.code == 'TRAVELLER_SCOPE_NOT_FOUND' ||
          failure.kind == ApiErrorKind.forbidden) {
        return const PlaceChangeDenied();
      }
      return const PlaceChangeUnavailable();
    }
  }

  static PlaceChangeResult _changeFailure(
    ApiFailure failure,
    PlaceDraft draft,
  ) {
    if (failure.code == 'TRAVELLER_SCOPE_NOT_FOUND' ||
        failure.kind == ApiErrorKind.forbidden) {
      return const PlaceChangeDenied();
    }
    if (failure.code == 'DESTINATION_NOT_FOUND') return const PlaceNotFound();
    if (failure.kind == ApiErrorKind.conflict) {
      return PlaceNameTaken(_apiName(draft));
    }
    if (failure.kind == ApiErrorKind.invalidInput) {
      return const PlaceDraftInvalid();
    }
    return const PlaceChangeUnavailable();
  }

  static SavedPlace _place(Object? value) {
    if (value is! Map || value['id'] is! String || value['name'] is! String) {
      throw const ApiFailure(ApiErrorKind.serviceFailed);
    }
    final rawName = value['name'] as String;
    final rawKind = value['placeKind'];
    final kind = PlaceKind.values
        .where((item) => item.name == rawKind)
        .firstOrNull;
    return SavedPlace(
      id: value['id'] as String,
      kind: kind ?? PlaceKind.other,
      name: kind != null && rawName.trim().toLowerCase() == rawKind
          ? null
          : rawName,
      address: value['address'] as String?,
      coordinates: value['latitude'] is num && value['longitude'] is num
          ? GeoPoint(
              (value['latitude'] as num).toDouble(),
              (value['longitude'] as num).toDouble(),
            )
          : null,
      routeConfiguration: value['originMode'] is String
          ? PlaceRouteConfiguration(
              originMode: value['originMode'] == 'traveller_current'
                  ? PlaceOriginMode.travellerCurrent
                  : value['originMode'] == 'map_point'
                  ? PlaceOriginMode.mapPoint
                  : PlaceOriginMode.savedPlace,
              originPlaceId: value['originPlaceId'] as String?,
              originPoint:
                  value['originLatitude'] is num &&
                      value['originLongitude'] is num
                  ? GeoPoint(
                      (value['originLatitude'] as num).toDouble(),
                      (value['originLongitude'] as num).toDouble(),
                    )
                  : null,
              routeType: value['routeType'] == 'walking_bus'
                  ? ConfiguredRouteType.walkingBus
                  : ConfiguredRouteType.walking,
              boardingPoint:
                  value['boardingLatitude'] is num &&
                      value['boardingLongitude'] is num
                  ? GeoPoint(
                      (value['boardingLatitude'] as num).toDouble(),
                      (value['boardingLongitude'] as num).toDouble(),
                    )
                  : null,
              exitPoint:
                  value['exitLatitude'] is num && value['exitLongitude'] is num
                  ? GeoPoint(
                      (value['exitLatitude'] as num).toDouble(),
                      (value['exitLongitude'] as num).toDouble(),
                    )
                  : null,
              developmentDemo: value['developmentDemo'] == true,
            )
          : null,
    );
  }

  static Map<String, Object?> _body(PlaceDraft draft, [String? travellerId]) {
    final config = draft.routeConfiguration;
    return {
      ?'travellerId': travellerId,
      'name': _apiName(draft),
      'address': draft.address,
      'placeKind':
          draft.kind == PlaceKind.other || draft.kind == PlaceKind.centre
          ? 'custom'
          : draft.kind.name,
      'latitude': draft.coordinates?.latitude,
      'longitude': draft.coordinates?.longitude,
      if (config != null) ...{
        'originMode': switch (config.originMode) {
          PlaceOriginMode.travellerCurrent => 'traveller_current',
          PlaceOriginMode.mapPoint => 'map_point',
          PlaceOriginMode.savedPlace => 'saved_place',
        },
        'originPlaceId': config.originPlaceId,
        if (config.originPoint != null)
          'originPoint': {
            'latitude': config.originPoint!.latitude,
            'longitude': config.originPoint!.longitude,
          },
        'routeType': config.routeType == ConfiguredRouteType.walkingBus
            ? 'walking_bus'
            : 'walking',
        if (config.boardingPoint != null)
          'boardingPoint': {
            'latitude': config.boardingPoint!.latitude,
            'longitude': config.boardingPoint!.longitude,
          },
        if (config.exitPoint != null)
          'exitPoint': {
            'latitude': config.exitPoint!.latitude,
            'longitude': config.exitPoint!.longitude,
          },
        'developmentDemo': config.developmentDemo,
      },
    }..removeWhere((_, value) => value == null);
  }

  @override
  Future<List<JourneyStep>> previewRoute({
    required String travellerId,
    required PlaceDraft draft,
  }) async {
    try {
      final reply = await _client.post(
        '/api/routes/preview',
        body: _body(draft, travellerId),
      );
      final preview = reply['preview'];
      if (preview is! Map || preview['steps'] is! List) {
        throw const ApiFailure(ApiErrorKind.serviceFailed);
      }
      return (preview['steps'] as List).map((value) {
        final language = _languageCode?.call() == 'ne'
            ? 'instructionNe'
            : 'instructionEn';
        if (value is! Map ||
            value[language] is! String ||
            value['stepType'] is! String) {
          throw const ApiFailure(ApiErrorKind.serviceFailed);
        }
        return JourneyStep(
          kind: _stepKind(value['stepType'] as String),
          instruction: value[language] as String,
          position: value['latitude'] is num && value['longitude'] is num
              ? GeoPoint(
                  (value['latitude'] as num).toDouble(),
                  (value['longitude'] as num).toDouble(),
                )
              : null,
        );
      }).toList();
    } on ApiFailure {
      throw const PlacesUnavailableException();
    }
  }

  static StepKind _stepKind(String type) => switch (type) {
    'board' => StepKind.board,
    'alight' => StepKind.getOff,
    'arrive' => StepKind.walkToDestination,
    _ => StepKind.walkToDestination,
  };

  static String _apiName(PlaceDraft draft) =>
      draft.trimmedName ?? draft.kind.name;

  static bool _valid(PlaceDraft draft) {
    final name = draft.trimmedName;
    return !(draft.kind == PlaceKind.other && name == null) &&
        (name == null || name.runes.length <= PlaceDraft.maxNameLength);
  }
}
