import '../models/linked_traveller.dart';
import '../models/user_role.dart';
import '../providers/session_state.dart';
import 'linked_traveller_service.dart';

/// Loads the signed-in caretaker's linked travellers and keeps the chosen
/// traveller valid: a choice that is no longer linked is dropped, and a
/// caretaker with exactly one linked traveller has them chosen. Nothing
/// outside the caretaker's own list can be chosen.
Future<List<LinkedTraveller>> loadLinkedTravellers(
  SessionState session,
  LinkedTravellerService service,
) async {
  final account = session.account;
  if (account == null || account.role != UserRole.caretaker) return const [];
  final travellers = await service.linkedTravellers(account.id);
  // Signed out (or someone else signed in) while loading.
  if (session.account?.id != account.id) return const [];

  final chosenId = session.selectedTraveller?.id;
  LinkedTraveller? chosen;
  for (final traveller in travellers) {
    if (traveller.id == chosenId) chosen = traveller;
  }
  if (chosen == null && travellers.length == 1) chosen = travellers.single;
  session.selectTraveller(chosen);
  return travellers;
}
