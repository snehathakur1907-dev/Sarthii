import 'package:flutter/material.dart';

import '../constants/app_artwork.dart';
import '../l10n/generated/app_localizations.dart';
import '../theme/app_colors.dart';
import '../theme/app_radii.dart';
import '../theme/app_spacing.dart';
import 'artwork_image.dart';

/// White panel with one illustration centred, as in the Figma frames.
///
/// Takes an [AppArtwork] value rather than a path, so unapproved files cannot
/// be shown. Artwork awaiting approval appears as a temporary Material icon.
class IllustrationPanel extends StatelessWidget {
  const IllustrationPanel({
    super.key,
    required this.artwork,
    this.decorative = false,
  });

  final AppArtwork artwork;

  /// True when the screen text already says what the picture shows.
  final bool decorative;

  static String semanticsLabelFor(AppLocalizations l10n, AppArtwork artwork) =>
      ArtworkImage.semanticsLabelFor(l10n, artwork);

  @override
  Widget build(BuildContext context) {
    final label = semanticsLabelFor(AppLocalizations.of(context), artwork);
    return Semantics(
      image: !decorative,
      label: decorative ? null : label,
      excludeSemantics: true,
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(
          minHeight: AppSpacing.illustrationPanelHeight,
        ),
        padding: const EdgeInsets.all(AppSpacing.medium),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadii.card),
        ),
        alignment: Alignment.center,
        child: ArtworkImage(
          artwork: artwork,
          size: AppSpacing.illustrationSize,
        ),
      ),
    );
  }
}
