import '../models/auth_tokens.dart';
import 'api_client.dart';

/// The token endpoints of AUTH_API.md (backend `a321be0`, Phase 4:
/// implemented, automated verification pending). Prepared for 3I.2C and
/// exercised only by tests against a fake transport; the app does not call
/// it yet.
class AuthApi {
  AuthApi(this._client, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final ApiClient _client;
  final DateTime Function() _clock;

  Future<Map<String, dynamic>> register(Map<String, Object?> body) =>
      _client.post('/api/auth/register', body: body, authenticated: false);

  Future<Map<String, dynamic>> login({
    required String identifier,
    required String password,
  }) => _client.post(
    '/api/auth/login',
    body: {'identifier': identifier, 'password': password},
    authenticated: false,
  );

  Future<Map<String, dynamic>> requestPasswordReset({
    required String role,
    required String email,
    required String locale,
    bool resend = false,
  }) => _client.post(
    resend
        ? '/api/auth/password-reset/resend'
        : '/api/auth/password-reset/request',
    body: {'role': role, 'email': email, 'locale': locale},
    authenticated: false,
  );

  Future<Map<String, dynamic>> verifyPasswordReset({
    required String role,
    required String email,
    required String otp,
  }) => _client.post(
    '/api/auth/password-reset/verify',
    body: {'role': role, 'email': email, 'otp': otp},
    authenticated: false,
  );

  Future<void> completePasswordReset({
    required String resetAuthorization,
    required String newPassword,
  }) async {
    await _client.post(
      '/api/auth/password-reset/complete',
      body: {
        'resetAuthorization': resetAuthorization,
        'newPassword': newPassword,
      },
      authenticated: false,
    );
  }

  Future<Map<String, dynamic>> me() => _client.get('/api/auth/me');

  /// `POST /api/auth/refresh`: rotates the pair. 401
  /// `REFRESH_TOKEN_INVALID` ends the session (see [AuthSessionManager]).
  Future<AuthTokens> refresh(String refreshToken) async {
    final reply = await _client.post(
      '/api/auth/refresh',
      body: {'refreshToken': refreshToken},
      authenticated: false,
    );
    return tokensFrom(reply);
  }

  /// `POST /api/auth/logout`, empty body, with the session's own token.
  Future<void> logout(String accessToken) async {
    await _client.post('/api/auth/logout', bearer: accessToken);
  }

  /// Register, login and refresh share this reply.
  AuthTokens tokensFrom(Map<String, dynamic> reply) {
    try {
      return AuthTokens.fromTokenResponse(reply, _clock());
    } on FormatException {
      throw const ApiFailure(ApiErrorKind.serviceFailed);
    }
  }
}
