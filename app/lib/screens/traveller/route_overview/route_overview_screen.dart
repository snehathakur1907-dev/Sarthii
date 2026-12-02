import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../models/travel_route.dart';
import '../../../models/saved_place.dart';
import '../../../models/linked_caretaker.dart';
import '../../../providers/app_state.dart';
import '../../../providers/journey_state.dart';
import '../../../providers/session_state.dart';
import '../../../services/caretaker_link_service.dart';
import '../../../services/live_location_service.dart';
import '../../../services/route_service.dart';
import '../../../routes/app_route_names.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_typography.dart';
import '../../../utils/place_labels.dart';
import '../../../utils/route_format.dart';
import '../../../widgets/inline_notice.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_screen_layout.dart';
import '../../../widgets/status_message_layout.dart';
import '../route_choice/route_choice_screen.dart';

/// J02 "Your trip to `place`" (Figma `1:839`; R01 `1:3679` and R05
/// `1:3810` use the same content): the route's figures and numbered steps,
/// then Start trip and Change route. A route that is not complete cannot be
/// started and says why (conflict C5).
class RouteOverviewScreen extends StatefulWidget {
  const RouteOverviewScreen({
    super.key,
    required this.placeId,
    required this.routeId,
  });

  final String placeId;
  final String routeId;

  @override
  State<RouteOverviewScreen> createState() => _RouteOverviewScreenState();
}

class _RouteOverviewScreenState extends State<RouteOverviewScreen> {
  Future<PlaceRoutes?>? _data;
  var _navigationMode = JourneyNavigationMode.realGps;
  var _starting = false;
  String? _startError;

  Future<void> _start(
    SavedPlace place,
    TravelRoute chosen,
    AppLocalizations l10n,
  ) async {
    if (_starting) return;
    setState(() {
      _starting = true;
      _startError = null;
    });
    final liveLocations = context.read<LiveLocationService>();
    final routes = context.read<RouteService>();
    var route = chosen;
    try {
      if (_navigationMode == JourneyNavigationMode.simulation &&
          chosen.originMode == PlaceOriginMode.travellerCurrent) {
        if (mounted) {
          setState(() => _startError = l10n.currentLocationNeedsRealGps);
        }
        return;
      }
      if (_navigationMode == JourneyNavigationMode.realGps &&
          chosen.originMode == PlaceOriginMode.travellerCurrent) {
        final position = await liveLocations.currentPosition();
        if (position == null) {
          if (mounted) setState(() => _startError = l10n.trackingUnavailable);
          return;
        }
        route = await routes.resolveCurrentOrigin(
          routeId: chosen.id,
          placeId: place.id,
          position: position,
        );
      }
      if (!mounted) return;
      final started = context.read<JourneyState>().start(
        JourneyPlan(
          place: place,
          route: route,
          destinationName: placeLabel(l10n, place),
          navigationMode: _navigationMode,
        ),
      );
      if (started && mounted) {
        context.push(AppRoutePaths.travellerJourney);
      }
    } on RoutesUnavailableException {
      if (mounted) setState(() => _startError = l10n.loadFailed);
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  @override
  void didUpdateWidget(covariant RouteOverviewScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.placeId != widget.placeId ||
        oldWidget.routeId != widget.routeId) {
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

  void _changeRoute() => context.canPop()
      ? context.pop()
      : context.go(AppRoutePaths.travellerDestination(widget.placeId));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final change = SarthiButton(
      key: const Key('change-route'),
      label: l10n.changeRouteAction,
      icon: Icons.alt_route,
      variant: SarthiButtonVariant.secondary,
      onPressed: _changeRoute,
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
            actions: [change],
          );
        }
        if (snapshot.hasError) {
          return StatusMessageLayout(
            title: l10n.chooseRouteTitle,
            message: l10n.loadFailed,
            actions: [
              SarthiButton(
                key: const Key('route-retry'),
                label: l10n.tryAgainAction,
                icon: Icons.replay,
                onPressed: _retry,
              ),
              change,
            ],
          );
        }
        final data = snapshot.data;
        TravelRoute? route;
        for (final candidate in data?.routes ?? const <TravelRoute>[]) {
          if (candidate.id == widget.routeId) route = candidate;
        }
        if (data == null || route == null) {
          return StatusMessageLayout(
            key: const Key('route-missing'),
            title: l10n.chooseRouteTitle,
            message: data == null ? l10n.placeNotFound : l10n.routeNotFound,
            actions: [change],
          );
        }
        final chosen = route;
        final place = data.place;
        return SarthiScreenLayout(
          title: l10n.routeOverviewTitle(placeLabel(l10n, place)),
          listenText: [
            l10n.routeOverviewTitle(placeLabel(l10n, place)),
            for (final (index, step) in chosen.steps.indexed)
              l10n.routeStepLine(
                routeNumber(locale, index + 1),
                step.instruction,
              ),
          ].join('. '),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                routeButtonLabel(l10n, locale, chosen),
                style: AppTypography.personName,
              ),
              const SizedBox(height: AppSpacing.small),
              Text(
                routeSummary(l10n, locale, chosen),
                key: const Key('route-summary'),
                style: AppTypography.body,
              ),
              if (chosen.isPractice) ...[
                const SizedBox(height: AppSpacing.medium),
                InlineNotice(
                  key: const Key('practice-route'),
                  message: l10n.practiceRouteNotice,
                ),
              ],
              const SizedBox(height: AppSpacing.section),
              for (final (index, step) in chosen.steps.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.small),
                  child: Text(
                    l10n.routeStepLine(
                      routeNumber(locale, index + 1),
                      step.instruction,
                    ),
                    key: ValueKey('route-step-$index'),
                    style: AppTypography.body,
                  ),
                ),
              const SizedBox(height: AppSpacing.section),
              Text(l10n.chooseNavigationMode, style: AppTypography.personName),
              RadioListTile<JourneyNavigationMode>(
                value: JourneyNavigationMode.realGps,
                groupValue: _navigationMode,
                title: Text(l10n.realGpsMode),
                onChanged: (value) => setState(() => _navigationMode = value!),
              ),
              if (chosen.originMode == PlaceOriginMode.travellerCurrent)
                InlineNotice(message: l10n.currentLocationNeedsRealGps),
              RadioListTile<JourneyNavigationMode>(
                value: JourneyNavigationMode.simulation,
                groupValue: _navigationMode,
                title: Text(l10n.simulationMode),
                subtitle: Text(l10n.simulationNotice),
                onChanged: chosen.originMode == PlaceOriginMode.travellerCurrent
                    ? null
                    : (value) => setState(() => _navigationMode = value!),
              ),
              if (!context.watch<JourneyState>().inProgress) ...[
                const SizedBox(height: AppSpacing.medium),
                const _SharingBeforeStart(),
              ],
              if (context.watch<JourneyState>().inProgress) ...[
                const SizedBox(height: AppSpacing.medium),
                InlineNotice(
                  key: const Key('trip-in-progress'),
                  message: l10n.tripInProgressNotice,
                ),
              ],
              if (!chosen.isComplete) ...[
                const SizedBox(height: AppSpacing.medium),
                InlineNotice(
                  key: const Key('route-incomplete'),
                  message: l10n.routeIncompleteNotice,
                ),
              ],
              if (_startError != null) ...[
                const SizedBox(height: AppSpacing.medium),
                InlineNotice(message: _startError!),
              ],
            ],
          ),
          actions: [
            if (context.watch<JourneyState>().inProgress)
              SarthiButton(
                key: const Key('go-to-my-trip'),
                label: l10n.goToMyTripAction,
                icon: Icons.directions_walk,
                onPressed: () => context.push(AppRoutePaths.travellerJourney),
              )
            else
              SarthiButton(
                key: const Key('start-trip'),
                label: l10n.startTripAction,
                icon: Icons.play_arrow,
                // Only a complete route can be started.
                onPressed: chosen.isComplete && !_starting
                    ? () => _start(place, chosen, l10n)
                    : null,
              ),
            change,
          ],
        );
      },
    );
  }
}

/// Journey sharing as it will be when the trip starts (FD40): on for linked
/// caretakers, or nothing shared when none is linked.
/// What the traveller's caretakers will see on this trip, from the saved
/// sharing setting (3H.3): on, off, or nothing because no one is linked.
/// It can be changed here before starting; nothing is turned on silently.
class _SharingBeforeStart extends StatefulWidget {
  const _SharingBeforeStart();

  @override
  State<_SharingBeforeStart> createState() => _SharingBeforeStartState();
}

class _SharingBeforeStartState extends State<_SharingBeforeStart> {
  Future<List<LinkedCaretaker>>? _links;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _links ??= context.read<CaretakerLinkService>().linkedCaretakers(
      context.read<SessionState>().account?.id ?? '',
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final travellerId = context.select<SessionState, String>(
      (s) => s.account?.id ?? '',
    );
    final sharing = context.watch<AppState>().journeySharingDefault(
      travellerId,
    );
    return FutureBuilder<List<LinkedCaretaker>>(
      future: _links,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const SizedBox.shrink();
        }
        final linked = snapshot.data?.isNotEmpty ?? false;
        if (!linked) {
          return InlineNotice(
            key: const Key('sharing-before-start'),
            message: l10n.sharingNoCaretaker,
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InlineNotice(
              key: const Key('sharing-before-start'),
              message: sharing
                  ? l10n.sharingBeforeStartOn
                  : l10n.sharingBeforeStartOff,
            ),
            const SizedBox(height: AppSpacing.medium),
            SarthiButton(
              key: const Key('sharing-before-start-settings'),
              label: l10n.sharingSettingsAction,
              icon: Icons.visibility_outlined,
              variant: SarthiButtonVariant.secondary,
              onPressed: () =>
                  context.push(AppRoutePaths.travellerSharingSettings),
            ),
          ],
        );
      },
    );
  }
}
