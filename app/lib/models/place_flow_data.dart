import 'saved_place.dart';

/// Carried from C13 to C14: what to save, and the request it answers.
class NewPlaceCheck {
  const NewPlaceCheck({required this.draft, this.requestId});

  final PlaceDraft draft;
  final String? requestId;
}

/// Carried to C15 only after the service saved the place.
class PlaceSavedOutcome {
  const PlaceSavedOutcome({
    required this.place,
    required this.travellerName,
    this.requestResolved,
  });

  final SavedPlace place;
  final String travellerName;

  /// Null when no request was answered; false when the place was saved but
  /// the request could not be closed.
  final bool? requestResolved;
}

/// Carried to X03 / X10 only after the service confirmed the change.
class PlaceChangeOutcome {
  const PlaceChangeOutcome({required this.place, required this.travellerName});

  final SavedPlace place;
  final String travellerName;
}

/// Carried to "Request closed" only after the service closed it.
class RequestClosedOutcome {
  const RequestClosedOutcome(this.travellerName);

  final String travellerName;
}

/// Carried from a request's details to the close confirmation.
class RequestToClose {
  const RequestToClose({required this.requestId, required this.travellerName});

  final String requestId;
  final String travellerName;
}

/// Carried to C10 only after the alert service confirmed the alert is seen.
class AlertSeenOutcome {
  const AlertSeenOutcome(this.travellerName, this.alertId);

  final String travellerName;
  final String alertId;
}
