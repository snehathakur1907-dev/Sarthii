/// Why a traveller's caretaker is alerted.
enum AlertKind {
  /// The traveller pressed HELP (3H sends these).
  helpRequested,

  /// The traveller said the bus is late (3G.3).
  runningLate,

  /// The traveller said they feel lost (H01).
  lost,

  /// The traveller said they missed their stop (J05).
  missedStop,

  /// The traveller cannot find the destination (J06).
  cannotFind,
}

/// An alert about one traveller. Alerts come from the traveller's app and
/// the backend; the caretaker app never creates them.
class CaretakerAlert {
  const CaretakerAlert({
    required this.id,
    required this.travellerId,
    required this.kind,
    required this.raisedAt,
    this.note,
    this.lastStep,
    this.acknowledgedAt,
  });

  final String id;
  final String travellerId;
  final AlertKind kind;
  final DateTime raisedAt;

  /// The traveller's own words, when they gave any.
  final String? note;

  /// The last journey step the traveller reached, when known.
  final String? lastStep;

  /// Set only when the service confirmed the caretaker saw it.
  final DateTime? acknowledgedAt;

  bool get isOpen => acknowledgedAt == null;

  CaretakerAlert acknowledged(DateTime at) => CaretakerAlert(
    id: id,
    travellerId: travellerId,
    kind: kind,
    raisedAt: raisedAt,
    note: note,
    lastStep: lastStep,
    acknowledgedAt: at,
  );
}
