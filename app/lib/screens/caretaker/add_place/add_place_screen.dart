import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../constants/app_artwork.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../models/place_flow_data.dart';
import '../../../models/saved_place.dart';
import '../../../routes/app_route_names.dart';
import '../../../providers/session_state.dart';
import '../../../services/places_service.dart';
import '../../../theme/app_spacing.dart';
import '../../../utils/place_draft_validator.dart';
import '../../../widgets/illustration_panel.dart';
import '../../../widgets/place_draft_fields.dart';
import '../../../widgets/place_route_configuration_fields.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_screen_layout.dart';

/// C13 "Add a place" (Figma `1:2406`): picture and name, then C14 to
/// check before saving. Figma's "Fill sample Library" is replaced by the
/// real form (as FD27 did for registration); map location and the familiar
/// route are deferred. With [requestId] the new place answers that
/// traveller's request once it is saved.
class AddPlaceScreen extends StatefulWidget {
  const AddPlaceScreen({super.key, this.requestId});

  final String? requestId;

  @override
  State<AddPlaceScreen> createState() => _AddPlaceScreenState();
}

class _AddPlaceScreenState extends State<AddPlaceScreen> {
  final _name = TextEditingController();
  var _kind = PlaceKind.other;
  PlaceDraftIssue? _issue;
  Future<List<SavedPlace>>? _places;
  var _destination = const GeoPoint(27.717245, 85.323960);
  var _boarding = const GeoPoint(27.717600, 85.324400);
  var _exit = const GeoPoint(27.718000, 85.324900);
  var _originPoint = const GeoPoint(27.716800, 85.323500);
  var _originMode = PlaceOriginMode.savedPlace;
  String? _originPlaceId;
  var _routeType = ConfiguredRouteType.walking;
  List<SavedPlace> _allPlaces = const [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = context.read<SessionState>().caretakerScope;
    if (scope != null) {
      _places ??= _loadPlaces(scope.caretakerId, scope.traveller.id);
    }
  }

  Future<List<SavedPlace>> _loadPlaces(
    String caretakerId,
    String travellerId,
  ) async {
    final places = await context.read<PlacesService>().placesForCaretaker(
      caretakerId: caretakerId,
      travellerId: travellerId,
    );
    _allPlaces = places;
    _selectDefaultOrigin(_kind);
    return places;
  }

  void _selectDefaultOrigin(PlaceKind kind) {
    if (_originMode != PlaceOriginMode.savedPlace) return;
    final available = _allPlaces.where((place) => place.coordinates != null);
    if (available.isEmpty) {
      _originMode = PlaceOriginMode.mapPoint;
      _originPlaceId = null;
      return;
    }
    final preferred = kind == PlaceKind.home
        ? [PlaceKind.work, PlaceKind.market]
        : [PlaceKind.home];
    _originPlaceId = preferred
        .map(
          (wanted) =>
              available.where((place) => place.kind == wanted).firstOrNull,
        )
        .whereType<SavedPlace>()
        .firstOrNull
        ?.id;
    _originPlaceId ??= available.firstOrNull?.id;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _continue() {
    final draft = PlaceDraft(
      kind: _kind,
      name: _name.text,
      coordinates: _destination,
      routeConfiguration: PlaceRouteConfiguration(
        originMode: _originMode,
        originPlaceId: _originMode == PlaceOriginMode.savedPlace
            ? _originPlaceId
            : null,
        originPoint: _originMode == PlaceOriginMode.mapPoint
            ? _originPoint
            : null,
        routeType: _routeType,
        boardingPoint: _routeType == ConfiguredRouteType.walkingBus
            ? _boarding
            : null,
        exitPoint: _routeType == ConfiguredRouteType.walkingBus ? _exit : null,
      ),
    );
    final issue = PlaceDraftValidator.check(draft);
    setState(() => _issue = issue);
    if (issue != null) return;
    context.push(
      AppRoutePaths.caretakerCheckPlace,
      extra: NewPlaceCheck(draft: draft, requestId: widget.requestId),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SarthiScreenLayout(
      title: l10n.addPlaceAction,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const IllustrationPanel(artwork: AppArtwork.place, decorative: true),
          const SizedBox(height: AppSpacing.section),
          PlaceDraftFields(
            kind: _kind,
            onKindChanged: (kind) => setState(() {
              _kind = kind;
              _originPlaceId = null;
              _selectDefaultOrigin(kind);
              _issue = null;
            }),
            nameController: _name,
            issue: _issue,
            onSubmitted: (_) => _continue(),
          ),
          const SizedBox(height: AppSpacing.section),
          FutureBuilder<List<SavedPlace>>(
            future: _places,
            builder: (context, snapshot) => PlaceRouteConfigurationFields(
              savedPlaces: snapshot.data ?? const [],
              destination: _destination,
              onDestinationChanged: (value) =>
                  setState(() => _destination = value),
              originMode: _originMode,
              originPlaceId: _originPlaceId,
              onOriginModeChanged: (value) =>
                  setState(() => _originMode = value),
              onOriginChanged: (value) =>
                  setState(() => _originPlaceId = value),
              originPoint: _originPoint,
              onOriginPointChanged: (value) =>
                  setState(() => _originPoint = value),
              routeType: _routeType,
              onRouteTypeChanged: (value) => setState(() => _routeType = value),
              boardingPoint: _boarding,
              exitPoint: _exit,
              onBoardingChanged: (value) => setState(() => _boarding = value),
              onExitChanged: (value) => setState(() => _exit = value),
              configureRoute: true,
            ),
          ),
        ],
      ),
      actions: [
        SarthiButton(
          key: const Key('add-place-continue'),
          label: l10n.continueAction,
          icon: Icons.arrow_forward,
          onPressed: _continue,
        ),
        SarthiButton(
          key: const Key('add-place-cancel'),
          label: l10n.cancelAction,
          icon: Icons.close,
          variant: SarthiButtonVariant.secondary,
          onPressed: () => context.pop(),
        ),
      ],
    );
  }
}
