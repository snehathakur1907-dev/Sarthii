import 'user_role.dart';

/// The account a sign-in returned. [id] scopes personal data such as saved
/// places to this person.
class SignedInAccount {
  const SignedInAccount({
    required this.id,
    required this.role,
    required this.name,
    this.identifier = '',
  });

  final String id;
  final UserRole role;

  /// May be empty when the service has no name for the account.
  final String name;

  /// The email address or mobile number of the account, shown (masked for
  /// mobiles) on the profile. Never a password or token.
  final String identifier;
}
