import '../models/saved_place.dart';
import '../models/travel_route.dart';

/// Thrown when saved places cannot be loaded (for example no connection).
class PlacesUnavailableException implements Exception {
  const PlacesUnavailableException();
}

/// Thrown when a caretaker asks for the places of a traveller who is not
/// (or no longer) linked to them.
class PlacesAccessDeniedException implements Exception {
  const PlacesAccessDeniedException();
}

/// Outcome of a caretaker adding, editing or removing a place.
sealed class PlaceChangeResult {
  const PlaceChangeResult();
}

/// The place is saved for the traveller (added or edited).
final class PlaceSaved extends PlaceChangeResult {
  const PlaceSaved(this.place);

  final SavedPlace place;
}

final class PlaceRemoved extends PlaceChangeResult {
  const PlaceRemoved(this.place);

  final SavedPlace place;
}

/// The traveller is not linked to this caretaker; nothing changed.
final class PlaceChangeDenied extends PlaceChangeResult {
  const PlaceChangeDenied();
}

/// The place no longer exists; nothing changed.
final class PlaceNotFound extends PlaceChangeResult {
  const PlaceNotFound();
}

/// The traveller already has a place with this name; nothing changed.
final class PlaceNameTaken extends PlaceChangeResult {
  const PlaceNameTaken(this.name);

  final String name;
}

/// The draft is not valid (see `PlaceDraftValidator`); nothing changed.
final class PlaceDraftInvalid extends PlaceChangeResult {
  const PlaceDraftInvalid();
}

/// The change could not be made (for example no connection).
final class PlaceChangeUnavailable extends PlaceChangeResult {
  const PlaceChangeUnavailable();
}

/// Saved destinations for one traveller.
///
/// Travellers read their own places; caretakers read and change the places
/// of a traveller linked to them. Every caretaker call names the caretaker
/// so access is checked on each call, not once. The real implementation
/// uses the backend once its API is defined; until then the app uses
/// `MockPlacesService` from `lib/mock/`.
abstract interface class PlacesService {
  Future<List<JourneyStep>> previewRoute({
    required String travellerId,
    required PlaceDraft draft,
  });

  /// Places saved for [travellerId] only, in display order.
  Future<List<SavedPlace>> savedPlaces(String travellerId);

  /// Throws [PlacesAccessDeniedException] if [travellerId] is not linked to
  /// [caretakerId].
  Future<List<SavedPlace>> placesForCaretaker({
    required String caretakerId,
    required String travellerId,
  });

  /// Searches the authorized traveller's active destinations by name/address.
  Future<List<SavedPlace>> searchPlaces({
    required String travellerId,
    required String query,
    String? caretakerId,
  });

  Future<PlaceChangeResult> addPlace({
    required String caretakerId,
    required String travellerId,
    required PlaceDraft draft,
  });

  Future<PlaceChangeResult> updatePlace({
    required String caretakerId,
    required String travellerId,
    required String placeId,
    required PlaceDraft draft,
  });

  Future<PlaceChangeResult> removePlace({
    required String caretakerId,
    required String travellerId,
    required String placeId,
  });
}
