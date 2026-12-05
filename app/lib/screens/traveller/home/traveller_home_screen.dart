import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../constants/app_artwork.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../models/saved_place.dart';
import '../../../providers/journey_state.dart';
import '../../../providers/session_state.dart';
import '../../../routes/app_route_names.dart';
import '../../../services/places_service.dart';
import '../../../services/realtime_sync_service.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_typography.dart';
import '../../../utils/place_labels.dart';
import '../../../widgets/inline_notice.dart';
import '../../../widgets/picture_card.dart';
import '../../../widgets/picture_card_grid.dart';
import '../../../widgets/profile_button.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_screen_layout.dart';
import '../../../models/user_role.dart';

/// D01 "Where are you going?" (Figma `1:627`): the signed-in traveller's
/// saved places as picture cards, plus New place. Recent trips opens Y01;
/// Settings opens an honest "not ready yet" screen until 3H. The header's
/// profile button (Figma `76:2730`) opens L01, which holds Sign out (FD32).
class TravellerHomeScreen extends StatefulWidget {
  const TravellerHomeScreen({super.key});

  @override
  State<TravellerHomeScreen> createState() => _TravellerHomeScreenState();
}

class _TravellerHomeScreenState extends State<TravellerHomeScreen> {
  Future<List<SavedPlace>>? _places;
  StreamSubscription<String>? _destinationUpdates;
  StreamSubscription<bool>? _connectionUpdates;
  Timer? _fallbackTimer;
  String? _watchedTravellerId;
  RealtimeSyncService? _realtime;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _places ??= _load();
    final travellerId = context.read<SessionState>().account?.id;
    if (travellerId != null && _watchedTravellerId != travellerId) {
      _watchedTravellerId = travellerId;
      final realtime = _realtime = context.read<RealtimeSyncService>();
      _destinationUpdates?.cancel();
      _destinationUpdates = realtime.destinationChanges.listen((changedId) {
        if (mounted && changedId == _watchedTravellerId) _retry();
      });
      _connectionUpdates?.cancel();
      _connectionUpdates = realtime.connectionChanges.listen((connected) {
        if (mounted && connected) _retry();
      });
      _fallbackTimer?.cancel();
      _fallbackTimer = Timer.periodic(const Duration(seconds: 15), (_) {
        if (mounted && !realtime.connected) _retry();
      });
      unawaited(realtime.watchDestinations(travellerId));
    }
  }

  @override
  void dispose() {
    _destinationUpdates?.cancel();
    _connectionUpdates?.cancel();
    _fallbackTimer?.cancel();
    final travellerId = _watchedTravellerId;
    if (travellerId != null) {
      unawaited(_realtime!.stopWatchingDestinations(travellerId));
    }
    super.dispose();
  }

  Future<List<SavedPlace>> _load() {
    final account = context.read<SessionState>().account;
    // The route guard only shows this screen to a signed-in traveller.
    if (account == null) return Future.value(const []);
    return context.read<PlacesService>().savedPlaces(account.id);
  }

  void _retry() {
    final places = _load();
    // Block body: an arrow would return the Future to setState.
    setState(() {
      _places = places;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final name = context.select<SessionState, String>(
      (session) => session.account?.name.trim() ?? '',
    );

    return SarthiScreenLayout(
      title: l10n.travellerHomeTitle,
      headerTrailing: ProfileButton(
        key: const Key('open-profile'),
        label: l10n.profileTitle,
        onTap: () => context.push(AppRoutePaths.travellerProfile),
      ),
      headerTrailingWidth: ProfileButton.size,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            name.isEmpty ? l10n.greetingNoName : l10n.greeting(name),
            key: const Key('traveller-greeting'),
            style: AppTypography.body,
          ),
          const SizedBox(height: AppSpacing.section),
          FutureBuilder<List<SavedPlace>>(
            future: _places,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return Semantics(
                  liveRegion: true,
                  child: Text(l10n.placesLoading, style: AppTypography.body),
                );
              }
              if (snapshot.hasError) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    InlineNotice(
                      key: const Key('places-load-failed'),
                      message: l10n.placesLoadFailed,
                    ),
                    const SizedBox(height: AppSpacing.medium),
                    SarthiButton(
                      key: const Key('places-retry'),
                      label: l10n.tryAgainAction,
                      icon: Icons.replay,
                      variant: SarthiButtonVariant.secondary,
                      onPressed: _retry,
                    ),
                  ],
                );
              }
              return _PlaceCards(places: snapshot.data ?? const []);
            },
          ),
        ],
      ),
      actions: [
        // Back to the trip in progress, first (3G.3).
        if (context.watch<JourneyState>().inProgress)
          SarthiButton(
            key: const Key('go-to-my-trip'),
            label: l10n.goToMyTripAction,
            icon: Icons.directions_walk,
            onPressed: () => context.push(AppRoutePaths.travellerJourney),
          ),
        SarthiButton(
          key: const Key('recent-trips'),
          label: l10n.recentTripsAction,
          icon: Icons.history,
          onPressed: () => context.push(AppRoutePaths.travellerTrips),
        ),
        // Practice mode: a made-up journey, clearly labelled (FD39).
        SarthiButton(
          key: const Key('practice'),
          label: l10n.practiceAction,
          icon: Icons.directions_walk,
          variant: SarthiButtonVariant.secondary,
          onPressed: () => context.push(AppRoutePaths.travellerPractice),
        ),
        SarthiButton(
          key: const Key('settings'),
          label: l10n.settingsAction,
          icon: Icons.settings_outlined,
          variant: SarthiButtonVariant.secondary,
          onPressed: () =>
              context.push(AppRoutePaths.settings(UserRole.traveller)),
        ),
      ],
    );
  }
}

class _PlaceCards extends StatelessWidget {
  const _PlaceCards({required this.places});

  final List<SavedPlace> places;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final grouped = <PlaceKind, List<SavedPlace>>{};
    for (final place in places) {
      grouped.putIfAbsent(place.kind, () => []).add(place);
    }
    final renderedGroups = <PlaceKind>{};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (places.isEmpty) ...[
          Text(
            l10n.noSavedPlaces,
            key: const Key('no-saved-places'),
            style: AppTypography.body,
          ),
          const SizedBox(height: AppSpacing.section),
        ],
        PictureCardGrid(
          cards: [
            for (final place in places)
              if (!(_groupsCategory(place.kind) &&
                      (grouped[place.kind]?.length ?? 0) > 1) ||
                  renderedGroups.add(place.kind))
                PictureCard(
                  key: ValueKey(
                    _groupsCategory(place.kind) &&
                            (grouped[place.kind]?.length ?? 0) > 1
                        ? 'place-group-${place.kind.name}'
                        : 'place-${place.id}',
                  ),
                  artwork: place.kind.artwork,
                  label:
                      _groupsCategory(place.kind) &&
                          (grouped[place.kind]?.length ?? 0) > 1
                      ? placeKindLabel(l10n, place.kind)
                      : placeLabel(l10n, place),
                  onTap: () {
                    final groupedCategory =
                        _groupsCategory(place.kind) &&
                        (grouped[place.kind]?.length ?? 0) > 1;
                    context.push(
                      groupedCategory
                          ? AppRoutePaths.travellerPlaceGroup(place.kind)
                          : AppRoutePaths.travellerDestination(place.id),
                    );
                  },
                ),
            PictureCard(
              key: const Key('new-place-card'),
              artwork: AppArtwork.place,
              label: l10n.newPlaceCard,
              onTap: () => context.push(AppRoutePaths.travellerNewPlace),
            ),
          ],
        ),
      ],
    );
  }

  static bool _groupsCategory(PlaceKind kind) => switch (kind) {
    PlaceKind.home ||
    PlaceKind.work ||
    PlaceKind.centre ||
    PlaceKind.market => true,
    PlaceKind.other => false,
  };
}
