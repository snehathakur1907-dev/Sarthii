import 'package:flutter/material.dart';

import '../constants/app_artwork.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'illustration_panel.dart';
import 'sarthi_screen_layout.dart';

/// Confirmation and message screens (the "status / message" layout from the
/// 3A frame map): picture, one short message and stacked actions.
class StatusMessageLayout extends StatelessWidget {
  const StatusMessageLayout({
    super.key,
    required this.title,
    this.artwork,
    required this.message,
    required this.actions,
    this.footer,
    this.autoHelp = true,
  });

  final String title;

  /// Optional: plain information screens may have no picture.
  final AppArtwork? artwork;
  final String message;
  final List<Widget> actions;

  /// Optional extra content under the message, such as an inline notice.
  final Widget? footer;

  /// See `SarthiScreenLayout.autoHelp`.
  final bool autoHelp;

  @override
  Widget build(BuildContext context) {
    return SarthiScreenLayout(
      title: title,
      autoHelp: autoHelp,
      listenText: '$title. $message',
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The message says what happened, so the picture is decorative.
          if (artwork case final artwork?) ...[
            IllustrationPanel(artwork: artwork, decorative: true),
            const SizedBox(height: AppSpacing.section),
          ],
          Semantics(
            liveRegion: true,
            child: Text(message, style: AppTypography.body),
          ),
          if (footer case final footer?) ...[
            const SizedBox(height: AppSpacing.medium),
            footer,
          ],
        ],
      ),
      actions: actions,
    );
  }
}
