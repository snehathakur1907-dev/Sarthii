import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../models/user_role.dart';
import '../../../providers/app_state.dart';
import '../../../providers/session_state.dart';
import '../../../routes/app_route_names.dart';
import '../../../config/app_config.dart';
import '../../../services/account_profile_service.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_typography.dart';
import '../../../widgets/inline_notice.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_screen_layout.dart';

/// C20–C22 "SMS updates" (Figma `1:2698`, `1:2737`, `1:2773`). Only the
/// caretaker's choice is saved, on this phone for this account; nothing is
/// sent, because SMS delivery needs the backend (FD43). In-app alerts
/// always stay on, and the wording never claims a message was delivered.
class SmsSettingsScreen extends StatefulWidget {
  const SmsSettingsScreen({super.key});

  @override
  State<SmsSettingsScreen> createState() => _SmsSettingsScreenState();
}

class _SmsSettingsScreenState extends State<SmsSettingsScreen> {
  bool _saveFailed = false;

  Future<void> _set(String accountId, bool value) async {
    final config = context.read<AppConfig>();
    final profile = context.read<AccountProfileService>();
    final saved = await context.read<AppState>().setSmsUpdates(
      accountId,
      value,
    );
    var synced = true;
    if (saved && mounted && config.mode.usesBackend) {
      try {
        await profile.updatePreferences(smsUpdatesEnabled: value);
      } on Exception {
        synced = false;
      }
    }
    if (!mounted) return;
    setState(() {
      _saveFailed = !saved || !synced;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final id = context.select<SessionState, String>((s) => s.account?.id ?? '');
    final on = context.watch<AppState>().smsUpdates(id);
    return SarthiScreenLayout(
      title: l10n.smsUpdatesAction,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.smsExplain, style: AppTypography.body),
          const SizedBox(height: AppSpacing.section),
          Semantics(
            liveRegion: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(on ? Icons.sms_outlined : Icons.notifications_outlined),
                const SizedBox(width: AppSpacing.small),
                Expanded(
                  child: Text(
                    on ? l10n.smsOnStatus : l10n.smsOffStatus,
                    key: const Key('sms-status'),
                    style: AppTypography.body,
                  ),
                ),
              ],
            ),
          ),
          if (_saveFailed) ...[
            const SizedBox(height: AppSpacing.medium),
            InlineNotice(
              key: const Key('sms-save-failed'),
              message: l10n.settingSaveFailed,
            ),
          ],
        ],
      ),
      actions: [
        SarthiButton(
          key: const Key('sms-toggle'),
          label: on ? l10n.turnSmsOffAction : l10n.turnSmsOnAction,
          icon: on ? Icons.notifications_off_outlined : Icons.sms_outlined,
          onPressed: () => _set(id, !on),
        ),
        SarthiButton(
          key: const Key('sms-back'),
          label: l10n.backAction,
          icon: Icons.arrow_back,
          variant: SarthiButtonVariant.secondary,
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(AppRoutePaths.settings(UserRole.caretaker)),
        ),
      ],
    );
  }
}
