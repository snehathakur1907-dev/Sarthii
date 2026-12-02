import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/generated/app_localizations.dart';
import '../providers/speech_controller.dart';
import '../routes/help_launcher.dart';
import '../services/speech_service.dart';

import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'brand_header.dart';
import 'listen_help_row.dart';

/// Shared screen scaffold in the Figma order:
/// header → Listen/HELP → title → content → actions.
///
/// The whole page scrolls as one unit so everything stays reachable at large
/// text. Short pages keep the actions at the bottom; long pages place them
/// after the content without overlap.
class SarthiScreenLayout extends StatelessWidget {
  const SarthiScreenLayout({
    super.key,
    required this.title,
    required this.content,
    this.actions = const [],
    this.showListenHelp = true,
    this.onListen,
    this.onHelp,
    this.autoHelp = true,
    this.listenText,
    this.headerTrailing,
    this.headerTrailingWidth = 0,
  });

  final String title;
  final Widget content;

  /// Full-width actions, main action first.
  final List<Widget> actions;

  /// Must stay true on traveller screens (AGENTS.md §7).
  final bool showListenHelp;
  final VoidCallback? onListen;
  final VoidCallback? onHelp;

  /// When [onHelp] is null, use the app's [HelpLauncher] (travellers get the
  /// help screen). Help screens themselves turn this off.
  final bool autoHelp;

  /// What Listen reads when [onListen] is null: the screen's main
  /// instruction or message (default: the title). Never field values.
  final String? listenText;

  /// Optional control after the language pill (see [BrandHeader]).
  final Widget? headerTrailing;
  final double headerTrailingWidth;

  /// Listen with the app's speech (3H.2): a tap speaks, a second tap stops.
  VoidCallback? _autoListen(BuildContext context) {
    final speech = Provider.of<SpeechController?>(context, listen: false);
    if (speech == null) return null;
    return () async {
      if (speech.speaking) {
        await speech.stop();
        return;
      }
      final l10n = AppLocalizations.of(context);
      final language = Localizations.localeOf(context).languageCode;
      final result = await speech.speak(listenText ?? title, language);
      if (result == SpeechResult.started || !context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          content: Text(
            result == SpeechResult.languageUnavailable
                ? l10n.speechUnavailable(
                    language == 'ne'
                        ? l10n.languageNameNepali
                        : l10n.languageNameEnglish,
                  )
                : l10n.speechFailed,
            key: const Key('speech-message'),
            style: AppTypography.body,
          ),
          actions: [
            TextButton(
              key: const Key('speech-message-ok'),
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.okAction, style: AppTypography.button),
            ),
          ],
        ),
      );
    };
  }

  @override
  Widget build(BuildContext context) {
    const horizontal = EdgeInsets.symmetric(
      horizontal: AppSpacing.screenHorizontal,
    );
    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: horizontal.copyWith(top: AppSpacing.large),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    BrandHeader(
                      trailing: headerTrailing,
                      trailingWidth: headerTrailingWidth,
                    ),
                    if (showListenHelp) ...[
                      const SizedBox(height: AppSpacing.section),
                      ListenHelpRow(
                        // HELP appears only after sign-in, unless the screen
                        // sets its own action.
                        showHelp:
                            onHelp != null ||
                            (Provider.of<HelpLauncher?>(
                                  context,
                                  listen: false,
                                )?.signedIn ??
                                true),
                        listening:
                            onListen == null &&
                            (Provider.of<SpeechController?>(context)
                                    ?.speaking ??
                                false),
                        onListen: onListen ?? _autoListen(context),
                        onHelp:
                            onHelp ??
                            (autoHelp
                                ? Provider.of<HelpLauncher?>(
                                    context,
                                    listen: false,
                                  )?.actionFor(context)
                                : null),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.section),
                    Semantics(
                      header: true,
                      child: Text(title, style: AppTypography.heading),
                    ),
                    const SizedBox(height: AppSpacing.section),
                    content,
                  ],
                ),
              ),
            ),
            // Fills any leftover height so actions sit at the bottom.
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: horizontal.copyWith(bottom: AppSpacing.large),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (actions.isNotEmpty)
                      const SizedBox(height: AppSpacing.section),
                    for (var i = 0; i < actions.length; i++) ...[
                      if (i > 0) const SizedBox(height: AppSpacing.medium),
                      actions[i],
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
