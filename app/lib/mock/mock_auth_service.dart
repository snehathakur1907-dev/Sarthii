import '../models/signed_in_account.dart';
import '../models/user_role.dart';
import '../services/auth_service.dart';

/// TEMPORARY in-memory authentication for UI development only (FD8, FD25).
///
/// It is not real authentication: nothing is sent to a server, nothing is
/// written to the device, and it has no built-in or sample accounts. Accounts
/// created through registration exist only until the app closes.
///
/// It cannot send messages, so password recovery always reports
/// [ResetUnavailable] rather than pretending a code was sent. It is replaced
/// by an API-backed [AuthService] in Phase 4 without screen changes.
class MockAuthService implements AuthService {
  MockAuthService({Iterable<MockAccount> accounts = const []}) {
    accounts.forEach(addAccount);
  }

  final Map<String, MockAccount> _accounts = {};

  /// Adds an account for this session only (used by tests).
  void addAccount(MockAccount account) {
    _accounts[_key(account.role, account.identifier)] = account;
  }

  @override
  Future<SignInResult> signIn({
    required UserRole role,
    required String identifier,
    required String password,
  }) async {
    final account = _accounts[_key(role, identifier)];
    if (account == null || account.password != password) {
      return const SignInRejected();
    }
    return SignInSuccess(
      SignedInAccount(
        id: _key(role, account.identifier),
        role: role,
        name: account.name,
        identifier: account.identifier,
      ),
    );
  }

  @override
  Future<RegisterResult> register({
    required UserRole role,
    required String name,
    required String email,
    required String mobile,
    required String password,
  }) async {
    // Either the email or the mobile number signs in to the same account.
    final emailKey = _key(role, email);
    final mobileKey = _key(role, mobile);
    if (_accounts.containsKey(emailKey) || _accounts.containsKey(mobileKey)) {
      return const RegisterDuplicate();
    }
    _accounts[emailKey] = MockAccount(
      role: role,
      identifier: email,
      password: password,
      name: name.trim(),
    );
    _accounts[mobileKey] = _accounts[emailKey]!;
    return const RegisterSuccess();
  }

  @override
  Future<ResetResult> requestPasswordReset({
    required UserRole role,
    required String identifier,
    required String locale,
    bool resend = false,
  }) async => const ResetUnavailable();

  @override
  Future<ResetResult> verifyResetCode({
    required UserRole role,
    required String identifier,
    required String code,
  }) async => const ResetUnavailable();

  @override
  Future<ResetResult> completePasswordReset({
    required String resetAuthorization,
    required String newPassword,
  }) async => const ResetUnavailable();

  static String _key(UserRole role, String identifier) =>
      '${role.name}:${normalizeIdentifier(identifier)}';

  /// Emails ignore case; mobile numbers ignore spaces and dashes.
  static String normalizeIdentifier(String identifier) {
    final trimmed = identifier.trim();
    return trimmed.contains('@')
        ? trimmed.toLowerCase()
        : trimmed.replaceAll(RegExp(r'[\s-]'), '');
  }
}

/// An account known only to [MockAuthService] during one app session.
class MockAccount {
  const MockAccount({
    required this.role,
    required this.identifier,
    required this.password,
    this.name = '',
  });

  final UserRole role;
  final String identifier;
  final String password;
  final String name;
}
