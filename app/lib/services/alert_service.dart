import '../models/caretaker_alert.dart';
import 'account_link_service.dart';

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
/// checked on every call. Backend mode implements this through the Phase 9
/// REST and Socket.IO contract; prototype mode remains in memory.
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

  /// The Traveller's number only when this Caretaker is an authorized
  /// recipient and the alert's explicit, time-limited contact consent is live.
  Future<ContactResult> contactForAlert({required String alertId});

  /// An alert the traveller raised (for example "Bus is late"). It is kept
  /// for linked caretakers to read in Sarthi. Realtime delivery is in-app only;
  /// this does not send SMS, push notifications or emergency-service requests.
  Future<CaretakerAlert> raise({
    required String travellerId,
    required AlertKind kind,
    String? lastStep,
    bool shareContact = false,
  });
}
