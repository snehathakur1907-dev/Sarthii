import 'package:flutter/material.dart';

import '../constants/app_artwork.dart';
import '../l10n/generated/app_localizations.dart';
import 'picture_card.dart';
import 'picture_card_grid.dart';

/// Traveller and Caretaker picture cards for the role choice (S02).
///
/// Both pictures are temporary icons until the original artwork's licence is
/// confirmed (FD20); swapping them needs no change here.
class RoleSelectionCards extends StatelessWidget {
  const RoleSelectionCards({
    super.key,
    required this.onTraveller,
    required this.onCaretaker,
  });

  final VoidCallback? onTraveller;
  final VoidCallback? onCaretaker;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PictureCardGrid(
      cards: [
        PictureCard(
          key: const Key('role-traveller'),
          artwork: AppArtwork.traveller,
          label: l10n.roleTravellerCard,
          onTap: onTraveller,
        ),
        PictureCard(
          key: const Key('role-caretaker'),
          artwork: AppArtwork.caretaker,
          label: l10n.roleCaretakerCard,
          onTap: onCaretaker,
        ),
      ],
    );
  }
}
