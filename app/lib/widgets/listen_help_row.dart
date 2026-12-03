import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import '../utils/text_measure.dart';
import 'sarthi_button.dart';

/// Listen and HELP side by side; stacked when they cannot fit (narrow screen,
/// large text or longer Nepali labels). HELP is never squeezed out; it is
/// left out only before sign-in ([showHelp] false), when there is no
/// caretaker to reach yet.
class ListenHelpRow extends StatelessWidget {
  const ListenHelpRow({
    super.key,
    required this.onListen,
    required this.onHelp,
    this.listening = false,
    this.showHelp = true,
  });

  final VoidCallback? onListen;
  final VoidCallback? onHelp;

  /// False before sign-in: Listen is shown on its own, full width.
  final bool showHelp;

  /// While speaking, the Listen button says "Stop" and stops the speech.
  final bool listening;

  static const listenIcon = Icons.volume_up;
  static const helpIcon = Icons.support_agent;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final listen = SarthiButton(
      key: const Key('listen-button'),
      label: listening ? l10n.stopListenAction : l10n.listenAction,
      icon: listening ? Icons.stop : listenIcon,
      variant: SarthiButtonVariant.listen,
      onPressed: onListen,
    );
    if (!showHelp) return listen;
    final help = SarthiButton(
      key: const Key('help-button'),
      label: l10n.helpAction,
      icon: helpIcon,
      variant: SarthiButtonVariant.help,
      onPressed: onHelp,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        double needed(String label) =>
            measureTextWidth(context, label, AppTypography.button) +
            SarthiButton.iconSize +
            SarthiButton.iconGap +
            SarthiButton.horizontalPadding * 2;
        final half = (constraints.maxWidth - AppSpacing.buttonGap) / 2;
        final fits =
            needed(l10n.listenAction) <= half &&
            needed(l10n.helpAction) <= half;

        if (fits) {
          return Row(
            children: [
              Expanded(child: listen),
              const SizedBox(width: AppSpacing.buttonGap),
              Expanded(child: help),
            ],
          );
        }
        return Column(
          children: [
            listen,
            const SizedBox(height: AppSpacing.medium),
            help,
          ],
        );
      },
    );
  }
}
