import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../models/saved_place.dart';
import '../../../models/user_role.dart';
import '../../../providers/session_state.dart';
import '../../../routes/app_route_names.dart';
import '../../../services/places_service.dart';
import '../../../services/realtime_sync_service.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_typography.dart';
import '../../../utils/place_labels.dart';
import '../../../utils/route_format.dart';
import '../../../widgets/inline_notice.dart';
import '../../../widgets/menu_row.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_screen_layout.dart';

/// One calm intermediate choice when a category contains several physical
/// destinations, for example two markets or two workplaces.
class PlaceGroupScreen extends StatefulWidget {
  const PlaceGroupScreen({super.key, required this.kind});

  final PlaceKind kind;

  @override
  State<PlaceGroupScreen> createState() => _PlaceGroupScreenState();
}

class _PlaceGroupScreenState extends State<PlaceGroupScreen> {
  Future<List<SavedPlace>>? _places;
  StreamSubscription<String>? _destinationUpdates;
  StreamSubscription<bool>? _connectionUpdates;
  Timer? _fallbackTimer;
  String? _travellerId;
  RealtimeSyncService? _realtime;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _places ??= _load();
    final travellerId = context.read<SessionState>().account?.id;
    if (travellerId == null || travellerId == _travellerId) return;
    _travellerId = travellerId;
    final realtime = _realtime = context.read<RealtimeSyncService>();
    _destinationUpdates?.cancel();
    _destinationUpdates = realtime.destinationChanges.listen((changedId) {
      if (mounted && changedId == _travellerId) _reload();
    });
    _connectionUpdates?.cancel();
    _connectionUpdates = realtime.connectionChanges.listen((connected) {
      if (mounted && connected) _reload();
    });
    _fallbackTimer?.cancel();
    _fallbackTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted && !realtime.connected) _reload();
    });
    unawaited(realtime.watchDestinations(travellerId));
  }

  Future<List<SavedPlace>> _load() async {
    final travellerId = context.read<SessionState>().account?.id;
    if (travellerId == null) return const [];
    final all = await context.read<PlacesService>().savedPlaces(travellerId);
    return all.where((place) => place.kind == widget.kind).toList();
  }

  void _reload() {
    final places = _load()..ignore();
    setState(() => _places = places);
  }

  @override
  void dispose() {
    _destinationUpdates?.cancel();
    _connectionUpdates?.cancel();
    _fallbackTimer?.cancel();
    final travellerId = _travellerId;
    if (travellerId != null) {
      unawaited(_realtime?.stopWatchingDestinations(travellerId));
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final category = placeKindLabel(l10n, widget.kind);
    return FutureBuilder<List<SavedPlace>>(
      future: _places,
      builder: (context, snapshot) {
        Widget content;
        if (snapshot.connectionState != ConnectionState.done) {
          content = Text(l10n.placesLoading, style: AppTypography.body);
        } else if (snapshot.hasError) {
          content = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InlineNotice(message: l10n.placesLoadFailed),
              const SizedBox(height: AppSpacing.medium),
              SarthiButton(
                key: const Key('place-group-retry'),
                label: l10n.tryAgainAction,
                icon: Icons.replay,
                variant: SarthiButtonVariant.secondary,
                onPressed: _reload,
              ),
            ],
          );
        } else {
          final places = snapshot.data ?? const <SavedPlace>[];
          content = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.choosePlaceInCategory(category),
                style: AppTypography.body,
              ),
              const SizedBox(height: AppSpacing.section),
              for (final (index, place) in places.indexed) ...[
                MenuRow(
                  key: ValueKey('group-place-${place.id}'),
                  icon: placeIcon(place.kind),
                  label: place.name?.trim().isNotEmpty == true
                      ? place.name!.trim()
                      : l10n.numberedPlaceLabel(
                          category,
                          routeNumber(
                            Localizations.localeOf(context).toString(),
                            index + 1,
                          ),
                        ),
                  detail: category,
                  onTap: () => context.push(
                    AppRoutePaths.travellerDestination(place.id),
                  ),
                ),
                const SizedBox(height: AppSpacing.medium),
              ],
            ],
          );
        }
        return SarthiScreenLayout(
          title: l10n.chooseSavedPlaceTitle,
          content: content,
          actions: [
            SarthiButton(
              key: const Key('place-group-back'),
              label: l10n.backAction,
              icon: Icons.arrow_back,
              variant: SarthiButtonVariant.secondary,
              onPressed: () => context.canPop()
                  ? context.pop()
                  : context.go(AppRoutePaths.home(UserRole.traveller)),
            ),
          ],
        );
      },
    );
  }
}
