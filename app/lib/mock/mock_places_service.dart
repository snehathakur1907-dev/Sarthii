import '../models/saved_place.dart';
import '../models/travel_route.dart';
import '../services/linked_traveller_service.dart';
import '../services/places_service.dart';
import '../utils/place_draft_validator.dart';
import 'link_check.dart';

/// SAMPLE DATA for interface development only (FD8): the three D01 place
/// kinds, with no names, addresses or coordinates. Labels are localized
/// from the kind, so nothing here is presented as a real location.
const samplePlaceKinds = [PlaceKind.home, PlaceKind.centre, PlaceKind.market];

/// TEMPORARY in-memory saved places, kept separately for each traveller id.
///
/// Travellers and caretakers share this one store, so a caretaker's change
/// is what the traveller sees on D01. Caretaker calls are allowed only for
/// travellers that [links] lists for that caretaker, checked on every call;
/// without [links] no caretaker has access. With [seedSamplePlaces], a
/// traveller with no places yet is given the [samplePlaceKinds] for this
/// app session. Nothing is sent or stored. Replaced by an API-backed
/// [PlacesService].
class MockPlacesService implements PlacesService {
  MockPlacesService({
    Map<String, List<SavedPlace>> places = const {},
    this.seedSamplePlaces = true,
    this.links,
  }) {
    places.forEach((id, list) => _places[id] = List.of(list));
  }

  final bool seedSamplePlaces;

  /// Caretaker → traveller links, asked on every caretaker call.
  final LinkedTravellerService? links;
  final Map<String, List<SavedPlace>> _places = {};
  int _nextId = 1;

  List<SavedPlace> _of(String travellerId) => _places.putIfAbsent(
    travellerId,
    () => seedSamplePlaces
        ? [
            for (final kind in samplePlaceKinds)
              SavedPlace(id: '$travellerId-${kind.name}', kind: kind),
          ]
        : [],
  );

  Future<bool> _isLinked(String caretakerId, String travellerId) =>
      isLinked(links, caretakerId, travellerId);

  @override
  Future<List<SavedPlace>> savedPlaces(String travellerId) async =>
      List.unmodifiable(_of(travellerId));

  @override
  Future<List<SavedPlace>> placesForCaretaker({
    required String caretakerId,
    required String travellerId,
  }) async {
    if (!await _isLinked(caretakerId, travellerId)) {
      throw const PlacesAccessDeniedException();
    }
    return List.unmodifiable(_of(travellerId));
  }

  @override
  Future<List<SavedPlace>> searchPlaces({
    required String travellerId,
    required String query,
    String? caretakerId,
  }) async {
    if (caretakerId != null && !await _isLinked(caretakerId, travellerId)) {
      throw const PlacesAccessDeniedException();
    }
    final term = query.trim().toLowerCase();
    return List.unmodifiable(
      _of(travellerId).where(
        (place) => (place.name ?? place.kind.name).toLowerCase().contains(term),
      ),
    );
  }

  /// Runs [change] only after the link and the draft are checked.
  Future<PlaceChangeResult> _guarded(
    String caretakerId,
    String travellerId,
    PlaceDraft? draft,
    PlaceChangeResult Function(List<SavedPlace> places) change,
  ) async {
    try {
      if (!await _isLinked(caretakerId, travellerId)) {
        return const PlaceChangeDenied();
      }
    } on Exception {
      return const PlaceChangeUnavailable();
    }
    if (draft != null && PlaceDraftValidator.check(draft) != null) {
      return const PlaceDraftInvalid();
    }
    return change(_of(travellerId));
  }

  static bool _nameTaken(
    List<SavedPlace> places,
    String? name, {
    String? exceptId,
  }) {
    if (name == null) return false;
    final key = name.toLowerCase();
    return places.any(
      (p) => p.id != exceptId && p.name?.trim().toLowerCase() == key,
    );
  }

  @override
  Future<PlaceChangeResult> addPlace({
    required String caretakerId,
    required String travellerId,
    required PlaceDraft draft,
  }) => _guarded(caretakerId, travellerId, draft, (places) {
    final name = draft.trimmedName;
    if (_nameTaken(places, name)) return PlaceNameTaken(name!);
    final place = SavedPlace(
      id: '$travellerId-place-${_nextId++}',
      kind: draft.kind,
      name: name,
      address: draft.address,
      coordinates: draft.coordinates,
      routeConfiguration: draft.routeConfiguration,
    );
    places.add(place);
    return PlaceSaved(place);
  });

  @override
  Future<PlaceChangeResult> updatePlace({
    required String caretakerId,
    required String travellerId,
    required String placeId,
    required PlaceDraft draft,
  }) => _guarded(caretakerId, travellerId, draft, (places) {
    final index = places.indexWhere((p) => p.id == placeId);
    if (index < 0) return const PlaceNotFound();
    final name = draft.trimmedName;
    if (_nameTaken(places, name, exceptId: placeId)) {
      return PlaceNameTaken(name!);
    }
    final place = SavedPlace(
      id: placeId,
      kind: draft.kind,
      name: name,
      address: draft.address,
      coordinates: draft.coordinates,
      routeConfiguration: draft.routeConfiguration,
    );
    places[index] = place;
    return PlaceSaved(place);
  });

  @override
  Future<PlaceChangeResult> removePlace({
    required String caretakerId,
    required String travellerId,
    required String placeId,
  }) => _guarded(caretakerId, travellerId, null, (places) {
    final index = places.indexWhere((p) => p.id == placeId);
    if (index < 0) return const PlaceNotFound();
    return PlaceRemoved(places.removeAt(index));
  });

  @override
  Future<List<JourneyStep>> previewRoute({
    required String travellerId,
    required PlaceDraft draft,
  }) async => [
    if (draft.routeConfiguration?.routeType == ConfiguredRouteType.walkingBus)
      const JourneyStep(
        kind: StepKind.board,
        instruction: 'Board at the configured point.',
      ),
    if (draft.routeConfiguration?.routeType == ConfiguredRouteType.walkingBus)
      const JourneyStep(
        kind: StepKind.getOff,
        instruction: 'Get off at the configured point.',
      ),
    JourneyStep(
      kind: StepKind.walkToDestination,
      instruction: 'Walk to ${draft.trimmedName ?? draft.kind.name}.',
    ),
  ];
}
