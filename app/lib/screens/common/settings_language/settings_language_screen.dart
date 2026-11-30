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

/// E08 "Choose your language" (Figma `1:1869`): English or नेपाली, each in
/// its own language. It uses the same saved preference as the header's
/// EN / नेपाली button, so both always agree; speech stops on a change.
class SettingsLanguageScreen extends StatelessWidget {
  const SettingsLanguageScreen({super.key, required this.role});

  final UserRole role;

  Future<void> _choose(BuildContext context, String value) async {
    final saved = await context.read<AppState>().setLanguagePreference(value);
    if (!saved ||
        !context.mounted ||
        !context.read<AppConfig>().mode.usesBackend) {
      return;
    }
    try {
      await context.read<AccountProfileService>().updatePreferences(
        locale: value,
      );
    } on Exception {
      // The device-wide choice remains saved; account sync can be retried.
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final appState = context.watch<AppState>();
    return SarthiScreenLayout(
      title: l10n.chooseLanguageTitle,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.languageSavedNote, style: AppTypography.body),
          if (appState.languageSaveFailed) ...[
            const SizedBox(height: AppSpacing.medium),
            InlineNotice(
              key: const Key('language-save-failed'),
              message: l10n.languageSaveFailed,
            ),
          ],
        ],
      ),
      actions: [
        OptionButton(
          key: const Key('language-en'),
          label: l10n.languageOptionEnglish,
          selected: appState.languageCode == 'en',
          onPressed: () => _choose(context, 'en'),
        ),
        OptionButton(
          key: const Key('language-ne'),
          label: l10n.languageOptionNepali,
          selected: appState.languageCode == 'ne',
          onPressed: () => _choose(context, 'ne'),
        ),
        SarthiButton(
          key: const Key('language-back'),
          label: l10n.backAction,
          icon: Icons.arrow_back,
          variant: SarthiButtonVariant.secondary,
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(AppRoutePaths.settings(role)),
        ),
      ],
    );
  }
}
