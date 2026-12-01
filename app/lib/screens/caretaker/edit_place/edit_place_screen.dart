import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../models/place_flow_data.dart';
import '../../../models/saved_place.dart';
import '../../../providers/session_state.dart';
import '../../../routes/app_route_names.dart';
import '../../../services/places_service.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_typography.dart';
import '../../../utils/caretaker_navigation.dart';
import '../../../utils/place_draft_validator.dart';
import '../../../utils/place_labels.dart';
import '../../../widgets/illustration_panel.dart';
import '../../../widgets/inline_notice.dart';
import '../../../widgets/place_draft_fields.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_screen_layout.dart';

/// X01 "Edit `place`" (Figma `1:3981`, one layout for every place):
/// picture and name prefilled, Save changes (X10 after the service
/// confirms), Remove place (X02) and Back. Figma's "Save sample changes"
/// becomes a real save.
class EditPlaceScreen extends StatefulWidget {
  const EditPlaceScreen({super.key, required this.placeId});

  final String placeId;

  @override
  State<EditPlaceScreen> createState() => _EditPlaceScreenState();
}

class _EditPlaceScreenState extends State<EditPlaceScreen> {
  final _name = TextEditingController();
  Future<SavedPlace?>? _place;
  SavedPlace? _loaded;
  var _kind = PlaceKind.other;
  PlaceDraftIssue? _issue;
  String? _takenName;
  String? _notice;
  var _saving = false;

  // The router reuses this screen when only the id in the link changes.
  @override
  void didUpdateWidget(covariant EditPlaceScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.placeId != widget.placeId) _place = _load()..ignore();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _place ??= _load();
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<SavedPlace?> _load() async {
    final scope = context.read<SessionState>().caretakerScope;
    if (scope == null) return null;
    final places = await context.read<PlacesService>().placesForCaretaker(
      caretakerId: scope.caretakerId,
      travellerId: scope.traveller.id,
    );
    SavedPlace? place;
    for (final candidate in places) {
      if (candidate.id == widget.placeId) place = candidate;
    }
    if (!mounted) return place;
    _loaded = place;
    if (place != null) {
      _kind = place.kind;
      _name.text = place.name ?? '';
    }
    return place;
  }

  void _retry() {
    final place = _load()..ignore();
    setState(() {
      _place = place;
    });
  }

  void _back() => context.canPop()
      ? context.pop()
      : context.go(AppRoutePaths.caretakerPlaces);

  Future<void> _save() async {
    if (_saving) return;
    final l10n = AppLocalizations.of(context);
    final scope = context.read<SessionState>().caretakerScope;
    if (scope == null) return;
    final draft = PlaceDraft(kind: _kind, name: _name.text);
    final issue = PlaceDraftValidator.check(draft);
    setState(() {
      _issue = issue;
      _takenName = null;
      _notice = null;
    });
    if (issue != null) return;

    setState(() => _saving = true);
    final result = await context.read<PlacesService>().updatePlace(
      caretakerId: scope.caretakerId,
      travellerId: scope.traveller.id,
      placeId: widget.placeId,
      draft: draft,
    );
    if (!mounted) return;
    switch (result) {
      case PlaceSaved(:final place):
        context.go(
          AppRoutePaths.caretakerPlaceUpdated,
          extra: PlaceChangeOutcome(
            place: place,
            travellerName: scope.traveller.name,
          ),
        );
      case PlaceNameTaken(:final name):
        setState(() {
          _saving = false;
          _takenName = name;
        });
      default:
        setState(() {
          _saving = false;
          _notice = switch (result) {
            PlaceChangeDenied() => l10n.placeChangeDenied(scope.traveller.name),
            PlaceNotFound() => l10n.placeNoLongerSaved,
            _ => l10n.changeFailed,
          };
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final name = context.select<SessionState, String>(
      (s) => s.selectedTraveller?.name ?? '',
    );
    final back = SarthiButton(
      key: const Key('edit-place-back'),
      label: l10n.backAction,
      icon: Icons.arrow_back,
      variant: SarthiButtonVariant.secondary,
      onPressed: _back,
    );

    return FutureBuilder<SavedPlace?>(
      future: _place,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return SarthiScreenLayout(
            title: l10n.savedPlacesAction,
            content: Semantics(
              liveRegion: true,
              child: Text(l10n.loadingMessage, style: AppTypography.body),
            ),
            actions: [back],
          );
        }
        if (snapshot.error is PlacesAccessDeniedException) {
          return SarthiScreenLayout(
            title: l10n.savedPlacesAction,
            content: InlineNotice(
              key: const Key('edit-place-denied'),
              message: l10n.placesAccessDenied(name),
            ),
            actions: [
              SarthiButton(
                key: const Key('edit-place-dashboard'),
                label: l10n.backToDashboardAction,
                icon: Icons.home_outlined,
                onPressed: () => backToDashboardAfterLinkLost(context),
              ),
            ],
          );
        }
        if (snapshot.hasError) {
          return SarthiScreenLayout(
            title: l10n.savedPlacesAction,
            content: InlineNotice(
              key: const Key('edit-place-load-failed'),
              message: l10n.loadFailed,
            ),
            actions: [
              SarthiButton(
                key: const Key('edit-place-retry'),
                label: l10n.tryAgainAction,
                icon: Icons.replay,
                onPressed: _retry,
              ),
              back,
            ],
          );
        }
        final place = _loaded;
        if (place == null) {
          return SarthiScreenLayout(
            title: l10n.savedPlacesAction,
            content: Text(
              l10n.placeNoLongerSaved,
              key: const Key('edit-place-missing'),
              style: AppTypography.body,
            ),
            actions: [back],
          );
        }

        return SarthiScreenLayout(
          title: l10n.editPlaceTitle(placeLabel(l10n, place)),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              IllustrationPanel(artwork: _kind.artwork, decorative: true),
              const SizedBox(height: AppSpacing.section),
              Text(l10n.toolsForTraveller(name), style: AppTypography.body),
              const SizedBox(height: AppSpacing.section),
              PlaceDraftFields(
                kind: _kind,
                onKindChanged: (kind) => setState(() {
                  _kind = kind;
                  _issue = null;
                }),
                nameController: _name,
                issue: _issue,
                takenName: _takenName,
              ),
              if (_notice case final notice?) ...[
                const SizedBox(height: AppSpacing.medium),
                InlineNotice(
                  key: const Key('edit-place-notice'),
                  message: notice,
                ),
              ],
            ],
          ),
          actions: [
            SarthiButton(
              key: const Key('save-changes'),
              label: l10n.saveChangesAction,
              icon: Icons.check,
              onPressed: _saving ? null : _save,
            ),
            SarthiButton(
              key: const Key('remove-place'),
              label: l10n.removePlaceAction,
              icon: Icons.delete_outline,
              variant: SarthiButtonVariant.secondary,
              onPressed: _saving
                  ? null
                  : () => context.push(
                      AppRoutePaths.caretakerRemovePlace(place.id),
                      extra: place,
                    ),
            ),
            back,
          ],
        );
      },
    );
  }
}
