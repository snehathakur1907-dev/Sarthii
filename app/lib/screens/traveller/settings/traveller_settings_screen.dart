import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../models/user_role.dart';
import '../../../providers/app_state.dart';
import '../../../providers/session_state.dart';
import '../../../routes/app_route_names.dart';
import '../../../theme/app_spacing.dart';
import '../../../widgets/menu_row.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_screen_layout.dart';
import '../../common/sign_out/sign_out_screen.dart';

/// E01 "Your settings" (Figma `1:1605`): language, text size, journey
/// sharing and trusted caretakers, each with its current value, then Sign
/// out and Back. HELP stays visible as on every traveller screen.
class TravellerSettingsScreen extends StatelessWidget {
  const TravellerSettingsScreen({super.key});

  static const _role = UserRole.traveller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final appState = context.watch<AppState>();
    final id = context.select<SessionState, String>((s) => s.account?.id ?? '');
    final sharing = appState.journeySharingDefault(id);
    return SarthiScreenLayout(
      title: l10n.settingsTitle,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MenuRow(
            key: const Key('settings-language'),
            icon: Icons.translate,
            label: l10n.languageAction,
            detail: appState.languageCode == 'ne'
                ? l10n.languageOptionNepali
                : l10n.languageOptionEnglish,
            onTap: () => context.push(AppRoutePaths.settingsLanguage(_role)),
          ),
          const SizedBox(height: AppSpacing.medium),
          MenuRow(
            key: const Key('settings-text-size'),
            icon: Icons.format_size,
            label: l10n.textSizeAction,
            detail: appState.largeTextEnabled
                ? l10n.textLargeOption
                : l10n.textStandardOption,
            onTap: () => context.push(AppRoutePaths.settingsTextSize(_role)),
          ),
          const SizedBox(height: AppSpacing.medium),
          MenuRow(
            key: const Key('settings-sharing'),
            icon: Icons.visibility_outlined,
            label: l10n.journeySharingAction,
            detail: sharing ? l10n.sharingDetailOn : l10n.sharingDetailOff,
            onTap: () => context.push(AppRoutePaths.travellerSharingSettings),
          ),
          const SizedBox(height: AppSpacing.medium),
          MenuRow(
            key: const Key('settings-caretakers'),
            icon: Icons.family_restroom,
            label: l10n.trustedCaretakersAction,
            onTap: () => context.push(AppRoutePaths.travellerCaretakers),
          ),
        ],
      ),
      actions: [
        SarthiButton(
          key: const Key('settings-sign-out'),
          label: l10n.signOutAction,
          icon: Icons.logout,
          variant: SarthiButtonVariant.secondary,
          onPressed: () => SignOutScreen.open(context, _role),
        ),
        SarthiButton(
          key: const Key('settings-back'),
          label: l10n.backAction,
          icon: Icons.arrow_back,
          variant: SarthiButtonVariant.secondary,
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(AppRoutePaths.home(_role)),
        ),
      ],
    );
  }
}
