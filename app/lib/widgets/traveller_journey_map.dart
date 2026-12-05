import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/live_location.dart';
import '../models/travel_route.dart';
import '../services/live_location_service.dart';
import '../theme/app_colors.dart';
import 'sarthi_map_tile_layer.dart';

/// The Traveller's own route map. Confirmed progress follows deliberate step
/// taps; the separate GPS/simulation marker follows only accepted location
/// updates, matching the Caretaker map without advancing instructions.
class TravellerJourneyMap extends StatefulWidget {
  const TravellerJourneyMap({
    super.key,
    required this.plan,
    required this.currentStep,
    required this.journeyId,
  });

  final JourneyPlan plan;
  final int currentStep;
  final String? journeyId;

  @override
  State<TravellerJourneyMap> createState() => _TravellerJourneyMapState();
}

class _TravellerJourneyMapState extends State<TravellerJourneyMap> {
  final _controller = MapController();
  StreamSubscription<LiveLocation?>? _locations;
  LiveLocation? _location;
  bool _mapReady = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _locations ??= context.read<LiveLocationService>().locations.listen((next) {
      if (!mounted || next == null) return;
      if (widget.journeyId != null && next.journeyId != widget.journeyId) {
        return;
      }
      setState(() => _location = next);
      _fitRoute();
    });
  }

  void _fitRoute() {
    if (!_mapReady || _location == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_mapReady || _location == null) return;
      final points =
          widget.plan.route.geometry
              .map((point) => LatLng(point.latitude, point.longitude))
              .toList(growable: true)
            ..add(LatLng(_location!.latitude, _location!.longitude));
      _controller.fitCamera(
        CameraFit.coordinates(
          coordinates: points,
          padding: const EdgeInsets.all(28),
          maxZoom: 17,
        ),
      );
    });
  }

  @override
  void dispose() {
    _locations?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final geometry = widget.plan.route.geometry;
    final route = geometry
        .map((point) => LatLng(point.latitude, point.longitude))
        .toList(growable: false);
    final stepPositions = widget.plan.route.steps
        .map((step) => step.position)
        .toList(growable: false);
    final stepIndices = <int>[];
    var searchFrom = 0;
    for (final position in stepPositions) {
      if (position == null || route.isEmpty) {
        stepIndices.add(searchFrom);
        continue;
      }
      var nearest = searchFrom;
      var distance = double.infinity;
      for (var index = searchFrom; index < route.length; index++) {
        final latitude = route[index].latitude - position.latitude;
        final longitude = route[index].longitude - position.longitude;
        final candidate = latitude * latitude + longitude * longitude;
        if (candidate < distance) {
          distance = candidate;
          nearest = index;
        }
      }
      searchFrom = nearest;
      stepIndices.add(nearest);
    }
    final split = route.isEmpty
        ? 0
        : stepIndices.isEmpty
        ? 0
        : stepIndices[widget.currentStep.clamp(0, stepIndices.length - 1)];
    final completed = route.isEmpty
        ? const <LatLng>[]
        : route.sublist(0, split + 1);
    final remaining = route.isEmpty ? const <LatLng>[] : route.sublist(split);
    final confirmed = route.isEmpty ? null : route[split];
    final live = _location == null
        ? null
        : LatLng(_location!.latitude, _location!.longitude);
    final initialCenter = live ?? confirmed ?? route.first;
    return SizedBox(
      key: const Key('traveller-journey-map'),
      height: 320,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: FlutterMap(
          mapController: _controller,
          options: MapOptions(
            initialCenter: initialCenter,
            initialZoom: 16,
            initialCameraFit: route.length > 1
                ? CameraFit.coordinates(
                    coordinates: route,
                    padding: const EdgeInsets.all(28),
                    maxZoom: 17,
                  )
                : null,
            onMapReady: () {
              _mapReady = true;
              _fitRoute();
            },
          ),
          children: [
            const SarthiMapTileLayer(),
            if (completed.length > 1)
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: completed,
                    strokeWidth: 6,
                    color: AppColors.brand.withValues(alpha: 0.35),
                  ),
                ],
              ),
            if (remaining.length > 1)
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: remaining,
                    strokeWidth: 6,
                    color: AppColors.brand,
                  ),
                ],
              ),
            MarkerLayer(
              markers: [
                Marker(
                  point: route.first,
                  width: 42,
                  height: 42,
                  child: const Icon(
                    Icons.trip_origin,
                    color: AppColors.textPrimary,
                    size: 34,
                  ),
                ),
                if (route.length > 1)
                  Marker(
                    point: route.last,
                    width: 42,
                    height: 42,
                    child: const Icon(
                      Icons.flag,
                      color: AppColors.listenText,
                      size: 36,
                    ),
                  ),
                if (confirmed != null)
                  Marker(
                    point: confirmed,
                    width: 46,
                    height: 46,
                    child: Semantics(
                      label: l10n.confirmedProgressMarker,
                      child: const Icon(
                        Icons.check_circle,
                        color: AppColors.info,
                        size: 40,
                      ),
                    ),
                  ),
                if (live != null)
                  Marker(
                    point: live,
                    width: 54,
                    height: 54,
                    child: Semantics(
                      label: _location?.source == LocationSource.simulation
                          ? l10n.simulationLabel
                          : l10n.liveGpsLabel,
                      child: Icon(
                        key: const Key('traveller-location-marker'),
                        _location?.source == LocationSource.simulation
                            ? Icons.smart_toy_outlined
                            : Icons.person_pin_circle,
                        color: AppColors.brand,
                        size: 50,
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
    );
  }
}
