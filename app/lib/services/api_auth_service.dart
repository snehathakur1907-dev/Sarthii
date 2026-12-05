import '../models/signed_in_account.dart';
import '../models/user_role.dart';
import '../utils/identifier_normalizer.dart';
import 'api_client.dart';
import 'auth_api.dart';
import 'auth_service.dart';
import 'auth_session_manager.dart';
import 'backend_session_service.dart';
import 'secure_token_store.dart';

/// Phase 3I.2C.1 authentication adapter. Other features deliberately use
/// unavailable services until their own verified integration checkpoints.
class ApiAuthService implements AuthService, BackendSessionService {
  ApiAuthService(ApiClient client, SecureTokenStore store)
    : _client = client,
      _api = AuthApi(client),
      _store = store,
      _session = AuthSessionManager(
        store: store,
        refresh: AuthApi(client).refresh,
      ) {
    _client.session = _session;
  }

  final ApiClient _client;
  final AuthApi _api;
  final SecureTokenStore _store;
  final AuthSessionManager _session;

  set onSessionEnded(void Function(SessionEndReason reason)? callback) =>
      _session.onEnded = callback;
  String? get lastEndedUserId => _session.lastEndedUserId;

  @override
  Future<SignInResult> signIn({
    required UserRole role,
    required String identifier,
    required String password,
  }) async {
    final normalized = IdentifierNormalizer.normalize(identifier);
    if (normalized is InvalidIdentifier) return const SignInRejected();
    try {
      final reply = await _api.login(
        identifier: _identifierValue(normalized),
        password: password,
      );
      final account = _accountFrom(reply);
      final tokens = _api.tokensFrom(reply);
      if (account.role != role) {
        await _bestEffortLogout(tokens.accessToken);
        return SignInWrongRole(account.role);
      }
      await _session.start(tokens);
      await _store.saveAccount(account);
      return SignInSuccess(account);
    } on ApiFailure catch (failure) {
      if (failure.code == 'AUTHENTICATION_FAILED' ||
          failure.kind == ApiErrorKind.unauthorized) {
        return const SignInRejected();
      }
      if (failure.code == 'LOGIN_RATE_LIMITED' ||
          failure.kind == ApiErrorKind.rateLimited) {
        return const SignInRateLimited();
      }
      return const SignInUnavailable();
    }
  }

  @override
  Future<RegisterResult> register({
    required UserRole role,
    required String name,
    required String email,
    required String mobile,
    required String password,
  }) async {
    final normalizedEmail = IdentifierNormalizer.normalize(email);
    final normalizedMobile = IdentifierNormalizer.normalize(mobile);
    if (normalizedEmail is! EmailIdentifier ||
        normalizedMobile is! MobileIdentifier) {
      return const RegisterInvalidDetails();
    }
    final body = <String, Object?>{
      'role': role.name,
      'displayName': name.trim(),
      'password': password,
      'email': normalizedEmail.email,
      'mobile': normalizedMobile.e164,
    };
    try {
      final reply = await _api.register(body);
      final tokens = _api.tokensFrom(reply);
      // The approved flow requires a separate sign-in. The backend creates a
      // session at registration, so revoke it without storing either token.
      await _bestEffortLogout(tokens.accessToken);
      return const RegisterSuccess();
    } on ApiFailure catch (failure) {
      return switch (failure.code) {
        'ACCOUNT_IDENTIFIER_EXISTS' => const RegisterDuplicate(),
        'PASSWORD_TOO_SHORT' => const RegisterPasswordRejected(
          RegistrationPasswordProblem.tooShort,
        ),
        'PASSWORD_TOO_LONG' => const RegisterPasswordRejected(
          RegistrationPasswordProblem.tooLong,
        ),
        'PASSWORD_COMPROMISED' => const RegisterPasswordRejected(
          RegistrationPasswordProblem.compromised,
        ),
        'VALIDATION_ERROR' => const RegisterInvalidDetails(),
        _ => const RegisterUnavailable(),
      };
    }
  }

  @override
  Future<SessionRestoreResult> restoreSession() async {
    final stored = await _session.restore();
    if (stored == null) return const NoStoredSession();
    try {
      final reply = await _api.me();
      final account = _accountFrom(reply);
      if (account.id != stored.userId || account.role != stored.role) {
        await _session.sessionRejected(
          _session.tokens?.accessToken ?? stored.accessToken,
        );
        return const NoStoredSession();
      }
      await _store.saveAccount(account);
      return SessionRestored(account);
    } on ApiFailure catch (failure) {
      if (failure.kind == ApiErrorKind.unauthorized) {
        await _session.sessionRejected(
          _session.tokens?.accessToken ?? stored.accessToken,
        );
        return const NoStoredSession();
      }
      final cached = await _store.readAccount();
      if (cached != null &&
          cached.id == stored.userId &&
          cached.role == stored.role) {
        return SessionRestored(cached);
      }
      return const SessionRestoreUnavailable();
    }
  }

  @override
  Future<void> signOut() => _session.signOut(revoke: _api.logout);

  @override
  Future<ResetResult> requestPasswordReset({
    required UserRole role,
    required String identifier,
    required String locale,
    bool resend = false,
  }) async {
    final normalized = IdentifierNormalizer.normalize(identifier);
    if (normalized is! EmailIdentifier) return const ResetUnavailable();
    try {
      final reply = await _api.requestPasswordReset(
        role: role.name,
        email: normalized.email,
        locale: locale,
        resend: resend,
      );
      final cooldown = reply['cooldownSeconds'];
      return ResetAccepted(
        cooldownSeconds: cooldown is int && cooldown > 0 ? cooldown : 60,
      );
    } on ApiFailure catch (failure) {
      if (failure.kind == ApiErrorKind.rateLimited) {
        return ResetRateLimited(
          failure.retryAfter ?? const Duration(minutes: 1),
        );
      }
      return const ResetUnavailable();
    }
  }

  @override
  Future<ResetResult> verifyResetCode({
    required UserRole role,
    required String identifier,
    required String code,
  }) async {
    final normalized = IdentifierNormalizer.normalize(identifier);
    if (normalized is! EmailIdentifier) return const ResetInvalidCode();
    try {
      final reply = await _api.verifyPasswordReset(
        role: role.name,
        email: normalized.email,
        otp: code,
      );
      final authorization = reply['resetAuthorization'];
      if (authorization is! String || authorization.isEmpty) {
        return const ResetUnavailable();
      }
      return ResetVerified(authorization);
    } on ApiFailure catch (failure) {
      return switch (failure.code) {
        'PASSWORD_RESET_CODE_EXPIRED' => const ResetExpiredCode(),
        'PASSWORD_RESET_ATTEMPTS_EXCEEDED' => const ResetAttemptsExceeded(),
        'PASSWORD_RESET_CODE_INVALID' => const ResetInvalidCode(),
        _ => const ResetUnavailable(),
      };
    }
  }

  @override
  Future<ResetResult> completePasswordReset({
    required String resetAuthorization,
    required String newPassword,
  }) async {
    try {
      await _api.completePasswordReset(
        resetAuthorization: resetAuthorization,
        newPassword: newPassword,
      );
      return const ResetAccepted();
    } on ApiFailure catch (failure) {
      return switch (failure.code) {
        'PASSWORD_RESET_AUTHORIZATION_INVALID' =>
          const ResetAuthorizationExpired(),
        _ => const ResetUnavailable(),
      };
    }
  }

  Future<void> _bestEffortLogout(String accessToken) async {
    try {
      await _api.logout(accessToken);
    } on ApiFailure {
      // Registration and wrong-role sessions are never stored locally. A
      // network failure leaves only a server session that expires normally.
    }
  }

  static String _identifierValue(NormalizedIdentifier identifier) =>
      switch (identifier) {
        EmailIdentifier(:final email) => email,
        MobileIdentifier(:final e164) => e164,
        InvalidIdentifier() => throw StateError(
          'Identifier was not normalized',
        ),
      };

  static SignedInAccount _accountFrom(Map<String, dynamic> reply) {
    final user = reply['user'];
    if (user is! Map) throw const ApiFailure(ApiErrorKind.serviceFailed);
    final id = user['id'];
    final roleName = user['role'];
    final name = user['displayName'];
    final email = user['email'];
    final mobile = user['mobile'];
    final role = UserRole.values
        .where((value) => value.name == roleName)
        .firstOrNull;
    if (id is! String ||
        !RegExp(r'^[1-9][0-9]*$').hasMatch(id) ||
        role == null ||
        name is! String ||
        (email is! String && mobile is! String)) {
      throw const ApiFailure(ApiErrorKind.serviceFailed);
    }
    return SignedInAccount(
      id: id,
      role: role,
      name: name,
      identifier: email is String ? email : mobile as String,
    );
  }
}
