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

/// C19 "Caretaker settings" (Figma `1:2661`): language, text size, SMS
/// updates and linked travellers (the profile, C18/L02), then Sign out and
/// Back.
class CaretakerSettingsScreen extends StatelessWidget {
  const CaretakerSettingsScreen({super.key});

  static const _role = UserRole.caretaker;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final appState = context.watch<AppState>();
    final id = context.select<SessionState, String>((s) => s.account?.id ?? '');
    return SarthiScreenLayout(
      title: l10n.caretakerSettingsTitle,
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
            key: const Key('settings-sms'),
            icon: Icons.sms_outlined,
            label: l10n.smsUpdatesAction,
            detail: appState.smsUpdates(id)
                ? l10n.smsDetailOn
                : l10n.smsDetailOff,
            onTap: () => context.push(AppRoutePaths.caretakerSms),
          ),
          const SizedBox(height: AppSpacing.medium),
          MenuRow(
            key: const Key('settings-travellers'),
            icon: Icons.people_outline,
            label: l10n.linkedTravellersTitle,
            onTap: () => context.push(AppRoutePaths.caretakerProfile),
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
