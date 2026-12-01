import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../models/place_flow_data.dart';
import '../../../models/saved_place.dart';
import '../../../providers/session_state.dart';
import '../../../routes/app_route_names.dart';
import '../../../services/places_service.dart';
import '../../../utils/place_labels.dart';
import '../../../widgets/inline_notice.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/status_message_layout.dart';

/// X02 "Remove `place`?" (Figma `1:4020`): an explicit confirmation with
/// the safe choice first (Keep place). Only a confirmed removal opens X03.
class RemovePlaceScreen extends StatefulWidget {
  const RemovePlaceScreen({super.key, required this.place});

  final SavedPlace place;

  @override
  State<RemovePlaceScreen> createState() => _RemovePlaceScreenState();
}

class _RemovePlaceScreenState extends State<RemovePlaceScreen> {
  var _removing = false;
  String? _notice;

  Future<void> _remove() async {
    if (_removing) return;
    final l10n = AppLocalizations.of(context);
    final scope = context.read<SessionState>().caretakerScope;
    if (scope == null) return;
    setState(() {
      _removing = true;
      _notice = null;
    });
    final result = await context.read<PlacesService>().removePlace(
      caretakerId: scope.caretakerId,
      travellerId: scope.traveller.id,
      placeId: widget.place.id,
    );
    if (!mounted) return;
    if (result is PlaceRemoved) {
      context.go(
        AppRoutePaths.caretakerPlaceRemoved,
        extra: PlaceChangeOutcome(
          place: result.place,
          travellerName: scope.traveller.name,
        ),
      );
      return;
    }
    setState(() {
      _removing = false;
      _notice = switch (result) {
        PlaceChangeDenied() => l10n.placeChangeDenied(scope.traveller.name),
        PlaceNotFound() => l10n.placeNoLongerSaved,
        _ => l10n.changeFailed,
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final name = context.select<SessionState, String>(
      (s) => s.selectedTraveller?.name ?? '',
    );
    return StatusMessageLayout(
      title: l10n.removePlaceTitle(placeLabel(l10n, widget.place)),
      message: l10n.removePlaceMessage(name),
      footer: _notice == null
          ? null
          : InlineNotice(
              key: const Key('remove-place-notice'),
              message: _notice!,
            ),
      actions: [
        SarthiButton(
          key: const Key('keep-place'),
          label: l10n.keepPlaceAction,
          icon: Icons.undo,
          onPressed: _removing ? null : () => context.pop(),
        ),
        SarthiButton(
          key: const Key('confirm-remove'),
          label: l10n.removeAction,
          icon: Icons.delete_outline,
          variant: SarthiButtonVariant.secondary,
          onPressed: _removing ? null : _remove,
        ),
      ],
    );
  }
}
