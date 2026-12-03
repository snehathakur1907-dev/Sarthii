import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/saved_place.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import '../utils/place_labels.dart';
import 'map_pin_picker.dart';

class PlaceRouteConfigurationFields extends StatelessWidget {
  const PlaceRouteConfigurationFields({
    super.key,
    required this.savedPlaces,
    required this.destination,
    required this.onDestinationChanged,
    required this.originMode,
    required this.originPlaceId,
    required this.onOriginModeChanged,
    required this.onOriginChanged,
    required this.originPoint,
    required this.onOriginPointChanged,
    required this.routeType,
    required this.onRouteTypeChanged,
    required this.boardingPoint,
    required this.exitPoint,
    required this.onBoardingChanged,
    required this.onExitChanged,
    this.configureRoute = true,
  });

  final List<SavedPlace> savedPlaces;
  final GeoPoint destination;
  final ValueChanged<GeoPoint> onDestinationChanged;
  final PlaceOriginMode originMode;
  final String? originPlaceId;
  final ValueChanged<PlaceOriginMode> onOriginModeChanged;
  final ValueChanged<String?> onOriginChanged;
  final GeoPoint originPoint;
  final ValueChanged<GeoPoint> onOriginPointChanged;
  final ConfiguredRouteType routeType;
  final ValueChanged<ConfiguredRouteType> onRouteTypeChanged;
  final GeoPoint boardingPoint;
  final GeoPoint exitPoint;
  final ValueChanged<GeoPoint> onBoardingChanged;
  final ValueChanged<GeoPoint> onExitChanged;
  final bool configureRoute;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final origins = savedPlaces
        .where((place) => place.coordinates != null)
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<String>(
          key: const Key('destination-place-dropdown'),
          decoration: InputDecoration(labelText: l10n.destinationLocationTitle),
          isExpanded: true,
          items: [
            for (final place in origins)
              DropdownMenuItem(
                value: place.id,
                child: Text(placeLabel(l10n, place)),
              ),
          ],
          onChanged: (id) {
            final place = origins.where((item) => item.id == id).firstOrNull;
            if (place?.coordinates case final point?) {
              onDestinationChanged(point);
            }
          },
        ),
        const SizedBox(height: AppSpacing.medium),
        MapPinPicker(
          title: l10n.destinationLocationTitle,
          value: destination,
          onChanged: onDestinationChanged,
        ),
        if (configureRoute) ...[
          const SizedBox(height: AppSpacing.section),
          Text(l10n.startingPointTitle, style: AppTypography.personName),
          RadioListTile<PlaceOriginMode>(
            value: PlaceOriginMode.savedPlace,
            groupValue: originMode,
            title: Text(l10n.savedStartingPoint),
            onChanged: (value) => onOriginModeChanged(value!),
          ),
          RadioListTile<PlaceOriginMode>(
            value: PlaceOriginMode.travellerCurrent,
            groupValue: originMode,
            title: Text(l10n.travellerCurrentLocation),
            subtitle: Text(l10n.currentLocationExplain),
            onChanged: (value) => onOriginModeChanged(value!),
          ),
          RadioListTile<PlaceOriginMode>(
            value: PlaceOriginMode.mapPoint,
            groupValue: originMode,
            title: Text(l10n.mapStartingPoint),
            onChanged: (value) => onOriginModeChanged(value!),
          ),
          if (originMode == PlaceOriginMode.savedPlace)
            DropdownButtonFormField<String>(
              key: const Key('origin-place-dropdown'),
              initialValue: origins.any((place) => place.id == originPlaceId)
                  ? originPlaceId
                  : null,
              decoration: InputDecoration(labelText: l10n.savedStartingPoint),
              isExpanded: true,
              items: [
                for (final place in origins)
                  DropdownMenuItem(
                    value: place.id,
                    child: Text(placeLabel(l10n, place)),
                  ),
              ],
              onChanged: onOriginChanged,
            ),
          if (originMode == PlaceOriginMode.mapPoint) ...[
            const SizedBox(height: AppSpacing.medium),
            MapPinPicker(
              title: l10n.startingPointTitle,
              value: originPoint,
              onChanged: onOriginPointChanged,
            ),
          ],
          const SizedBox(height: AppSpacing.section),
          Text(l10n.routeTypeTitle, style: AppTypography.personName),
          DropdownButtonFormField<ConfiguredRouteType>(
            key: const Key('route-type-dropdown'),
            initialValue: routeType,
            isExpanded: true,
            items: [
              DropdownMenuItem(
                value: ConfiguredRouteType.walking,
                child: Text(l10n.routeKindWalking),
              ),
              DropdownMenuItem(
                value: ConfiguredRouteType.walkingBus,
                child: Text(l10n.routeKindWalkingBus),
              ),
            ],
            onChanged: (value) => onRouteTypeChanged(value!),
          ),
          if (routeType == ConfiguredRouteType.walkingBus) ...[
            const SizedBox(height: AppSpacing.section),
            MapPinPicker(
              title: l10n.boardingPointTitle,
              value: boardingPoint,
              onChanged: onBoardingChanged,
            ),
            const SizedBox(height: AppSpacing.section),
            MapPinPicker(
              title: l10n.exitPointTitle,
              value: exitPoint,
              onChanged: onExitChanged,
            ),
          ],
        ],
      ],
    );
  }
}
