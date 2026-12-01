import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_sarthi.dart';

/// Component tests measure real glyph widths, so they load the bundled fonts.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  setUpAll(loadSarthiFonts);
  await testMain();
}
