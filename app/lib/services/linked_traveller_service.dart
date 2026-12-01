import '../models/linked_traveller.dart';

/// Thrown when a caretaker's linked travellers cannot be loaded.
class TravellersUnavailableException implements Exception {
  const TravellersUnavailableException();
}

/// Travellers who have linked one caretaker. A caretaker may support several
/// travellers. `AccountLinkService` answers this from the
/// shared link store; no endpoints are assumed here.
abstract interface class LinkedTravellerService {
  Future<List<LinkedTraveller>> linkedTravellers(String caretakerId);
}
