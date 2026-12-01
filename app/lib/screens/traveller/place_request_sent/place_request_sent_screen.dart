import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../constants/app_artwork.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../models/user_role.dart';
import '../../../routes/app_route_names.dart';
import '../../../services/place_request_service.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/status_message_layout.dart';

/// N03 "Request sent" (Figma `1:763`). Only reachable with the service's
/// confirmation; Back and "Back home" both return to D01.
class PlaceRequestSentScreen extends StatelessWidget {
  const PlaceRequestSentScreen({super.key, required this.result});

  final PlaceRequestSent result;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    void home() => context.go(AppRoutePaths.home(UserRole.traveller));
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) home();
      },
      child: StatusMessageLayout(
        title: l10n.placeRequestSentTitle,
        artwork: AppArtwork.done,
        message: l10n.placeRequestSentMessage(result.caretakerName),
        actions: [
          SarthiButton(
            key: const Key('place-request-home'),
            label: l10n.backHomeAction,
            icon: Icons.home_outlined,
            onPressed: home,
          ),
        ],
      ),
    );
  }
}
