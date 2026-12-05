import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../models/journey_snapshot.dart';
import '../../../models/live_location.dart';
import '../../../models/saved_place.dart';
import '../../../models/travel_route.dart';
import '../../../models/user_role.dart';
import '../../../providers/session_state.dart';
import '../../../routes/app_route_names.dart';
import '../../../services/journey_monitor_service.dart';
import '../../../services/live_location_service.dart';
import '../../../services/realtime_sync_service.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_typography.dart';
import '../../../utils/caretaker_navigation.dart';
import '../../../utils/journey_labels.dart';
import '../../../widgets/inline_notice.dart';
import '../../../widgets/journey_update_line.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_map_tile_layer.dart';
import '../../../widgets/sarthi_screen_layout.dart';

/// C08 "Journey progress" (Figma `1:2221`) for the chosen traveller: the
/// latest journey snapshot with each step labelled Completed, Now, Next or
/// Then (word and icon, not colour alone), when it was last updated, and a
/// notice if that is old. Check again reloads it. Figma's sample steps are
/// not used; Call is not ready until 3H.
class JourneyProgressScreen extends StatefulWidget {
  const JourneyProgressScreen({super.key});

  @override
  State<JourneyProgressScreen> createState() => _JourneyProgressScreenState();
}

class _JourneyProgressScreenState extends State<JourneyProgressScreen> {
  Future<JourneySnapshot?>? _journey;
  StreamSubscription<JourneyRealtimeUpdate>? _journeyUpdates;
  StreamSubscription<bool>? _connectionUpdates;
  Timer? _fallbackTimer;
  Timer? _terminalRefreshTimer;
  String? _watchedTravellerId;
  String? _lastJourneyId;
  RealtimeSyncService? _realtime;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _journey ??= _load();
    final travellerId = context.read<SessionState>().selectedTraveller?.id;
    if (travellerId != null && _watchedTravellerId != travellerId) {
      _watchedTravellerId = travellerId;
      final realtime = _realtime = context.read<RealtimeSyncService>();
      _journeyUpdates?.cancel();
      _journeyUpdates = realtime.journeyChanges.listen((update) {
        if (mounted && update.travellerId == _watchedTravellerId) {
          _lastJourneyId = update.journeyId ?? _lastJourneyId;
          _reload(journeyId: update.journeyId);
        }
      });
      _connectionUpdates?.cancel();
      _connectionUpdates = realtime.connectionChanges.listen((connected) {
        if (mounted && !connected) _reload(journeyId: _lastJourneyId);
      });
      _fallbackTimer?.cancel();
      _fallbackTimer = Timer.periodic(const Duration(seconds: 10), (_) {
        if (!mounted || realtime.connected) return;
        unawaited(realtime.watchJourney(travellerId));
        _reload(journeyId: _lastJourneyId);
      });
      unawaited(realtime.watchJourney(travellerId));
    }
  }

  @override
  void dispose() {
    _journeyUpdates?.cancel();
    _connectionUpdates?.cancel();
    _fallbackTimer?.cancel();
    _terminalRefreshTimer?.cancel();
    final travellerId = _watchedTravellerId;
    if (travellerId != null) {
      unawaited(_realtime!.stopWatchingJourney(travellerId));
    }
    super.dispose();
  }

  Future<JourneySnapshot?> _load({String? journeyId}) async {
    final scope = context.read<SessionState>().caretakerScope;
    if (scope == null) return null;
    final journey = await context.read<JourneyMonitorService>().currentJourney(
      caretakerId: scope.caretakerId,
      travellerId: scope.traveller.id,
      journeyId: journeyId,
    );
    if (journey?.status.isFinal == true) {
      // The exact-ID read makes the final realtime update visible even though
      // completed journeys are no longer "current". Stop pinning that ID and
      // reconcile once more so C08 does not retain an old trip indefinitely.
      _lastJourneyId = null;
      _terminalRefreshTimer?.cancel();
      _terminalRefreshTimer = Timer(const Duration(seconds: 4), () {
        if (mounted) _reload();
      });
    } else {
      _terminalRefreshTimer?.cancel();
      _terminalRefreshTimer = null;
      _lastJourneyId = journey?.id;
    }
    return journey;
  }

  void _reload({String? journeyId}) {
    final journey = _load(journeyId: journeyId)..ignore();
    setState(() {
      _journey = journey;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final name = context.select<SessionState, String>(
      (s) => s.selectedTraveller?.name ?? '',
    );
    final back = SarthiButton(
      key: const Key('journey-back'),
      label: l10n.backAction,
      icon: Icons.arrow_back,
      variant: SarthiButtonVariant.secondary,
      onPressed: () => context.canPop()
          ? context.pop()
          : context.go(AppRoutePaths.home(UserRole.caretaker)),
    );
    final call = SarthiButton(
      key: const Key('journey-call'),
      label: l10n.callTravellerAction(name),
      icon: Icons.phone_outlined,
      onPressed: () => context.push(AppRoutePaths.caretakerCall),
    );
    final checkAgain = SarthiButton(
      key: const Key('journey-check-again'),
      label: l10n.checkAgainAction,
      icon: Icons.refresh,
      variant: SarthiButtonVariant.secondary,
      onPressed: _reload,
    );

    return FutureBuilder<JourneySnapshot?>(
      future: _journey,
      builder: (context, snapshot) {
        final Widget content;
        var actions = <Widget>[call, back];
        if (snapshot.connectionState == ConnectionState.done &&
            snapshot.error is JourneyAccessDeniedException) {
          content = InlineNotice(
            key: const Key('journey-denied'),
            message: l10n.notLinkedCannotShow(name),
          );
          actions = [
            SarthiButton(
              key: const Key('journey-dashboard'),
              label: l10n.backToDashboardAction,
              icon: Icons.home_outlined,
              onPressed: () => backToDashboardAfterLinkLost(context),
            ),
          ];
        } else if (snapshot.data case final journey?) {
          // FutureBuilder retains the last successful data while a refresh is
          // waiting. Keep C08 and its MapController mounted so progress does
          // not reset the user's zoom or centre on every realtime event.
          content = _Progress(journey: journey, name: name);
          actions = [call, checkAgain, back];
        } else if (snapshot.connectionState != ConnectionState.done) {
          content = Semantics(
            liveRegion: true,
            child: Text(l10n.loadingMessage, style: AppTypography.body),
          );
        } else if (snapshot.hasError) {
          content = InlineNotice(
            key: const Key('journey-load-failed'),
            message: l10n.loadFailed,
          );
          actions = [
            SarthiButton(
              key: const Key('journey-retry'),
              label: l10n.tryAgainAction,
              icon: Icons.replay,
              onPressed: _reload,
            ),
            back,
          ];
        } else {
          content = Text(
            l10n.notOnJourney(name),
            key: const Key('journey-none'),
            style: AppTypography.body,
          );
          actions = [checkAgain, back];
        }
        return SarthiScreenLayout(
          title: l10n.journeyProgressTitle,
          content: content,
          actions: actions,
        );
      },
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.journey, required this.name});

  final JourneySnapshot journey;
  final String name;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // After arrival every step is complete.
    final current = journey.status == JourneyStatus.arrived
        ? journey.steps.length
        : journey.currentStep;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          journeyHeadline(l10n, journey, name),
          key: const Key('journey-headline'),
          style: AppTypography.personName,
        ),
        const SizedBox(height: AppSpacing.small),
        Text(
          journeyRoute(l10n, journey.fromName, journey.toName),
          key: const Key('journey-route'),
          style: AppTypography.body,
        ),
        const SizedBox(height: AppSpacing.small),
        JourneyUpdateLine(journey: journey),
        const SizedBox(height: AppSpacing.section),
        _LiveLocationPanel(name: name, journey: journey),
        const SizedBox(height: AppSpacing.small),
        Text(
          l10n.journeyConfirmedNote(name),
          key: const Key('journey-confirmed-note'),
          style: AppTypography.fieldValue,
        ),
        const SizedBox(height: AppSpacing.section),
        for (var i = 0; i < journey.steps.length; i++)
          _StepRow(
            key: ValueKey('journey-step-$i'),
            state: stepState(i, current),
            text: journey.steps[i],
          ),
      ],
    );
  }
}

class _LiveLocationPanel extends StatefulWidget {
  const _LiveLocationPanel({required this.name, required this.journey});

  final String name;
  final JourneySnapshot journey;

  @override
  State<_LiveLocationPanel> createState() => _LiveLocationPanelState();
}

class _LiveLocationPanelState extends State<_LiveLocationPanel> {
  StreamSubscription<LiveLocation?>? _subscription;
  Timer? _staleTimer;
  LiveLocation? _location;
  bool _started = false;
  late LiveLocationService _service;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final service = _service = context.read<LiveLocationService>();
    final travellerId = context.read<SessionState>().selectedTraveller?.id;
    if (travellerId == null) return;
    _subscription = service.locations.listen((location) {
      if (mounted) setState(() => _location = location);
    });
    service.watchTraveller(travellerId).ignore();
    _staleTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (mounted && _location != null) setState(() {});
    });
  }

  @override
  void dispose() {
    _staleTimer?.cancel();
    _subscription?.cancel();
    _service.stopWatching().ignore();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final status = context.watch<LiveLocationService>().status;
    final location = _location;
    final isSimulation =
        (location?.source == LocationSource.simulation) ||
        widget.journey.navigationMode == JourneyNavigationMode.simulation;
    final routePoints = widget.journey.geometry
        .map((point) => LatLng(point.latitude, point.longitude))
        .toList(growable: false);
    final actualPoint = location == null
        ? null
        : LatLng(location.latitude, location.longitude);
    GeoPoint? confirmedPosition;
    if (widget.journey.status == JourneyStatus.arrived &&
        routePoints.isNotEmpty) {
      confirmedPosition = widget.journey.geometry.last;
    } else if (widget.journey.stepPositions.isNotEmpty) {
      final currentPosition = widget.journey.currentStep.clamp(
        0,
        widget.journey.stepPositions.length - 1,
      );
      for (var index = currentPosition; index >= 0; index--) {
        if (index < widget.journey.stepPositions.length &&
            widget.journey.stepPositions[index] != null) {
          confirmedPosition = widget.journey.stepPositions[index];
          break;
        }
      }
    }
    final confirmedPoint = confirmedPosition == null
        ? (routePoints.isEmpty ? null : routePoints.first)
        : LatLng(confirmedPosition.latitude, confirmedPosition.longitude);
    LatLng? simulatedLatLng;
    if (isSimulation) {
      simulatedLatLng = actualPoint;
      if (simulatedLatLng == null &&
          widget.journey.currentStep < widget.journey.stepPositions.length) {
        final position =
            widget.journey.stepPositions[widget.journey.currentStep];
        if (position != null) {
          simulatedLatLng = LatLng(position.latitude, position.longitude);
        }
      }
    }
    var splitIndex = 0;
    var searchFrom = 0;
    final stepGeometryIndices = <int>[];
    for (final position in widget.journey.stepPositions) {
      if (position == null || routePoints.isEmpty) {
        stepGeometryIndices.add(searchFrom);
        continue;
      }
      var nearestIndex = searchFrom;
      var nearestDistance = double.infinity;
      for (var index = searchFrom; index < routePoints.length; index++) {
        final latitude = routePoints[index].latitude - position.latitude;
        final longitude = routePoints[index].longitude - position.longitude;
        final distance = latitude * latitude + longitude * longitude;
        if (distance < nearestDistance) {
          nearestDistance = distance;
          nearestIndex = index;
        }
      }
      searchFrom = nearestIndex;
      stepGeometryIndices.add(nearestIndex);
    }
    if (widget.journey.status == JourneyStatus.arrived &&
        routePoints.isNotEmpty) {
      splitIndex = routePoints.length - 1;
    } else if (stepGeometryIndices.isNotEmpty) {
      splitIndex =
          stepGeometryIndices[widget.journey.currentStep.clamp(
            0,
            stepGeometryIndices.length - 1,
          )];
    }
    final completedPoints = routePoints.isEmpty
        ? const <LatLng>[]
        : routePoints.sublist(0, splitIndex + 1);
    final remainingPoints = routePoints.isEmpty
        ? const <LatLng>[]
        : routePoints.sublist(splitIndex);
    final mapCenter =
        (isSimulation ? simulatedLatLng : actualPoint) ?? confirmedPoint;
    final statusText = switch (status) {
      TrackingStatus.starting => l10n.trackingStarting,
      TrackingStatus.active => l10n.trackingActive,
      TrackingStatus.disconnected => l10n.trackingDisconnected,
      TrackingStatus.permissionDenied ||
      TrackingStatus.gpsUnavailable ||
      TrackingStatus.unavailable => l10n.trackingUnavailable,
      TrackingStatus.off => l10n.trackingOff,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.liveLocationTitle, style: AppTypography.sectionHeading),
        const SizedBox(height: AppSpacing.small),
        Text(
          isSimulation ? l10n.simulationLabel : l10n.liveGpsLabel,
          key: const Key('journey-location-mode'),
          style: AppTypography.personName,
        ),
        if (isSimulation) ...[
          const SizedBox(height: AppSpacing.small),
          InlineNotice(message: l10n.simulationNotice),
        ],
        const SizedBox(height: AppSpacing.small),
        MergeSemantics(
          child: Row(
            children: [
              const Icon(Icons.location_on_outlined, color: AppColors.brand),
              const SizedBox(width: AppSpacing.small),
              Expanded(
                child: Text(statusText, style: AppTypography.fieldValue),
              ),
            ],
          ),
        ),
        if (location == null) ...[
          const SizedBox(height: AppSpacing.small),
          InlineNotice(message: l10n.noLiveLocation),
        ] else ...[
          const SizedBox(height: AppSpacing.small),
          Text(
            l10n.liveLocationUpdated(
              TimeOfDay.fromDateTime(location.receivedAt.toLocal())
                  .format(context),
            ),
            style: AppTypography.fieldValue,
          ),
          if (location.isStale(DateTime.now())) ...[
            const SizedBox(height: AppSpacing.small),
            InlineNotice(message: l10n.liveLocationStale),
          ],
        ],
        if (mapCenter != null) ...[
          const SizedBox(height: AppSpacing.small),
          Text(
            l10n.routeProgressLegend,
            key: const Key('route-progress-legend'),
            style: AppTypography.fieldValue,
          ),
          const SizedBox(height: AppSpacing.small),
          SizedBox(
            height: 320,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: FlutterMap(
                options: MapOptions(
                  initialCenter: mapCenter,
                  initialZoom: 16,
                  initialCameraFit: routePoints.length > 1
                      ? CameraFit.coordinates(
                          coordinates: [...routePoints, ?actualPoint],
                          padding: const EdgeInsets.all(28),
                          maxZoom: 17,
                        )
                      : null,
                ),
                children: [
                  const SarthiMapTileLayer(),
                  if (completedPoints.length > 1)
                    PolylineLayer(
                      key: const Key('completed-route-layer'),
                      polylines: [
                        Polyline(
                          points: completedPoints,
                          strokeWidth: 6,
                          color: AppColors.brand.withValues(alpha: 0.35),
                        ),
                      ],
                    ),
                  if (remainingPoints.length > 1)
                    PolylineLayer(
                      key: const Key('remaining-route-layer'),
                      polylines: [
                        Polyline(
                          points: remainingPoints,
                          strokeWidth: 6,
                          color: AppColors.brand,
                        ),
                      ],
                    ),
                  MarkerLayer(
                    markers: [
                      if (routePoints.isNotEmpty)
                        Marker(
                          point: routePoints.first,
                          width: 44,
                          height: 44,
                          child: const Icon(
                            Icons.trip_origin,
                            color: AppColors.textPrimary,
                            size: 36,
                          ),
                        ),
                      if (routePoints.length > 1)
                        Marker(
                          point: routePoints.last,
                          width: 44,
                          height: 44,
                          child: const Icon(
                            Icons.flag,
                            color: AppColors.listenText,
                            size: 38,
                          ),
                        ),
                      if (confirmedPoint != null)
                        Marker(
                          point: confirmedPoint,
                          width: 48,
                          height: 48,
                          child: Semantics(
                            label: l10n.confirmedProgressMarker,
                            child: const Icon(
                              key: Key('confirmed-progress-marker'),
                              Icons.check_circle,
                              color: AppColors.info,
                              size: 42,
                            ),
                          ),
                        ),
                      if (!isSimulation && actualPoint != null)
                        Marker(
                          point: actualPoint,
                          width: 56,
                          height: 56,
                          child: Semantics(
                            label: l10n.mapMarkerLabel(widget.name),
                            child: const Icon(
                              key: Key('live-gps-marker'),
                              Icons.person_pin_circle,
                              color: AppColors.brand,
                              size: 52,
                            ),
                          ),
                        ),
                      if (isSimulation && simulatedLatLng != null)
                        Marker(
                          point: simulatedLatLng,
                          width: 56,
                          height: 56,
                          child: Semantics(
                            label: l10n.simulationLabel,
                            child: const Icon(
                              key: Key('simulation-marker'),
                              Icons.smart_toy_outlined,
                              color: AppColors.textPrimary,
                              size: 52,
                            ),
                          ),
                        ),
                    ],
                  ),
                  RichAttributionWidget(
                    attributions: [
                      TextSourceAttribution(
                        l10n.openStreetMapAttribution,
                        onTap: () => launchUrl(
                          Uri.parse('https://www.openstreetmap.org/copyright'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({super.key, required this.state, required this.text});

  final JourneyStepState state;
  final String text;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (icon, label) = switch (state) {
      JourneyStepState.done => (Icons.check_circle_outline, l10n.stepDone),
      JourneyStepState.now => (Icons.arrow_circle_right, l10n.stepNow),
      JourneyStepState.next => (Icons.radio_button_unchecked, l10n.stepNext),
      JourneyStepState.later => (Icons.more_horiz, l10n.stepLater),
    };
    final isNow = state == JourneyStepState.now;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.medium),
      child: MergeSemantics(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppColors.brand, size: 28),
            const SizedBox(width: AppSpacing.small),
            Expanded(
              child: Text(
                l10n.stepLine(label, text),
                // The current step is bold as well as labelled "Now".
                style: isNow ? AppTypography.personName : AppTypography.body,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
