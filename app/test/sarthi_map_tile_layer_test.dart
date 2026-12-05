import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:sarthi/config/app_config.dart';
import 'package:sarthi/widgets/sarthi_map_tile_layer.dart';

void main() {
  testWidgets('backend mode loads map tiles through the configured API', (
    tester,
  ) async {
    final config = AppConfig(
      apiBaseUrl: 'http://localhost:3000',
      isProduction: false,
      mode: AppMode.development,
    );
    await tester.pumpWidget(
      Provider<AppConfig>.value(
        value: config,
        child: const Directionality(
          textDirection: TextDirection.ltr,
          child: SizedBox(
            width: 320,
            height: 320,
            child: FlutterMap(
              options: MapOptions(initialCenter: LatLng(27.7, 85.3)),
              children: [SarthiMapTileLayer(disableCaching: true)],
            ),
          ),
        ),
      ),
    );

    final layer = tester.widget<TileLayer>(find.byType(TileLayer));
    expect(
      layer.urlTemplate,
      'http://localhost:3000/api/map-tiles/{z}/{x}/{y}',
    );
    expect(layer.fallbackUrl, isNull);
    expect(layer.tileProvider.headers['User-Agent'], contains('Sarthi/'));
  });
}
