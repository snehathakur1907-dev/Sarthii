import '../models/signed_in_account.dart';

sealed class SessionRestoreResult {
  const SessionRestoreResult();
}

final class NoStoredSession extends SessionRestoreResult {
  const NoStoredSession();
}

final class SessionRestored extends SessionRestoreResult {
  const SessionRestored(this.account);

  final SignedInAccount account;
}

/// The stored session was retained, but it could not be checked while the
/// backend was unavailable. Protected account data must not be shown.
final class SessionRestoreUnavailable extends SessionRestoreResult {
  const SessionRestoreUnavailable();
}

abstract interface class BackendSessionService {
  Future<SessionRestoreResult> restoreSession();
  Future<void> signOut();
}

class LocalSessionService implements BackendSessionService {
  const LocalSessionService();

  @override
  Future<SessionRestoreResult> restoreSession() async =>
      const NoStoredSession();

  @override
  Future<void> signOut() async {}
}
