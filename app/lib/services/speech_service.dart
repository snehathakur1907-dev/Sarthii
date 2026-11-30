/// Outcome of asking the phone to read text aloud.
enum SpeechResult {
  /// The phone's speech engine accepted the text.
  started,

  /// The phone has no voice for this language.
  languageUnavailable,

  /// The speech engine failed or is missing.
  failed,
}

/// Reads text aloud with the phone's own speech engine (3H.2). No cloud
/// speech; nothing is spoken unless the person taps Listen.
abstract interface class SpeechService {
  /// Stops anything being spoken, then speaks [text] in [languageCode]
  /// ("en" or "ne").
  Future<SpeechResult> speak(String text, {required String languageCode});

  Future<void> stop();

  /// Called when speech finishes on its own.
  set onDone(void Function()? callback);
}
