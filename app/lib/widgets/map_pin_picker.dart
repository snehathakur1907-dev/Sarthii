import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/saved_place.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'sarthi_button.dart';

class MapPinPicker extends StatefulWidget {
  const MapPinPicker({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final GeoPoint value;
  final ValueChanged<GeoPoint> onChanged;

  @override
  State<MapPinPicker> createState() => _MapPinPickerState();
}

class _MapPinPickerState extends State<MapPinPicker> {
  late LatLng _centre = LatLng(widget.value.latitude, widget.value.longitude);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(widget.title, style: AppTypography.personName),
        const SizedBox(height: AppSpacing.small),
        Text(l10n.moveMapPinHint, style: AppTypography.fieldValue),
        const SizedBox(height: AppSpacing.small),
        SizedBox(
          height: 280,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Semantics(
                  label: '${widget.title}. ${l10n.moveMapPinHint}',
                  child: FlutterMap(
                    options: MapOptions(
                      initialCenter: _centre,
                      initialZoom: 16,
                      onPositionChanged: (camera, _) => _centre = camera.center,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.sarthi.sarthi',
                        tileProvider: NetworkTileProvider(
                          cachingProvider: const DisabledMapCachingProvider(),
                          silenceExceptions: true,
                        ),
                      ),
                    ],
                  ),
                ),
                const IgnorePointer(
                  child: Icon(
                    Icons.location_pin,
                    size: 56,
                    color: AppColors.brand,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.small),
        SarthiButton(
          label: l10n.placePinAction,
          icon: Icons.add_location_alt_outlined,
          variant: SarthiButtonVariant.secondary,
          onPressed: () =>
              widget.onChanged(GeoPoint(_centre.latitude, _centre.longitude)),
        ),
      ],
    );
  }
}
