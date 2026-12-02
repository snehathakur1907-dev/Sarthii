import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:sarthi/services/secure_token_store.dart';

/// Run with `flutter run --debug -t tool/secure_storage_probe.dart` on Android.
/// This entry point is separate from the application and displays no screen.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kDebugMode) {
    throw StateError('The secure-storage probe is debug-only.');
  }

  const key = 'sarthi_phase_1c8c_storage_probe';
  const value = 'non-sensitive-temporary-check';
  final storage = FlutterSecureStorageBackend();

  // Remove a value left by an interrupted earlier probe run.
  await storage.delete(key);
  try {
    await storage.write(key, value);
    if (await storage.read(key) != value) {
      throw StateError('Secure-storage write/read check failed.');
    }
  } finally {
    await storage.delete(key);
  }
  if (await storage.read(key) != null) {
    throw StateError('Secure-storage deletion check failed.');
  }

  debugPrint('SARTHI secure-storage probe PASS: write, read, delete');
  runApp(const SizedBox.shrink());
}
