import 'package:flutter/widgets.dart';

import '../providers/speech_controller.dart';

/// Stops Listen when the screen changes, so old speech never continues
/// over a new screen (3H.2).
class SpeechRouteObserver extends NavigatorObserver {
  SpeechRouteObserver(this._speech);

  final SpeechController _speech;

  void _stop() {
    if (_speech.speaking) _speech.stop();
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => _stop();

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => _stop();

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      _stop();

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _stop();
}
