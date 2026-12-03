import 'package:flutter_tts/flutter_tts.dart';
import 'package:flutter/foundation.dart';

import 'speech_service.dart';

/// [SpeechService] using the phone's text-to-speech engine through
/// flutter_tts (on-device; no cloud API). Whether a Nepali or English voice
/// exists depends on the phone, so it is checked before speaking.
class FlutterTtsSpeechService implements SpeechService {
  FlutterTtsSpeechService([FlutterTts? tts]) : _tts = tts ?? FlutterTts() {
    _tts.setCompletionHandler(() => _onDone?.call());
    _tts.setCancelHandler(() => _onDone?.call());
    _tts.setErrorHandler((_) => _onDone?.call());
  }

  final FlutterTts _tts;
  void Function()? _onDone;

  /// The speech engine's locale for each app language.
  static const _locales = {'en': 'en-US', 'ne': 'ne-NP'};

  @override
  set onDone(void Function()? callback) => _onDone = callback;

  @override
  Future<SpeechResult> speak(
    String text, {
    required String languageCode,
  }) async {
    try {
      await _tts.stop();
      final locale = _locales[languageCode] ?? languageCode;
      final available = await _tts.isLanguageAvailable(locale);
      if (available != true) return SpeechResult.languageUnavailable;
      // Android distinguishes an installed voice from one that needs a
      // network download. Navigation speech must keep working offline and
      // must not claim support for a cloud-only voice.
      if (defaultTargetPlatform == TargetPlatform.android &&
          await _tts.isLanguageInstalled(locale) != true) {
        return SpeechResult.languageUnavailable;
      }
      await _tts.setLanguage(locale);
      // Slightly slower than normal, for clearer listening.
      await _tts.setSpeechRate(0.45);
      final started = await _tts.speak(text);
      return started == 1 ? SpeechResult.started : SpeechResult.failed;
    } on Exception {
      return SpeechResult.failed;
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _tts.stop();
    } on Exception {
      // Nothing to stop.
    }
  }
}
