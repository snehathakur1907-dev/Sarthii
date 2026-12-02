import '../models/caretaker_alert.dart';
import '../services/alert_service.dart';
import '../services/account_link_service.dart';
import '../services/linked_traveller_service.dart';
import 'link_check.dart';

/// TEMPORARY in-memory alerts, per traveller id (FD8).
///
/// Empty by default: alerts come only from the traveller (Bus is late in
/// 3G.3, HELP in 3H), and none is invented. Tests pass [alerts] as
/// fixtures. Everything stays in memory for this session; nothing is sent
/// outside the app.
class MockAlertService implements AlertService {
  MockAlertService({
    Map<String, List<CaretakerAlert>> alerts = const {},
    this.links,
    DateTime Function()? clock,
  }) : _alerts = {for (final e in alerts.entries) e.key: List.of(e.value)},
       _clock = clock ?? DateTime.now;

  /// Caretaker → traveller links, asked on every call.
  final LinkedTravellerService? links;
  final Map<String, List<CaretakerAlert>> _alerts;
  final DateTime Function() _clock;

  @override
  Future<List<CaretakerAlert>> alerts({
    required String caretakerId,
    required String travellerId,
  }) async {
    if (!await isLinked(links, caretakerId, travellerId)) {
      throw const AlertsAccessDeniedException();
    }
    final list = List.of(_alerts[travellerId] ?? const <CaretakerAlert>[])
      ..sort((a, b) => b.raisedAt.compareTo(a.raisedAt));
    return List.unmodifiable(list);
  }

  @override
  Future<AlertAckResult> acknowledge({
    required String caretakerId,
    required String alertId,
  }) async {
    for (final list in _alerts.values) {
      final index = list.indexWhere((a) => a.id == alertId);
      if (index < 0) continue;
      final alert = list[index];
      try {
        if (!await isLinked(links, caretakerId, alert.travellerId)) {
          return const AlertAckDenied();
        }
      } on Exception {
        return const AlertAckUnavailable();
      }
      if (!alert.isOpen) return const AlertAlreadyAcknowledged();
      final seen = alert.acknowledged(_clock());
      list[index] = seen;
      return AlertAcknowledged(seen);
    }
    return const AlertNotFound();
  }

  @override
  Future<ContactResult> contactForAlert({required String alertId}) async =>
      const ContactNoNumber();

  int _nextId = 1;

  @override
  Future<CaretakerAlert> raise({
    required String travellerId,
    required AlertKind kind,
    String? lastStep,
    bool shareContact = false,
  }) async {
    final alert = CaretakerAlert(
      id: 'alert-${_nextId++}',
      travellerId: travellerId,
      kind: kind,
      raisedAt: _clock(),
      lastStep: lastStep,
    );
    _alerts.putIfAbsent(travellerId, () => []).add(alert);
    return alert;
  }
}
