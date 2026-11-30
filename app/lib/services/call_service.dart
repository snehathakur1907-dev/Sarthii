/// Outcome of handing a number to the phone app.
enum CallLaunchResult {
  /// The phone app opened with the number. The person still decides to
  /// call; nothing says the call connected or was answered.
  dialerOpened,

  /// The phone app could not be opened.
  failed,
}

/// Opens the phone's own dialler with a number (3H.2). It never places a
/// call itself and needs no call permission.
abstract interface class CallService {
  Future<CallLaunchResult> openDialer(String phoneNumber);
}
