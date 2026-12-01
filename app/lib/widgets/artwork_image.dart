import 'package:flutter/material.dart';

import '../constants/app_artwork.dart';
import '../l10n/generated/app_localizations.dart';
import '../theme/app_colors.dart';

/// Draws one [AppArtwork] at [size]: the original PNG when approved,
/// otherwise its temporary Material icon (FD20). Adds no semantics; the
/// containing widget decides how the picture is announced.
class ArtworkImage extends StatelessWidget {
  const ArtworkImage({super.key, required this.artwork, required this.size});

  final AppArtwork artwork;
  final double size;

  static String semanticsLabelFor(AppLocalizations l10n, AppArtwork artwork) =>
      switch (artwork) {
        AppArtwork.place => l10n.artworkPlace,
        AppArtwork.bus => l10n.artworkBus,
        AppArtwork.done => l10n.artworkDone,
        AppArtwork.help => l10n.artworkHelp,
        AppArtwork.home => l10n.artworkHome,
        AppArtwork.centre => l10n.artworkCentre,
        AppArtwork.market => l10n.artworkMarket,
        AppArtwork.walk => l10n.artworkWalk,
        AppArtwork.traveller => l10n.artworkTraveller,
        AppArtwork.caretaker => l10n.artworkCaretaker,
        AppArtwork.phone => l10n.artworkPhone,
      };

  @override
  Widget build(BuildContext context) {
    final assetPath = artwork.assetPath;
    final picture = assetPath != null
        ? Image.asset(assetPath, width: size, height: size, fit: BoxFit.contain)
        : Icon(artwork.placeholderIcon, size: size, color: AppColors.brand);
    // Scales the picture down only when its space is narrower than [size].
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: SizedBox(width: size, height: size, child: picture),
    );
  }
}
