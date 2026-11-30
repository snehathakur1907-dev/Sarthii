import 'dart:async';

import 'package:sarthi/services/call_service.dart';
import 'package:sarthi/services/speech_service.dart';

/// Test stand-in for the phone's speech engine. It proves the app's logic
/// only; it is not evidence that native speech works on a phone.
class FakeSpeechService implements SpeechService {
  /// Languages with no installed voice.
  final Set<String> unavailable = {};
  bool broken = false;

  /// When set, [speak] waits for it (speech still starting).
  Completer<void>? hold;
  final spoken = <(String, String)>[];
  int stops = 0;
  void Function()? _onDone;

  @override
  set onDone(void Function()? callback) => _onDone = callback;

  /// Simulates the speech finishing on its own.
  void finish() => _onDone?.call();

  @override
  Future<SpeechResult> speak(
    String text, {
    required String languageCode,
  }) async {
    await hold?.future;
    if (broken) return SpeechResult.failed;
    if (unavailable.contains(languageCode)) {
      return SpeechResult.languageUnavailable;
    }
    spoken.add((languageCode, text));
    return SpeechResult.started;
  }

  @override
  Future<void> stop() async => stops++;
}

/// Test stand-in for the dialler; records numbers instead of opening it.
class FakeCallService implements CallService {
  final dialled = <String>[];
  CallLaunchResult result = CallLaunchResult.dialerOpened;
  Completer<void>? hold;

  @override
  Future<CallLaunchResult> openDialer(String phoneNumber) async {
    await hold?.future;
    dialled.add(phoneNumber);
    return result;
  }
}
