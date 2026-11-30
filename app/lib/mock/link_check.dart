import '../services/linked_traveller_service.dart';

/// Whether [links] lists [travellerId] for [caretakerId] right now. Every
/// caretaker call in the mocks asks this, so a removed link takes effect at
/// once. Without a link service nobody is linked.
Future<bool> isLinked(
  LinkedTravellerService? links,
  String caretakerId,
  String travellerId,
) async {
  if (links == null) return false;
  final travellers = await links.linkedTravellers(caretakerId);
  return travellers.any((t) => t.id == travellerId);
}
