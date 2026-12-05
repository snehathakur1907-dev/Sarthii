import '../models/auth_tokens.dart';
import 'api_failure.dart';
import 'secure_token_store.dart';

/// Exchanges a refresh token for a new pair (`POST /api/auth/refresh`).
typedef TokenRefresher = Future<AuthTokens> Function(String refreshToken);

/// Tells the server to end the session (`POST /api/auth/logout`).
typedef SessionRevoker = Future<void> Function(String accessToken);

enum SessionEndReason {
  /// The person chose Sign out.
  signedOut,

  /// The 30-day session ran out.
  expired,

  /// The server refused the session (logout elsewhere, token reuse, account
  /// disabled, password change).
  revoked,
}

/// One backend session (FD45, design in FRONTEND_BACKEND_HANDOVER.md §7).
///
/// - Tokens are kept in memory and in [SecureTokenStore] only.
/// - The access token is refreshed shortly before it expires, or once after
///   a 401.
/// - Only one refresh runs at a time: requests that need it share it, so a
///   rotated refresh token is never sent twice (reuse would revoke the whole
///   token family on the server).
/// - A refused refresh ends the session; a network failure keeps it, so a
///   person on a weak connection is not signed out.
///
/// Not used in prototype mode.
class AuthSessionManager {
  AuthSessionManager({
    required this._store,
    required this._refresh,
    DateTime Function()? clock,
    this.onEnded,
  }) : _clock = clock ?? DateTime.now;

  final SecureTokenStore _store;
  final TokenRefresher _refresh;
  final DateTime Function() _clock;

  /// Called once whenever the session ends, so the app can clear
  /// account-specific state and return to sign-in.
  void Function(SessionEndReason reason)? onEnded;

  AuthTokens? _tokens;
  Future<AuthTokens?>? _refreshing;
  String? _lastEndedUserId;

  AuthTokens? get tokens => _tokens;
  bool get hasSession => _tokens != null;
  String? get lastEndedUserId => _lastEndedUserId;

  /// Reads a stored session after the app restarts. The caller confirms it
  /// with `GET /api/auth/me`, or may expose only the matching locally cached
  /// account while a still-valid refresh session is temporarily offline.
  Future<AuthTokens?> restore() async {
    final stored = await _store.readSession();
    if (stored == null) return null;
    if (stored.refreshExpired(_clock())) {
      _tokens = stored;
      await _end(SessionEndReason.expired);
      return null;
    }
    return _tokens = stored;
  }

  /// Starts a session from a register or login reply.
  Future<void> start(AuthTokens tokens) async {
    await _store.saveSession(tokens);
    _tokens = tokens;
  }

  /// The access token for the next request, refreshed first when it is
  /// about to expire; null when there is no session.
  Future<String?> accessTokenForRequest() async {
    final tokens = _tokens;
    if (tokens == null) return null;
    if (tokens.refreshExpired(_clock())) {
      await _end(SessionEndReason.expired);
      return null;
    }
    if (!tokens.accessExpiresSoon(_clock())) return tokens.accessToken;
    return (await _refreshOnce())?.accessToken;
  }

  /// After a 401 for a request sent with [rejected]: the token to retry
  /// with once, or null when the session has ended.
  Future<String?> accessTokenAfterRejection(String rejected) async {
    final tokens = _tokens;
    if (tokens == null) return null;
    // Another request already refreshed while this one was in flight.
    if (tokens.accessToken != rejected) return tokens.accessToken;
    return (await _refreshOnce())?.accessToken;
  }

  /// A request was refused even with a freshly refreshed token. End the
  /// session only when that exact token is still current: another concurrent
  /// request may already have rotated it while this response was in flight.
  Future<void> sessionRejected(String rejectedAccessToken) async {
    if (_tokens?.accessToken != rejectedAccessToken) return;
    await _end(SessionEndReason.revoked);
  }

  /// Sign out: forget the tokens at once, ask the server to revoke the
  /// session (best effort; a failure does not keep anyone signed in on this
  /// phone), then delete them from secure storage.
  Future<void> signOut({SessionRevoker? revoke}) async {
    final tokens = _tokens;
    _lastEndedUserId = tokens?.userId;
    _tokens = null;
    if (tokens != null && revoke != null) {
      try {
        await revoke(tokens.accessToken);
      } on ApiFailure {
        // The server session then lasts until it expires; local sign-out
        // still happens.
      }
    }
    await _store.deleteSession();
    onEnded?.call(SessionEndReason.signedOut);
  }

  Future<AuthTokens?> _refreshOnce() =>
      _refreshing ??= _doRefresh().whenComplete(() => _refreshing = null);

  Future<AuthTokens?> _doRefresh() async {
    final current = _tokens;
    if (current == null) return null;
    final AuthTokens next;
    try {
      next = await _refresh(current.refreshToken);
    } on ApiFailure catch (failure) {
      if (failure.kind == ApiErrorKind.unauthorized) {
        await _end(SessionEndReason.revoked);
        return null;
      }
      rethrow;
    }
    // Signed out while the refresh was running: do not bring it back.
    if (!identical(_tokens, current)) return _tokens;
    // A reply for another account must never replace this one.
    if (next.userId != current.userId || next.role != current.role) {
      await _end(SessionEndReason.revoked);
      return null;
    }
    await _store.saveSession(next);
    return _tokens = next;
  }

  Future<void> _end(SessionEndReason reason) async {
    if (_tokens == null) return;
    _lastEndedUserId = _tokens!.userId;
    _tokens = null;
    await _store.deleteSession();
    onEnded?.call(reason);
  }
}
