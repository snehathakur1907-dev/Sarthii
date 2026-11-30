import '../models/linked_caretaker.dart';

/// Thrown when linked caretakers cannot be loaded.
class LinksUnavailableException implements Exception {
  const LinksUnavailableException();
}

/// Caretakers actively linked to one traveller. `AccountLinkService` answers
/// this from the shared link store; no endpoints are assumed here.
abstract interface class CaretakerLinkService {
  Future<List<LinkedCaretaker>> linkedCaretakers(String travellerId);
}
