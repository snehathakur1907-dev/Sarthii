import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/saved_place.dart';

/// The name shown for a place: the caretaker's name for it, or the localized
/// name of its kind.
String placeLabel(AppLocalizations l10n, SavedPlace place) {
  final name = place.name?.trim();
  if (name != null && name.isNotEmpty) return name;
  return switch (place.kind) {
    PlaceKind.home => l10n.placeHome,
    PlaceKind.work => l10n.placeWork,
    PlaceKind.centre => l10n.placeCentre,
    PlaceKind.market => l10n.placeMarket,
    PlaceKind.other => l10n.placeOther,
  };
}

/// Label for choosing a picture; "Other place" rather than "Saved place".
String placeKindLabel(AppLocalizations l10n, PlaceKind kind) =>
    kind == PlaceKind.other
    ? l10n.placeKindOther
    : placeLabel(l10n, SavedPlace(id: '', kind: kind));

/// Small icon for list rows; the picture cards use the kind's artwork.
IconData placeIcon(PlaceKind kind) => switch (kind) {
  PlaceKind.home => Icons.home_outlined,
  PlaceKind.work => Icons.work_outline,
  PlaceKind.centre => Icons.school_outlined,
  PlaceKind.market => Icons.storefront_outlined,
  PlaceKind.other => Icons.place_outlined,
};
