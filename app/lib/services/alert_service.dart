import '../models/caretaker_alert.dart';

/// Thrown when a caretaker asks about a traveller not linked to them.
class AlertsAccessDeniedException implements Exception {
  const AlertsAccessDeniedException();
}

/// Thrown when alerts cannot be loaded.
class AlertsUnavailableException implements Exception {
  const AlertsUnavailableException();
}

sealed class AlertAckResult {
  const AlertAckResult();
}

/// The service recorded that the caretaker saw the alert.
final class AlertAcknowledged extends AlertAckResult {
  const AlertAcknowledged(this.alert);

  final CaretakerAlert alert;
}

final class AlertAlreadyAcknowledged extends AlertAckResult {
  const AlertAlreadyAcknowledged();
}

final class AlertNotFound extends AlertAckResult {
  const AlertNotFound();
}

/// The traveller is not linked to this caretaker; nothing changed.
final class AlertAckDenied extends AlertAckResult {
  const AlertAckDenied();
}

final class AlertAckUnavailable extends AlertAckResult {
  const AlertAckUnavailable();
}

/// Alerts about a linked traveller (C09/C10). Alerts are raised by the
/// traveller's app (HELP in 3H, late alerts in 3G); the caretaker can only
/// read them and mark them as seen. Acknowledging records that the
/// caretaker saw it; it does not by itself tell the traveller. The link is
/// checked on every call. No endpoints are assumed here.
abstract interface class AlertService {
  /// Newest first.
  Future<List<CaretakerAlert>> alerts({
    required String caretakerId,
    required String travellerId,
  });

  Future<AlertAckResult> acknowledge({
    required String caretakerId,
    required String alertId,
  });

  /// An alert the traveller raised (for example "Bus is late"). It is kept
  /// for linked caretakers to read in Sarthi; nothing is sent outside the
  /// app until notifications exist (3H).
  Future<CaretakerAlert> raise({
    required String travellerId,
    required AlertKind kind,
    String? lastStep,
  });
}
