import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../constants/app_artwork.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../models/user_role.dart';
import '../../../routes/app_route_names.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/status_message_layout.dart';

/// T03 "Try your password again" (Figma `1:333`), for both roles: Try
/// again and password recovery. General caretaker assistance is not offered
/// before authentication because no linked account is known at this point.
class SignInFailedScreen extends StatelessWidget {
  const SignInFailedScreen({super.key, required this.role});

  final UserRole role;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return StatusMessageLayout(
      title: l10n.signInFailedTitle,
      artwork: AppArtwork.help,
      message: l10n.signInFailedMessage,
      actions: [
        SarthiButton(
          key: const Key('sign-in-failed-retry'),
          label: l10n.tryAgainAction,
          icon: Icons.replay,
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(AppRoutePaths.auth(role, AuthStep.signIn)),
        ),
        SarthiButton(
          key: const Key('sign-in-failed-forgot'),
          label: l10n.forgotPasswordAction,
          icon: Icons.lock_reset,
          variant: SarthiButtonVariant.secondary,
          onPressed: () => context.pushReplacement(
            AppRoutePaths.auth(role, AuthStep.forgotPassword),
          ),
        ),
      ],
    );
  }
}
