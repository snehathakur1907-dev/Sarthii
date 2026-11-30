import '../models/saved_place.dart';
import 'api_client.dart';
import 'places_service.dart';

/// Phase 6 has no destination-kind column. The four stable enum names are
/// encoded in `name` only when no custom name exists; custom names remain
/// untouched and map to the neutral `other` artwork.
class ApiPlacesService implements PlacesService {
  const ApiPlacesService(this._client);

  final ApiClient _client;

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
        body: {'travellerId': travellerId, 'name': _apiName(draft)},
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
        body: {'name': _apiName(draft)},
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
    final kind = PlaceKind.values
        .where((item) => item.name == rawName)
        .firstOrNull;
    return SavedPlace(
      id: value['id'] as String,
      kind: kind ?? PlaceKind.other,
      name: kind == null ? rawName : null,
    );
  }

  static String _apiName(PlaceDraft draft) =>
      draft.trimmedName ?? draft.kind.name;

  static bool _valid(PlaceDraft draft) {
    final name = draft.trimmedName;
    return !(draft.kind == PlaceKind.other && name == null) &&
        (name == null || name.runes.length <= PlaceDraft.maxNameLength);
  }
}
