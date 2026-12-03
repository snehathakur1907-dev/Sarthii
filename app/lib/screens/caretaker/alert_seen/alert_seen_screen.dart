import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../constants/app_artwork.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../models/place_flow_data.dart';
import '../../../routes/app_route_names.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/status_message_layout.dart';

/// C10 (Figma `1:2294`, "Anish knows you saw it"), only after the alert
/// service confirmed. Figma says the traveller knows; nothing is sent to
/// the traveller yet (3H), so this says the alert is marked as seen and
/// that the traveller is not told automatically (FD35).
class AlertSeenScreen extends StatelessWidget {
  const AlertSeenScreen({super.key, required this.outcome});

  final AlertSeenOutcome outcome;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    void alerts() => context.go(AppRoutePaths.caretakerAlerts);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) alerts();
      },
      child: StatusMessageLayout(
        title: l10n.alertSeenTitle,
        artwork: AppArtwork.done,
        message: l10n.alertSeenMessage(outcome.travellerName),
        actions: [
          SarthiButton(
            key: const Key('alert-seen-call'),
            label: l10n.callTravellerAction(outcome.travellerName),
            icon: Icons.phone_outlined,
            onPressed: () => context.push(
              AppRoutePaths.caretakerCallForAlert(outcome.alertId),
            ),
          ),
          SarthiButton(
            key: const Key('back-to-alerts'),
            label: l10n.backToAlertsAction,
            icon: Icons.list_alt,
            variant: SarthiButtonVariant.secondary,
            onPressed: alerts,
          ),
        ],
      ),
    );
  }
}
