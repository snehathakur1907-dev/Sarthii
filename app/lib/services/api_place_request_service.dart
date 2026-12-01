import '../models/saved_place.dart';
import 'api_client.dart';
import 'place_request_service.dart';

class ApiPlaceRequestService implements PlaceRequestService {
  const ApiPlaceRequestService(this._client);

  final ApiClient _client;

  @override
  bool get supportsAtomicFulfillment => true;

  @override
  Future<PlaceRequestStatus> status(String travellerId) async {
    final pending = await _items(
      '/api/destination-requests',
      query: const {'status': 'pending'},
    );
    if (pending.isNotEmpty) {
      final item = pending.first;
      final caretaker = _map(item['targetedCaretaker']);
      return RequestPending(
        _string(caretaker['displayName']),
        requestId: _string(item['id']),
      );
    }
    final links = await _items('/api/links');
    final targets = links
        .map((item) {
          final other = _map(item['otherAccount']);
          return PlaceRequestTarget(
            linkId: _string(item['id']),
            caretakerId: _string(other['id']),
            caretakerName: _string(other['displayName']),
          );
        })
        .toList(growable: false);
    if (targets.isEmpty) return const NoCaretakerLinked();
    if (targets.length == 1) {
      return ReadyToRequest(
        targets.single.caretakerName,
        linkId: targets.single.linkId,
      );
    }
    return ChooseRequestCaretaker(targets);
  }

  @override
  Future<PlaceRequestResult> sendRequest(
    String travellerId, {
    String? targetLinkId,
    String? requestText,
  }) async {
    if (targetLinkId == null || requestText == null) {
      return const PlaceRequestUnavailable();
    }
    try {
      final reply = await _client.post(
        '/api/destination-requests',
        body: {
          'travellerCaretakerLinkId': targetLinkId,
          'requestText': requestText,
        },
      );
      final item = _map(reply['placeRequest']);
      final caretaker = _map(item['targetedCaretaker']);
      return PlaceRequestSent(_string(caretaker['displayName']));
    } on ApiFailure catch (failure) {
      if (failure.code == 'LINK_NOT_FOUND') {
        return const PlaceRequestNoCaretaker();
      }
      if (failure.code == 'PLACE_REQUEST_ALREADY_PENDING' ||
          failure.kind == ApiErrorKind.conflict) {
        return const PlaceRequestAlreadyPending('');
      }
      return const PlaceRequestUnavailable();
    }
  }

  @override
  Future<List<IncomingPlaceRequest>> incomingRequests(
    String caretakerId,
  ) async {
    try {
      final items = await _items(
        '/api/destination-requests',
        query: const {'status': 'pending'},
      );
      return items
          .map(
            (item) => IncomingPlaceRequest(
              id: _string(item['id']),
              travellerId: _string(item['travellerId']),
            ),
          )
          .toList(growable: false);
    } on ApiFailure {
      throw const PlaceRequestsUnavailableException();
    }
  }

  @override
  Future<PlaceRequestResolution> cancelRequest({
    required String travellerId,
    required String requestId,
  }) async {
    try {
      await _client.post(
        '/api/destination-requests/$requestId/cancel',
        body: const {},
      );
      return const PlaceRequestResolved();
    } on ApiFailure catch (failure) {
      if (failure.code == 'PLACE_REQUEST_NOT_FOUND' ||
          failure.code == 'PLACE_REQUEST_NOT_PENDING') {
        return const PlaceRequestNotOpen();
      }
      return const PlaceRequestResolutionUnavailable();
    }
  }

  @override
  Future<PlaceRequestResolution> resolveRequest({
    required String caretakerId,
    required String requestId,
    required PlaceRequestOutcome outcome,
  }) async {
    // The backend deliberately lets only the traveller cancel. Caretakers
    // fulfil with destination details through [fulfillRequest].
    return outcome == PlaceRequestOutcome.closed
        ? const PlaceRequestDenied()
        : const PlaceRequestResolutionUnavailable();
  }

  @override
  Future<({PlaceRequestResolution resolution, SavedPlace? place})>
  fulfillRequest({
    required String caretakerId,
    required String requestId,
    required PlaceDraft draft,
  }) async {
    final name = draft.trimmedName ?? draft.kind.name;
    try {
      final reply = await _client.post(
        '/api/destination-requests/$requestId/fulfill',
        body: {'name': name},
      );
      return (
        resolution: const PlaceRequestResolved(),
        place: _place(reply['destination']),
      );
    } on ApiFailure catch (failure) {
      if (failure.code == 'PLACE_REQUEST_NOT_FOUND') {
        return (resolution: const PlaceRequestDenied(), place: null);
      }
      if (failure.code == 'PLACE_REQUEST_NOT_PENDING' ||
          failure.kind == ApiErrorKind.conflict) {
        return (resolution: const PlaceRequestNotOpen(), place: null);
      }
      return (
        resolution: const PlaceRequestResolutionUnavailable(),
        place: null,
      );
    }
  }

  Future<List<Map>> _items(
    String path, {
    Map<String, Object> query = const {},
  }) async {
    final all = <Map>[];
    String? cursor;
    do {
      final reply = await _client.get(
        path,
        query: {...query, 'limit': 50, 'afterId': ?cursor},
      );
      final items = reply['items'];
      if (items is! List || items.any((item) => item is! Map)) {
        throw const ApiFailure(ApiErrorKind.serviceFailed);
      }
      all.addAll(items.cast<Map>());
      final next = reply['nextAfterId'];
      if (next != null && next is! String) {
        throw const ApiFailure(ApiErrorKind.serviceFailed);
      }
      cursor = next as String?;
    } while (cursor != null);
    return all;
  }

  static SavedPlace _place(Object? value) {
    final item = _map(value);
    final id = _string(item['id']);
    final rawName = _string(item['name']);
    final kind = PlaceKind.values
        .where((entry) => entry.name == rawName)
        .firstOrNull;
    return SavedPlace(
      id: id,
      kind: kind ?? PlaceKind.other,
      name: kind == null ? rawName : null,
    );
  }

  static Map _map(Object? value) {
    if (value is! Map) throw const ApiFailure(ApiErrorKind.serviceFailed);
    return value;
  }

  static String _string(Object? value) {
    if (value is! String || value.isEmpty) {
      throw const ApiFailure(ApiErrorKind.serviceFailed);
    }
    return value;
  }
}
