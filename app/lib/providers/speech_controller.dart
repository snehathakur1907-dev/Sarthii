import 'package:flutter/foundation.dart';

import '../services/speech_service.dart';

/// Listen on every screen (3H.2): one speech at a time, started only by a
/// tap, stopped by a second tap, by leaving the screen, by changing the
/// language, or by the app going to the background (3I.2A).
class SpeechController extends ChangeNotifier {
  SpeechController(this._speech) {
    _speech.onDone = _finished;
  }

  final SpeechService _speech;
  bool _speaking = false;

  /// Bumped by [stop], so a [speak] that was still starting when speech was
  /// stopped (for example the app went to the background) does not leave
  /// the button saying "Stop" or the voice talking.
  int _generation = 0;

  bool get speaking => _speaking;

  void _finished() {
    if (!_speaking) return;
    _speaking = false;
    notifyListeners();
  }

  /// Speaks [text]; anything already being spoken stops first.
  Future<SpeechResult> speak(String text, String languageCode) async {
    final generation = _generation;
    final result = await _speech.speak(text, languageCode: languageCode);
    if (generation != _generation) {
      if (result == SpeechResult.started) await _speech.stop();
      return result;
    }
    _speaking = result == SpeechResult.started;
    notifyListeners();
    return result;
  }

  Future<void> stop() async {
    _generation++;
    await _speech.stop();
    _finished();
  }
}
