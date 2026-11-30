import '../models/signed_in_account.dart';
import '../models/user_role.dart';
import 'account_link_service.dart';

/// The other side of one of [account]'s active links.
typedef ConnectedAccount = ({String id, String name});

/// Finds [otherId] among [account]'s active links (caretakers for a
/// traveller, travellers for a caretaker), or null when it is not linked.
/// Read fresh every time, so a removed link is never shown from old data.
Future<ConnectedAccount?> findConnectedAccount(
  AccountLinkService links,
  SignedInAccount account,
  String otherId,
) async {
  final others = switch (account.role) {
    UserRole.traveller => [
      for (final c in await links.linkedCaretakers(account.id))
        (id: c.id, name: c.name),
    ],
    UserRole.caretaker => [
      for (final t in await links.linkedTravellers(account.id))
        (id: t.id, name: t.name),
    ],
  };
  for (final other in others) {
    if (other.id == otherId) return other;
  }
  return null;
}
