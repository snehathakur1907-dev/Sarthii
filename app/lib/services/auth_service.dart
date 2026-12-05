import '../models/signed_in_account.dart';
import '../models/user_role.dart';

/// Outcome of a sign-in attempt, kept free of transport details so screens
/// do not depend on how authentication is implemented.
sealed class SignInResult {
  const SignInResult();
}

final class SignInSuccess extends SignInResult {
  const SignInSuccess(this.account);

  final SignedInAccount account;
}

/// The details did not match an account.
final class SignInRejected extends SignInResult {
  const SignInRejected();
}

/// Sign-in could not be attempted (for example no connection).
final class SignInUnavailable extends SignInResult {
  const SignInUnavailable();
}

/// The credentials were valid, but they belong to the other Sarthi role.
final class SignInWrongRole extends SignInResult {
  const SignInWrongRole(this.actualRole);

  final UserRole actualRole;
}

final class SignInRateLimited extends SignInResult {
  const SignInRateLimited();
}

sealed class RegisterResult {
  const RegisterResult();
}

final class RegisterSuccess extends RegisterResult {
  const RegisterSuccess();
}

/// An account with this email or mobile number already exists for the role.
final class RegisterDuplicate extends RegisterResult {
  const RegisterDuplicate();
}

final class RegisterUnavailable extends RegisterResult {
  const RegisterUnavailable();
}

/// The backend rejected one or more registration fields. This is distinct
/// from a network/service failure and sends the person back to review them.
final class RegisterInvalidDetails extends RegisterResult {
  const RegisterInvalidDetails();
}

enum RegistrationPasswordProblem { tooShort, tooLong, compromised }

final class RegisterPasswordRejected extends RegisterResult {
  const RegisterPasswordRejected(this.problem);

  final RegistrationPasswordProblem problem;
}

/// Outcome of each password-recovery step.
sealed class ResetResult {
  const ResetResult();
}

/// The service accepted the step (for a request: it reports that a code was
/// sent; screens only say so after receiving this).
final class ResetAccepted extends ResetResult {
  const ResetAccepted({this.cooldownSeconds = 60});

  final int cooldownSeconds;
}

final class ResetVerified extends ResetResult {
  const ResetVerified(this.resetAuthorization);

  final String resetAuthorization;
}

/// The code was wrong or has expired.
final class ResetInvalidCode extends ResetResult {
  const ResetInvalidCode();
}

final class ResetExpiredCode extends ResetResult {
  const ResetExpiredCode();
}

final class ResetAttemptsExceeded extends ResetResult {
  const ResetAttemptsExceeded();
}

final class ResetRateLimited extends ResetResult {
  const ResetRateLimited(this.retryAfter);

  final Duration retryAfter;
}

final class ResetAuthorizationExpired extends ResetResult {
  const ResetAuthorizationExpired();
}

/// Recovery cannot be done now (for example no server connection).
final class ResetUnavailable extends ResetResult {
  const ResetUnavailable();
}

/// Password-based accounts identified by email address or mobile number
/// (FD9).
///
/// The real implementation calls the backend once its authentication API is
/// defined (Phase 4); no endpoints are assumed here. Until then the app uses
/// `MockAuthService` from `lib/mock/`, which is for interface development
/// only (FD25).
abstract interface class AuthService {
  Future<SignInResult> signIn({
    required UserRole role,
    required String identifier,
    required String password,
  });

  Future<RegisterResult> register({
    required UserRole role,
    required String name,
    required String email,
    required String mobile,
    required String password,
  });

  /// Asks the service to send a reset code for the account.
  Future<ResetResult> requestPasswordReset({
    required UserRole role,
    required String identifier,
    required String locale,
    bool resend = false,
  });

  Future<ResetResult> verifyResetCode({
    required UserRole role,
    required String identifier,
    required String code,
  });

  Future<ResetResult> completePasswordReset({
    required String resetAuthorization,
    required String newPassword,
  });
}
