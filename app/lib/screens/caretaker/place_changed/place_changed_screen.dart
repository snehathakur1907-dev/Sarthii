import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../constants/app_artwork.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../models/place_flow_data.dart';
import '../../../routes/app_route_names.dart';
import '../../../utils/place_labels.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/status_message_layout.dart';

/// X10 "Place updated" (Figma `1:4317`) and X03 "Place removed" (Figma
/// `1:4057`), shown only after the service confirmed the change. Back and
/// the button both return to C12.
class PlaceChangedScreen extends StatelessWidget {
  const PlaceChangedScreen.updated({super.key, required this.outcome})
    : removed = false;

  const PlaceChangedScreen.removed({super.key, required this.outcome})
    : removed = true;

  final PlaceChangeOutcome outcome;
  final bool removed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    void places() => context.go(AppRoutePaths.caretakerPlaces);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) places();
      },
      child: StatusMessageLayout(
        title: removed ? l10n.placeRemovedTitle : l10n.placeUpdatedTitle,
        artwork: AppArtwork.done,
        message: removed
            ? l10n.placeRemovedMessage(
                placeLabel(l10n, outcome.place),
                outcome.travellerName,
              )
            : l10n.placeUpdatedMessage(outcome.travellerName),
        actions: [
          SarthiButton(
            key: const Key('back-to-places'),
            label: l10n.backToPlacesAction,
            icon: Icons.list_alt,
            onPressed: places,
          ),
        ],
      ),
    );
  }
}
