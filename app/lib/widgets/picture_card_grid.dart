import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import '../utils/text_measure.dart';
import 'picture_card.dart';

/// Picture cards two per row, as in Figma (2 × 184 dp with a 16 dp gap).
///
/// Falls back to one card per row when a label's longest word would not fit
/// in half the width (narrow screen, large text or long Nepali words), so
/// words are never split or clipped. Cards in a row share the same height.
class PictureCardGrid extends StatelessWidget {
  const PictureCardGrid({super.key, required this.cards});

  final List<PictureCard> cards;

  static const gap = AppSpacing.buttonGap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final half = (constraints.maxWidth - gap) / 2;
        var needed = AppSpacing.pictureCardArtwork;
        for (final card in cards) {
          for (final word in card.label.split(RegExp(r'\s+'))) {
            final width = measureTextWidth(context, word, AppTypography.button);
            if (width > needed) needed = width;
          }
        }
        // Card padding plus a little slack for the InkWell's clip.
        needed += PictureCard.padding * 2 + 2;

        if (half < needed) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < cards.length; i++) ...[
                if (i > 0) const SizedBox(height: gap),
                cards[i],
              ],
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < cards.length; i += 2) ...[
              if (i > 0) const SizedBox(height: gap),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: cards[i]),
                    const SizedBox(width: gap),
                    Expanded(
                      child: i + 1 < cards.length
                          ? cards[i + 1]
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
