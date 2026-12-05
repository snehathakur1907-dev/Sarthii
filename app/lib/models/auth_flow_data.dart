import 'user_role.dart';

/// Registration details carried from T04 to T05. Kept in memory only for the
/// two screens; never stored.
class RegistrationDraft {
  const RegistrationDraft({
    required this.role,
    required this.name,
    required this.email,
    required this.mobile,
    required this.password,
  });

  final UserRole role;
  final String name;
  final String email;
  final String mobile;
  final String password;
}

/// Password-recovery progress carried between T06, T07 and T09.
class PasswordResetProgress {
  const PasswordResetProgress({
    required this.identifier,
    this.resetAuthorization,
    this.resendAvailableAt,
  });

  final String identifier;
  final String? resetAuthorization;
  final DateTime? resendAvailableAt;
}

/// Marks that a confirmation or error screen was reached through its flow.
/// Opened without it (a stale link or restored route), the router sends the
/// person to sign in instead of showing a message that is not true.
class AuthFlowOutcome {
  const AuthFlowOutcome();
}
