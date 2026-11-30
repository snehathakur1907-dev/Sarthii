import 'package:flutter/widgets.dart';

import 'app.dart';
import 'providers/app_state.dart';
import 'services/preferences_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferences = await PreferencesService.create();
  final appState = AppState(preferences: preferences)..loadPreferences();
  runApp(SarthiApp(appState: appState));
}
