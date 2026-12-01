import '../constants/app_artwork.dart';

/// What kind of place it is; decides the picture and the default label.
enum PlaceKind {
  home(AppArtwork.home),
  centre(AppArtwork.centre),
  market(AppArtwork.market),
  other(AppArtwork.place);

  const PlaceKind(this.artwork);

  final AppArtwork artwork;
}

/// A destination saved for one traveller. Only what D01 needs: no address,
/// coordinates or route data (those come with the backend and 3G).
class SavedPlace {
  const SavedPlace({required this.id, required this.kind, this.name});

  final String id;
  final PlaceKind kind;

  /// Name given by the caretaker; when absent the app shows the localized
  /// name of [kind] ("Home", "घर").
  final String? name;
}

/// What a caretaker enters for a new or edited place: its picture and an
/// optional name ("Other" places need one). Map location and the familiar
/// route are added with the backend and 3G.
class PlaceDraft {
  const PlaceDraft({required this.kind, this.name});

  final PlaceKind kind;
  final String? name;

  /// Longest name accepted, so labels stay readable on picture cards.
  static const maxNameLength = 40;

  String? get trimmedName {
    final value = name?.trim() ?? '';
    return value.isEmpty ? null : value;
  }
}
