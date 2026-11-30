import 'package:flutter/material.dart';

/// Every illustration the shared components can show.
///
/// Only artwork whose source is confirmed has an [assetPath]. The others show
/// a temporary Material icon until the original artwork is approved; replacing
/// one later means adding its asset path here and registering it in
/// `pubspec.yaml`. Nothing in `docs/frontend/pending-assets/` is referenced.
enum AppArtwork {
  place(assetPath: 'assets/images/artwork_place.png'),
  bus(assetPath: 'assets/images/artwork_bus.png'),
  done(assetPath: 'assets/images/artwork_done.png'),
  help(assetPath: 'assets/images/artwork_help.png'),
  home(placeholderIcon: Icons.home_outlined),
  centre(placeholderIcon: Icons.school_outlined),
  market(placeholderIcon: Icons.storefront_outlined),
  walk(placeholderIcon: Icons.directions_walk),
  traveller(placeholderIcon: Icons.person_outline),
  caretaker(placeholderIcon: Icons.family_restroom),
  phone(placeholderIcon: Icons.phone_in_talk_outlined);

  const AppArtwork({this.assetPath, this.placeholderIcon})
    : assert((assetPath == null) != (placeholderIcon == null));

  final String? assetPath;
  final IconData? placeholderIcon;

  bool get isOriginalArtwork => assetPath != null;
}
