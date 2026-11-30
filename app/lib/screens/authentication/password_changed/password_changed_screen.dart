import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../constants/app_artwork.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../models/user_role.dart';
import '../../../routes/app_route_names.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/status_message_layout.dart';

/// Confirmation after a password reset, on the status layout (FD21). Shown
/// only after the service confirms the change.
class PasswordChangedScreen extends StatelessWidget {
  const PasswordChangedScreen({super.key, required this.role});

  final UserRole role;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    void signIn() => context.go(AppRoutePaths.auth(role, AuthStep.signIn));
    // The flow behind this screen is finished, so system Back goes to sign
    // in rather than closing the app or reopening old steps.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) signIn();
      },
      child: StatusMessageLayout(
        title: l10n.passwordChangedTitle,
        artwork: AppArtwork.done,
        message: l10n.passwordChangedMessage,
        actions: [
          SarthiButton(
            key: const Key('password-changed-sign-in'),
            label: l10n.signInAction,
            icon: Icons.login,
            onPressed: signIn,
          ),
        ],
      ),
    );
  }
}
