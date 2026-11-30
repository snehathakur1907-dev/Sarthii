import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../constants/app_artwork.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../models/user_role.dart';
import '../../../routes/app_route_names.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/status_message_layout.dart';

/// "Accounts unlinked", only after the service ended the link. Back and
/// the button both return to the profile.
class UnlinkedScreen extends StatelessWidget {
  const UnlinkedScreen({super.key, required this.role, required this.name});

  final UserRole role;

  /// The person who was unlinked.
  final String name;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    void profile() => context.go(AppRoutePaths.profile(role));
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) profile();
      },
      child: StatusMessageLayout(
        title: l10n.unlinkedTitle,
        artwork: AppArtwork.done,
        message: role == UserRole.caretaker
            ? l10n.unlinkedCaretakerMessage(name)
            : l10n.unlinkedTravellerMessage(name),
        actions: [
          SarthiButton(
            key: const Key('unlinked-profile'),
            label: l10n.backToProfileAction,
            icon: Icons.person_outline,
            onPressed: profile,
          ),
        ],
      ),
    );
  }
}
