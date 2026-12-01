import '../services/account_link_service.dart';
import '../services/place_request_service.dart';
import '../models/saved_place.dart';

/// TEMPORARY in-memory place requests for UI development only (FD8).
///
/// Both sides read the one link store ([links]): a traveller can ask once a
/// caretaker is actively linked (the first linked caretaker is named), and
/// only actively linked caretakers see and answer the request. When the
/// traveller's last caretaker is unlinked, their open request is closed, so
/// it never reappears for a caretaker linked later. Without links nobody is
/// linked. A sent request is kept in memory for this
/// session as open until a linked caretaker answers it; nothing is
/// delivered to a person or a server.
class MockPlaceRequestService implements PlaceRequestService {
  MockPlaceRequestService({this.links});

  /// The shared link store, asked on every call.
  final AccountLinkService? links;

  @override
  bool get supportsAtomicFulfillment => false;

  /// Open requests by traveller id, in the order they were sent.
  final Map<String, IncomingPlaceRequest> _open = {};
  int _nextId = 1;

  Future<String?> _caretakerName(String travellerId) async {
    final caretakers = await links?.linkedCaretakers(travellerId) ?? const [];
    if (caretakers.isEmpty) {
      // Nobody can answer it any more (FD37).
      _open.remove(travellerId);
      return null;
    }
    return caretakers.first.name;
  }

  /// Closes open requests whose traveller has no caretaker left.
  Future<void> _closeOrphans() async {
    for (final travellerId in _open.keys.toList()) {
      await _caretakerName(travellerId);
    }
  }

  @override
  Future<PlaceRequestStatus> status(String travellerId) async {
    final name = await _caretakerName(travellerId);
    if (name == null) return const NoCaretakerLinked();
    return _open.containsKey(travellerId)
        ? RequestPending(name)
        : ReadyToRequest(name);
  }

  @override
  Future<PlaceRequestResult> sendRequest(
    String travellerId, {
    String? targetLinkId,
    String? requestText,
  }) async {
    final name = await _caretakerName(travellerId);
    if (name == null) return const PlaceRequestNoCaretaker();
    if (_open.containsKey(travellerId)) return PlaceRequestAlreadyPending(name);
    _open[travellerId] = IncomingPlaceRequest(
      id: 'request-${_nextId++}',
      travellerId: travellerId,
    );
    return PlaceRequestSent(name);
  }

  @override
  Future<PlaceRequestResolution> cancelRequest({
    required String travellerId,
    required String requestId,
  }) async {
    final request = _open[travellerId];
    if (request == null || request.id != requestId) {
      return const PlaceRequestNotOpen();
    }
    _open.remove(travellerId);
    return const PlaceRequestResolved();
  }

  Future<Set<String>> _linkedIds(String caretakerId) async {
    final links = this.links;
    if (links == null) return const {};
    return {for (final t in await links.linkedTravellers(caretakerId)) t.id};
  }

  @override
  Future<List<IncomingPlaceRequest>> incomingRequests(
    String caretakerId,
  ) async {
    await _closeOrphans();
    final linked = await _linkedIds(caretakerId);
    return List.unmodifiable(
      _open.values.where((r) => linked.contains(r.travellerId)),
    );
  }

  @override
  Future<PlaceRequestResolution> resolveRequest({
    required String caretakerId,
    required String requestId,
    required PlaceRequestOutcome outcome,
  }) async {
    final Set<String> linked;
    try {
      linked = await _linkedIds(caretakerId);
    } on Exception {
      return const PlaceRequestResolutionUnavailable();
    }
    IncomingPlaceRequest? request;
    for (final open in _open.values) {
      if (open.id == requestId) request = open;
    }
    if (request == null) return const PlaceRequestNotOpen();
    if (!linked.contains(request.travellerId)) {
      return const PlaceRequestDenied();
    }
    _open.remove(request.travellerId);
    return const PlaceRequestResolved();
  }

  @override
  Future<({PlaceRequestResolution resolution, SavedPlace? place})>
  fulfillRequest({
    required String caretakerId,
    required String requestId,
    required PlaceDraft draft,
  }) async => (
    resolution: await resolveRequest(
      caretakerId: caretakerId,
      requestId: requestId,
      outcome: PlaceRequestOutcome.placeAdded,
    ),
    place: null,
  );
}
