import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:provider/provider.dart';

import '../config/app_config.dart';

/// Uses the Sarthi API for map tiles in backend-connected builds so an
/// ADB-reversed emulator does not need a separate external network route.
class SarthiMapTileLayer extends StatelessWidget {
  const SarthiMapTileLayer({super.key, this.disableCaching = false});

  final bool disableCaching;

  static const _directTiles = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const _userAgent = 'Sarthi/1.0 (helpdesk.sarthiapp@gmail.com)';

  @override
  Widget build(BuildContext context) {
    final config = context.read<AppConfig>();
    final apiRoot = config.apiBaseUrl.replaceFirst(RegExp(r'/$'), '');
    return TileLayer(
      key: const Key('sarthi-map-tiles'),
      urlTemplate: config.mode.usesBackend
          ? '$apiRoot/api/map-tiles/{z}/{x}/{y}'
          : _directTiles,
      userAgentPackageName: 'com.sarthi.sarthi',
      maxZoom: 19,
      tileProvider: NetworkTileProvider(
        headers: {'User-Agent': _userAgent},
        cachingProvider: disableCaching || !config.mode.usesBackend
            ? const DisabledMapCachingProvider()
            : null,
        silenceExceptions: true,
      ),
    );
  }
}
