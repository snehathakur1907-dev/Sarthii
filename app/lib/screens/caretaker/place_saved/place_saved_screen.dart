import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../constants/app_artwork.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../models/place_flow_data.dart';
import '../../../routes/app_route_names.dart';
import '../../../utils/place_labels.dart';
import '../../../widgets/inline_notice.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/status_message_layout.dart';

/// C15 "`place` saved" (Figma `1:2516`), only after the service saved the
/// place. If it answered a request, it says whether the request is closed;
/// a request that could not be closed is reported, not hidden. Back and
/// View places both open C12.
class PlaceSavedScreen extends StatelessWidget {
  const PlaceSavedScreen({super.key, required this.outcome});

  final PlaceSavedOutcome outcome;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final name = outcome.travellerName;
    void places() => context.go(AppRoutePaths.caretakerPlaces);
    final requestNote = switch (outcome.requestResolved) {
      true => l10n.requestAnswered(name),
      false => l10n.requestStillOpen,
      null => null,
    };

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) places();
      },
      child: StatusMessageLayout(
        title: l10n.placeSavedTitle(placeLabel(l10n, outcome.place)),
        artwork: AppArtwork.done,
        message: l10n.placeSavedMessage(name),
        footer: requestNote == null
            ? null
            : InlineNotice(
                key: const Key('place-saved-request'),
                message: requestNote,
              ),
        actions: [
          SarthiButton(
            key: const Key('view-places'),
            label: l10n.viewPlacesAction,
            icon: Icons.list_alt,
            onPressed: places,
          ),
        ],
      ),
    );
  }
}
