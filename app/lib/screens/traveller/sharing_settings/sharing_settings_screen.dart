import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../models/user_role.dart';
import '../../../providers/app_state.dart';
import '../../../providers/session_state.dart';
import '../../../routes/app_route_names.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_typography.dart';
import '../../../widgets/inline_notice.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_screen_layout.dart';

/// Journey sharing default (3H.3, FD43), from E04–E06 (Figma `1:1720`,
/// `1:1760`, `1:1796`). Linking (approval) is separate: this only decides
/// whether new trips start shared. It changes nothing for a trip already
/// under way (that has its own Share switch), and practice is never shared.
class SharingSettingsScreen extends StatefulWidget {
  const SharingSettingsScreen({super.key});

  @override
  State<SharingSettingsScreen> createState() => _SharingSettingsScreenState();
}

class _SharingSettingsScreenState extends State<SharingSettingsScreen> {
  bool _saveFailed = false;

  Future<void> _set(String accountId, bool value) async {
    final saved = await context.read<AppState>().setJourneySharingDefault(
      accountId,
      value,
    );
    if (!mounted) return;
    setState(() {
      _saveFailed = !saved;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final id = context.select<SessionState, String>((s) => s.account?.id ?? '');
    final on = context.watch<AppState>().journeySharingDefault(id);
    return SarthiScreenLayout(
      title: l10n.journeySharingAction,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.sharingDefaultExplain, style: AppTypography.body),
          const SizedBox(height: AppSpacing.section),
          Semantics(
            liveRegion: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(on ? Icons.visibility_outlined : Icons.visibility_off),
                const SizedBox(width: AppSpacing.small),
                Expanded(
                  child: Text(
                    on ? l10n.sharingDefaultOn : l10n.sharingDefaultOff,
                    key: const Key('sharing-default-status'),
                    style: AppTypography.body,
                  ),
                ),
              ],
            ),
          ),
          if (_saveFailed) ...[
            const SizedBox(height: AppSpacing.medium),
            InlineNotice(
              key: const Key('sharing-save-failed'),
              message: l10n.settingSaveFailed,
            ),
          ],
        ],
      ),
      actions: [
        SarthiButton(
          key: const Key('sharing-default-toggle'),
          label: on ? l10n.dontShareTripsAction : l10n.shareTripsAction,
          icon: on ? Icons.visibility_off : Icons.visibility_outlined,
          onPressed: () => _set(id, !on),
        ),
        SarthiButton(
          key: const Key('sharing-default-back'),
          label: l10n.backAction,
          icon: Icons.arrow_back,
          variant: SarthiButtonVariant.secondary,
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(AppRoutePaths.settings(UserRole.traveller)),
        ),
      ],
    );
  }
}
