import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../constants/app_artwork.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../models/place_flow_data.dart';
import '../../../routes/app_route_names.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/status_message_layout.dart';

/// "Request closed", only after the service closed it. Back and the button
/// both return to the request list.
class RequestClosedScreen extends StatelessWidget {
  const RequestClosedScreen({super.key, required this.outcome});

  final RequestClosedOutcome outcome;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    void requests() => context.go(AppRoutePaths.caretakerRequests);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) requests();
      },
      child: StatusMessageLayout(
        title: l10n.requestClosedTitle,
        artwork: AppArtwork.done,
        message: l10n.requestClosedMessage(outcome.travellerName),
        actions: [
          SarthiButton(
            key: const Key('back-to-requests'),
            label: l10n.backToRequestsAction,
            icon: Icons.list_alt,
            onPressed: requests,
          ),
        ],
      ),
    );
  }
}
