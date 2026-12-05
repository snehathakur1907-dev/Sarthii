import 'package:sarthi/models/user_role.dart';
import 'package:sarthi/services/auth_service.dart';

/// Scripted [AuthService] for screen tests, including recovery outcomes the
/// mock cannot produce (it never claims to send a code).
class FakeAuthService implements AuthService {
  SignInResult signInResult = const SignInRejected();
  RegisterResult registerResult = const RegisterSuccess();
  List<ResetResult> requestResults = [const ResetAccepted(cooldownSeconds: 0)];
  List<ResetResult> verifyResults = [
    const ResetVerified('test-reset-authorization'),
  ];
  List<ResetResult> completeResults = [const ResetAccepted()];

  final calls = <String>[];

  static ResetResult _next(List<ResetResult> results) =>
      results.length > 1 ? results.removeAt(0) : results.first;

  @override
  Future<SignInResult> signIn({
    required UserRole role,
    required String identifier,
    required String password,
  }) async {
    calls.add('signIn:${role.name}:$identifier');
    return signInResult;
  }

  @override
  Future<RegisterResult> register({
    required UserRole role,
    required String name,
    required String email,
    required String mobile,
    required String password,
  }) async {
    calls.add('register:${role.name}:$name:$email:$mobile');
    return registerResult;
  }

  @override
  Future<ResetResult> requestPasswordReset({
    required UserRole role,
    required String identifier,
    required String locale,
    bool resend = false,
  }) async {
    calls.add('${resend ? 'resend' : 'request'}:${role.name}:$identifier');
    return _next(requestResults);
  }

  @override
  Future<ResetResult> verifyResetCode({
    required UserRole role,
    required String identifier,
    required String code,
  }) async {
    calls.add('verify:$identifier:$code');
    return _next(verifyResults);
  }

  @override
  Future<ResetResult> completePasswordReset({
    required String resetAuthorization,
    required String newPassword,
  }) async {
    calls.add('complete:$resetAuthorization:$newPassword');
    return _next(completeResults);
  }
}
