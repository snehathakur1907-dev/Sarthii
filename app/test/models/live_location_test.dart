import 'package:flutter_test/flutter_test.dart';
import 'package:sarthi/models/live_location.dart';

void main() {
  test('live location becomes stale after thirty seconds', () {
    final receivedAt = DateTime.utc(2026, 11, 29, 10);
    final location = LiveLocation(
      journeyId: '1',
      latitude: 27.7172,
      longitude: 85.324,
      accuracyMetres: 8,
      observedAt: receivedAt,
      receivedAt: receivedAt,
    );

    expect(
      location.isStale(receivedAt.add(const Duration(seconds: 30))),
      isFalse,
    );
    expect(
      location.isStale(receivedAt.add(const Duration(seconds: 31))),
      isTrue,
    );
  });
}
