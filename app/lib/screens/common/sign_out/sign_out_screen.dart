import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../models/user_role.dart';
import '../../../providers/journey_state.dart';
import '../../../providers/session_state.dart';
import '../../../providers/speech_controller.dart';
import '../../../routes/app_route_names.dart';
import '../../../services/backend_session_service.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/status_message_layout.dart';

/// E07 "Sign out?" (Figma `1:1832`) for both roles: Stay signed in comes
/// first, so the safe choice is the easy one. Signing out stops speech and
/// clears the session; device language and text size stay (FD43).
class SignOutScreen extends StatelessWidget {
  const SignOutScreen({super.key, required this.role});

  final UserRole role;

  /// Every Sign out button goes through here. A traveller with a trip in
  /// progress gets the stronger end-trip confirmation instead (3G.3).
  static void open(BuildContext context, UserRole role) {
    if (role == UserRole.traveller && context.read<JourneyState>().inProgress) {
      context.push(
        AppRoutePaths.travellerJourneyEnd,
        extra: EndTripNext.signOut,
      );
      return;
    }
    context.push(AppRoutePaths.signOut(role));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return StatusMessageLayout(
      title: l10n.signOutTitle,
      message: l10n.signOutMessage,
      actions: [
        SarthiButton(
          key: const Key('stay-signed-in'),
          label: l10n.staySignedInAction,
          icon: Icons.check,
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(AppRoutePaths.settings(role)),
        ),
        SarthiButton(
          key: const Key('confirm-sign-out'),
          label: l10n.signOutAction,
          icon: Icons.logout,
          variant: SarthiButtonVariant.secondary,
          onPressed: () {
            context.read<SpeechController>().stop().ignore();
            context.read<BackendSessionService>().signOut().ignore();
            context.read<SessionState>().signOut();
            context.go(
              role == UserRole.traveller
                  ? AppRoutePaths.travellerSignIn
                  : AppRoutePaths.caretakerSignIn,
            );
          },
        ),
      ],
    );
  }
}
