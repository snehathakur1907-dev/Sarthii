import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/saved_place.dart';
import '../utils/place_labels.dart';
import 'picture_card.dart';
import 'picture_card_grid.dart';

/// Picture choice for a saved place: one picture card per kind, with the
/// chosen one marked (C13 "Picture"). Temporary icons stand in for
/// unconfirmed artwork (FD20).
class PlaceKindPicker extends StatelessWidget {
  const PlaceKindPicker({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final PlaceKind selected;
  final ValueChanged<PlaceKind> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PictureCardGrid(
      cards: [
        for (final kind in const [
          PlaceKind.home,
          PlaceKind.work,
          PlaceKind.market,
          PlaceKind.other,
        ])
          PictureCard(
            key: ValueKey('kind-${kind.name}'),
            artwork: kind.artwork,
            label: placeKindLabel(l10n, kind),
            selected: kind == selected,
            onTap: () => onChanged(kind),
          ),
      ],
    );
  }
}
