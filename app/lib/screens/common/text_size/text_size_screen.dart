import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../config/app_config.dart';
import '../../../models/user_role.dart';
import '../../../providers/app_state.dart';
import '../../../routes/app_route_names.dart';
import '../../../services/account_profile_service.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_typography.dart';
import '../../../widgets/inline_notice.dart';
import '../../../widgets/option_button.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_screen_layout.dart';

/// E02 "Text size" (Figma `1:1644`): Standard or Large. The phone's own
/// text size is always kept; Large only ever makes text bigger (FD43). The
/// choice is saved for this phone, not for one account.
class TextSizeScreen extends StatefulWidget {
  const TextSizeScreen({super.key, required this.role});

  final UserRole role;

  @override
  State<TextSizeScreen> createState() => _TextSizeScreenState();
}

class _TextSizeScreenState extends State<TextSizeScreen> {
  bool _saveFailed = false;

  Future<void> _choose(bool large) async {
    final config = context.read<AppConfig>();
    final profile = context.read<AccountProfileService>();
    final saved = await context.read<AppState>().setLargeTextEnabled(large);
    if (saved && mounted && config.mode.usesBackend) {
      try {
        await profile.updatePreferences(largeTextEnabled: large);
      } on Exception {
        // Device accessibility remains available if account sync is offline.
      }
    }
    if (!mounted) return;
    setState(() {
      _saveFailed = !saved;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final large = context.watch<AppState>().largeTextEnabled;
    return SarthiScreenLayout(
      title: l10n.textSizeTitle,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              large ? l10n.largeTextOnStatus : l10n.standardTextStatus,
              key: const Key('text-size-status'),
              style: AppTypography.sectionHeading,
            ),
          ),
          const SizedBox(height: AppSpacing.medium),
          Text(l10n.textSizePhoneNote, style: AppTypography.body),
          if (_saveFailed) ...[
            const SizedBox(height: AppSpacing.medium),
            InlineNotice(
              key: const Key('text-size-save-failed'),
              message: l10n.settingSaveFailed,
            ),
          ],
        ],
      ),
      actions: [
        OptionButton(
          key: const Key('text-standard'),
          label: l10n.textStandardOption,
          selected: !large,
          onPressed: () => _choose(false),
        ),
        OptionButton(
          key: const Key('text-large'),
          label: l10n.textLargeOption,
          selected: large,
          onPressed: () => _choose(true),
        ),
        SarthiButton(
          key: const Key('text-size-back'),
          label: l10n.backAction,
          icon: Icons.arrow_back,
          variant: SarthiButtonVariant.secondary,
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(AppRoutePaths.settings(widget.role)),
        ),
      ],
    );
  }
}
