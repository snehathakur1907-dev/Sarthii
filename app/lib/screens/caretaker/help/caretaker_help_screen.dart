import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../constants/app_artwork.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../models/user_role.dart';
import '../../../providers/session_state.dart';
import '../../../routes/app_route_names.dart';
import '../../../theme/app_typography.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/status_message_layout.dart';

/// Caretaker HELP (3I.2A, FD44): where travellers' requests appear, what
/// Sarthi does not do (no SMS, no calls for you) and the emergency note. It
/// never raises an alert: traveller alert submission is for travellers only.
class CaretakerHelpScreen extends StatelessWidget {
  const CaretakerHelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final hasTraveller = context.select<SessionState, bool>(
      (s) => s.selectedTraveller != null,
    );
    return StatusMessageLayout(
      title: l10n.caretakerHelpTitle,
      artwork: AppArtwork.help,
      message: l10n.caretakerHelpMessage,
      autoHelp: false,
      footer: Text(
        l10n.caretakerHelpSafety,
        key: const Key('caretaker-help-safety'),
        style: AppTypography.body,
      ),
      actions: [
        if (hasTraveller)
          SarthiButton(
            key: const Key('caretaker-help-alerts'),
            label: l10n.openAlertsAction,
            icon: Icons.notifications_outlined,
            onPressed: () =>
                context.pushReplacement(AppRoutePaths.caretakerAlerts),
          ),
        SarthiButton(
          key: const Key('caretaker-help-back'),
          label: l10n.backAction,
          icon: Icons.arrow_back,
          variant: hasTraveller
              ? SarthiButtonVariant.secondary
              : SarthiButtonVariant.primary,
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(AppRoutePaths.home(UserRole.caretaker)),
        ),
      ],
    );
  }
}
