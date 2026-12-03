import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../models/place_flow_data.dart';
import '../../../models/saved_place.dart';
import '../../../models/travel_route.dart';
import '../../../providers/session_state.dart';
import '../../../routes/app_route_names.dart';
import '../../../services/place_request_service.dart';
import '../../../services/places_service.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_typography.dart';
import '../../../utils/place_labels.dart';
import '../../../widgets/illustration_panel.dart';
import '../../../widgets/inline_notice.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_screen_layout.dart';

/// C14 "Check the place" (Figma `1:2443`): the picture and name for the
/// chosen traveller, then Save place or Edit. Only a confirmed save opens
/// C15; a request is marked answered only after the place is saved.
class CheckPlaceScreen extends StatefulWidget {
  const CheckPlaceScreen({super.key, required this.check});

  final NewPlaceCheck check;

  @override
  State<CheckPlaceScreen> createState() => _CheckPlaceScreenState();
}

class _CheckPlaceScreenState extends State<CheckPlaceScreen> {
  var _saving = false;
  String? _notice;
  Future<List<JourneyStep>>? _preview;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = context.read<SessionState>().caretakerScope;
    if (scope != null && widget.check.draft.routeConfiguration != null) {
      _preview ??= context.read<PlacesService>().previewRoute(
        travellerId: scope.traveller.id,
        draft: widget.check.draft,
      );
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    final l10n = AppLocalizations.of(context);
    final scope = context.read<SessionState>().caretakerScope;
    if (scope == null) return;
    final places = context.read<PlacesService>();
    final requests = context.read<PlaceRequestService>();
    if (widget.check.draft.routeConfiguration != null) {
      try {
        final steps = await _preview;
        if (steps == null || steps.isEmpty) {
          throw const PlacesUnavailableException();
        }
      } on Exception {
        if (mounted) setState(() => _notice = l10n.routePreviewFailed);
        return;
      }
    }
    setState(() {
      _saving = true;
      _notice = null;
    });

    PlaceChangeResult result;
    bool? requestResolved;
    if (widget.check.requestId case final requestId?) {
      if (requests.supportsAtomicFulfillment) {
        final fulfilment = await requests.fulfillRequest(
          caretakerId: scope.caretakerId,
          requestId: requestId,
          draft: widget.check.draft,
        );
        requestResolved = fulfilment.resolution is PlaceRequestResolved;
        final place = fulfilment.place;
        result = place == null
            ? const PlaceChangeUnavailable()
            : PlaceSaved(place);
      } else {
        // The prototype has no server transaction. Preserve its established
        // save-then-close behavior while the backend path stays atomic.
        result = await places.addPlace(
          caretakerId: scope.caretakerId,
          travellerId: scope.traveller.id,
          draft: widget.check.draft,
        );
        if (result is PlaceSaved) {
          final resolution = await requests.resolveRequest(
            caretakerId: scope.caretakerId,
            requestId: requestId,
            outcome: PlaceRequestOutcome.placeAdded,
          );
          requestResolved = resolution is PlaceRequestResolved;
        }
      }
    } else {
      result = await places.addPlace(
        caretakerId: scope.caretakerId,
        travellerId: scope.traveller.id,
        draft: widget.check.draft,
      );
    }
    if (!mounted) return;
    if (result is! PlaceSaved) {
      setState(() {
        _saving = false;
        _notice = switch (result) {
          PlaceChangeDenied() => l10n.placeChangeDenied(scope.traveller.name),
          PlaceNameTaken(:final name) => l10n.placeNameTaken(name),
          _ => l10n.changeFailed,
        };
      });
      return;
    }

    if (!mounted) return;
    // Replaces the whole add flow so Back cannot save the place twice.
    context.go(
      AppRoutePaths.caretakerPlaceSaved,
      extra: PlaceSavedOutcome(
        place: result.place,
        travellerName: scope.traveller.name,
        requestResolved: requestResolved,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final draft = widget.check.draft;
    final name = context.select<SessionState, String>(
      (s) => s.selectedTraveller?.name ?? '',
    );
    final label = placeLabel(
      l10n,
      SavedPlace(id: '', kind: draft.kind, name: draft.trimmedName),
    );

    return SarthiScreenLayout(
      title: l10n.checkPlaceTitle,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          IllustrationPanel(artwork: draft.kind.artwork, decorative: true),
          const SizedBox(height: AppSpacing.section),
          Text(
            label,
            key: const Key('check-place-label'),
            style: AppTypography.personName,
          ),
          const SizedBox(height: AppSpacing.small),
          Text(l10n.toolsForTraveller(name), style: AppTypography.body),
          if (draft.routeConfiguration != null) ...[
            const SizedBox(height: AppSpacing.section),
            Text(l10n.routePreviewTitle, style: AppTypography.personName),
            const SizedBox(height: AppSpacing.small),
            FutureBuilder<List<JourneyStep>>(
              future: _preview,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return Text(l10n.loadingMessage, style: AppTypography.body);
                }
                if (snapshot.hasError || (snapshot.data?.isEmpty ?? true)) {
                  return InlineNotice(message: l10n.routePreviewFailed);
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (index, step) in snapshot.data!.indexed)
                      Padding(
                        padding: const EdgeInsets.only(
                          bottom: AppSpacing.small,
                        ),
                        child: Text(
                          '${index + 1}. ${step.instruction}',
                          style: AppTypography.fieldValue,
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
          if (_notice case final notice?) ...[
            const SizedBox(height: AppSpacing.medium),
            InlineNotice(key: const Key('check-place-notice'), message: notice),
          ],
        ],
      ),
      actions: [
        SarthiButton(
          key: const Key('save-place'),
          label: l10n.savePlaceAction,
          icon: Icons.check,
          onPressed: _saving ? null : _save,
        ),
        SarthiButton(
          key: const Key('check-place-edit'),
          label: l10n.editAction,
          icon: Icons.edit_outlined,
          variant: SarthiButtonVariant.secondary,
          onPressed: _saving ? null : () => context.pop(),
        ),
      ],
    );
  }
}
