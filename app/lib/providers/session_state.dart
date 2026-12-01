import 'package:flutter/foundation.dart';

import '../models/linked_traveller.dart';
import '../models/signed_in_account.dart';
import '../models/user_role.dart';

/// Who is signed in during this app session.
///
/// Memory only: no token, password or session is written to the device, so
/// closing the app signs the person out. Real sessions (a JWT kept in
/// `SecureTokenStore`) arrive with the backend in Phase 4.
class SessionState extends ChangeNotifier {
  SignedInAccount? _account;
  LinkedTraveller? _selectedTraveller;
  int _linkCheck = 0;
  final _authChanges = ValueNotifier<int>(0);

  /// Changes only on sign-in and sign-out. The router listens to this, not
  /// to every session change: refreshing it while a screen is closing (for
  /// example when a lost link drops the chosen traveller) would reopen that
  /// screen. Route guards still read the current choice on every navigation.
  Listenable get authChanges => _authChanges;

  SignedInAccount? get account => _account;
  UserRole? get role => _account?.role;
  bool get isSignedIn => _account != null;

  /// The traveller a signed-in caretaker is supporting now. Only set from
  /// that caretaker's own linked-traveller list, and cleared whenever the
  /// account changes, so it never carries over to another person.
  LinkedTraveller? get selectedTraveller => _selectedTraveller;

  /// The signed-in caretaker's id and chosen traveller, or null when either
  /// is missing. Caretaker place screens act only within this scope; the
  /// services still check the link on every call.
  ({String caretakerId, LinkedTraveller traveller})? get caretakerScope {
    final account = _account;
    final traveller = _selectedTraveller;
    if (account == null ||
        account.role != UserRole.caretaker ||
        traveller == null) {
      return null;
    }
    return (caretakerId: account.id, traveller: traveller);
  }

  void signIn(SignedInAccount account) {
    _account = account;
    _selectedTraveller = null;
    _authChanges.value++;
    notifyListeners();
  }

  /// Replaces safe profile fields for the same authenticated account.
  void updateAccount(SignedInAccount account) {
    if (_account?.id != account.id || _account?.role != account.role) return;
    _account = account;
    notifyListeners();
  }

  void signOut() {
    if (_account == null) return;
    _account = null;
    _selectedTraveller = null;
    _authChanges.value++;
    notifyListeners();
  }

  @override
  void dispose() {
    _authChanges.dispose();
    super.dispose();
  }

  /// Changes whenever a service reported that a link no longer exists, so
  /// C06 reloads the caretaker's linked travellers instead of trusting what
  /// it loaded before.
  int get linkCheck => _linkCheck;

  /// A link was refused or ended: ask C06 to check the links again. The
  /// chosen traveller is dropped when it is [travellerId] (or when no id is
  /// given); a choice of another, still linked traveller is kept.
  void travellerAccessLost({String? travellerId}) {
    if (_account?.role != UserRole.caretaker) return;
    if (travellerId == null || _selectedTraveller?.id == travellerId) {
      _selectedTraveller = null;
    }
    _linkCheck++;
    notifyListeners();
  }

  /// Pass null to go back to choosing a traveller.
  void selectTraveller(LinkedTraveller? traveller) {
    if (_account?.role != UserRole.caretaker) return;
    if (traveller == _selectedTraveller) return;
    _selectedTraveller = traveller;
    notifyListeners();
  }
}
