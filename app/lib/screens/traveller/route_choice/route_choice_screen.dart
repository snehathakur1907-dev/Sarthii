import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../constants/app_artwork.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../models/saved_place.dart';
import '../../../models/travel_route.dart';
import '../../../models/user_role.dart';
import '../../../providers/session_state.dart';
import '../../../routes/app_route_names.dart';
import '../../../services/places_service.dart';
import '../../../services/route_service.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_typography.dart';
import '../../../utils/place_labels.dart';
import '../../../utils/route_format.dart';
import '../../../widgets/inline_notice.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_screen_layout.dart';
import '../../../widgets/status_message_layout.dart';

/// Loads one of the signed-in traveller's saved places and the routes to it.
typedef PlaceRoutes = ({SavedPlace place, List<TravelRoute> routes});

/// Null when [placeId] is not one of this traveller's saved places.
Future<PlaceRoutes?> loadPlaceRoutes(BuildContext context, String placeId) {
  final account = context.read<SessionState>().account;
  final places = context.read<PlacesService>();
  final routes = context.read<RouteService>();
  if (account == null) return Future.value();
  return () async {
    SavedPlace? place;
    for (final candidate in await places.savedPlaces(account.id)) {
      if (candidate.id == placeId) place = candidate;
    }
    if (place == null) return null;
    final found = await routes.routesTo(
      travellerId: account.id,
      placeId: place.id,
    );
    // Practice routes belong to practice mode only, never to a saved place.
    return (place: place, routes: [...found.where((r) => !r.isPractice)]);
  }();
}

/// J01 "Choose your route" (Figma `1:799`) for one of the traveller's saved
/// places: one button per route ("Easiest · 35 min") with the figures the
/// route data supplies underneath. A route that is not complete says so and
/// cannot be started from J02. With no route it says none is ready.
class RouteChoiceScreen extends StatefulWidget {
  const RouteChoiceScreen({super.key, required this.placeId});

  final String placeId;

  @override
  State<RouteChoiceScreen> createState() => _RouteChoiceScreenState();
}

class _RouteChoiceScreenState extends State<RouteChoiceScreen> {
  Future<PlaceRoutes?>? _data;

  @override
  void didUpdateWidget(covariant RouteChoiceScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.placeId != widget.placeId) {
      _data = loadPlaceRoutes(context, widget.placeId)..ignore();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _data ??= loadPlaceRoutes(context, widget.placeId);
  }

  void _retry() {
    final data = loadPlaceRoutes(context, widget.placeId)..ignore();
    setState(() {
      _data = data;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final back = SarthiButton(
      key: const Key('destination-back'),
      label: l10n.backAction,
      icon: Icons.arrow_back,
      variant: SarthiButtonVariant.secondary,
      onPressed: () => context.canPop()
          ? context.pop()
          : context.go(AppRoutePaths.home(UserRole.traveller)),
    );

    return FutureBuilder<PlaceRoutes?>(
      future: _data,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return SarthiScreenLayout(
            title: l10n.chooseRouteTitle,
            content: Semantics(
              liveRegion: true,
              child: Text(l10n.loadingMessage, style: AppTypography.body),
            ),
            actions: [back],
          );
        }
        if (snapshot.hasError) {
          return StatusMessageLayout(
            key: const Key('routes-load-failed'),
            title: l10n.chooseRouteTitle,
            message: l10n.loadFailed,
            actions: [
              SarthiButton(
                key: const Key('routes-retry'),
                label: l10n.tryAgainAction,
                icon: Icons.replay,
                onPressed: _retry,
              ),
              back,
            ],
          );
        }
        final data = snapshot.data;
        if (data == null) {
          return StatusMessageLayout(
            title: l10n.placeNotFoundTitle,
            artwork: AppArtwork.help,
            message: l10n.placeNotFound,
            actions: [back],
          );
        }
        final label = placeLabel(l10n, data.place);
        if (data.routes.isEmpty) {
          return StatusMessageLayout(
            key: const Key('no-routes'),
            title: l10n.goingToTitle(label),
            artwork: data.place.kind.artwork,
            message: l10n.noRoutes(label),
            actions: [back],
          );
        }
        return SarthiScreenLayout(
          title: l10n.chooseRouteTitle,
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.goingToTitle(label), style: AppTypography.body),
              if (data.routes.any((r) => r.isPractice)) ...[
                const SizedBox(height: AppSpacing.medium),
                InlineNotice(
                  key: const Key('practice-route'),
                  message: l10n.practiceRouteNotice,
                ),
              ],
              for (final (index, route) in data.routes.indexed) ...[
                const SizedBox(height: AppSpacing.buttonGap),
                SarthiButton(
                  key: ValueKey('route-${route.id}'),
                  label: routeButtonLabel(l10n, locale, route),
                  detail: routeSummary(l10n, locale, route),
                  icon: route.isComplete
                      ? Icons.directions_bus
                      : Icons.report_outlined,
                  // Figma marks the first (recommended) route in blue.
                  variant: index == 0
                      ? SarthiButtonVariant.route
                      : SarthiButtonVariant.secondary,
                  onPressed: () => context.push(
                    AppRoutePaths.travellerRoute(data.place.id, route.id),
                  ),
                ),
              ],
            ],
          ),
          actions: [back],
        );
      },
    );
  }
}
