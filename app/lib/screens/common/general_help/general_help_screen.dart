import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../constants/app_artwork.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../models/user_role.dart';
import '../../../routes/app_route_names.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_typography.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/status_message_layout.dart';

/// Help before sign-in (3I.2A, FD44): T03's "Ask caregiver for help" (Figma
/// `1:333`) and HELP on Welcome, role and account screens. Nobody is signed
/// in, so it shows no account or contact details, sends nothing and invents
/// no phone number: it tells the person to ask someone they trust. With a
/// [role] (opened from an account screen) it leads back to that role's sign
/// in and password recovery.
class GeneralHelpScreen extends StatelessWidget {
  const GeneralHelpScreen({super.key, this.role});

  final UserRole? role;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final role = this.role;
    return StatusMessageLayout(
      title: l10n.generalHelpTitle,
      artwork: AppArtwork.help,
      message: l10n.generalHelpMessage,
      // This is the help screen; HELP here would only reopen it.
      autoHelp: false,
      footer: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (role != null) ...[
            Text(l10n.generalHelpPasswordNote, style: AppTypography.body),
            const SizedBox(height: AppSpacing.medium),
          ],
          Text(
            l10n.emergencyNote,
            key: const Key('general-help-emergency'),
            style: AppTypography.body,
          ),
        ],
      ),
      actions: [
        if (role != null) ...[
          SarthiButton(
            key: const Key('general-help-sign-in'),
            label: l10n.backToSignInAction,
            icon: Icons.login,
            onPressed: () =>
                context.go(AppRoutePaths.auth(role, AuthStep.signIn)),
          ),
          SarthiButton(
            key: const Key('general-help-forgot'),
            label: l10n.forgotPasswordAction,
            icon: Icons.lock_reset,
            variant: SarthiButtonVariant.secondary,
            onPressed: () =>
                context.go(AppRoutePaths.auth(role, AuthStep.forgotPassword)),
          ),
        ] else
          SarthiButton(
            key: const Key('general-help-back'),
            label: l10n.backAction,
            icon: Icons.arrow_back,
            onPressed: () => context.canPop()
                ? context.pop()
                : context.go(AppRoutePaths.welcome),
          ),
      ],
    );
  }
}
