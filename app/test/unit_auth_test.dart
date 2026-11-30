import 'package:flutter_test/flutter_test.dart';
import 'package:sarthi/mock/mock_auth_service.dart';
import 'package:sarthi/models/user_role.dart';
import 'package:sarthi/services/auth_service.dart';
import 'package:sarthi/utils/credential_validator.dart';

void main() {
  test('identifier accepts an email or a mobile number', () {
    for (final ok in [
      'a@b.co',
      ' Name@Example.com ',
      '9800000000',
      '+977 980-000-0000',
    ]) {
      expect(CredentialValidator.checkIdentifier(ok), isNull, reason: ok);
    }
    expect(
      CredentialValidator.checkIdentifier('   '),
      CredentialIssue.identifierMissing,
    );
    for (final bad in ['abc', 'a@b', '12345', 'name@ example.com']) {
      expect(
        CredentialValidator.checkIdentifier(bad),
        CredentialIssue.identifierInvalid,
        reason: bad,
      );
    }
    expect(
      CredentialValidator.checkPassword(''),
      CredentialIssue.passwordMissing,
    );
    expect(CredentialValidator.checkPassword(' '), isNull);
  });

  test('mock service has no built-in accounts', () async {
    final result = await MockAuthService().signIn(
      role: UserRole.traveller,
      identifier: 'anyone@example.com',
      password: 'anything',
    );
    expect(result, isA<SignInRejected>());
  });

  test('mock service matches role, identifier and exact password', () async {
    final auth = MockAuthService()
      ..addAccount(
        const MockAccount(
          role: UserRole.traveller,
          identifier: 'Me@Example.com',
          password: 'Secret',
        ),
      );
    Future<SignInResult> signIn(UserRole role, String id, String pw) =>
        auth.signIn(role: role, identifier: id, password: pw);

    expect(
      await signIn(UserRole.traveller, 'me@example.com', 'Secret'),
      isA<SignInSuccess>(),
    );
    expect(
      await signIn(UserRole.traveller, 'me@example.com', 'secret'),
      isA<SignInRejected>(),
    );
    expect(
      await signIn(UserRole.caretaker, 'me@example.com', 'Secret'),
      isA<SignInRejected>(),
    );
  });

  test('new passwords need at least 15 characters', () {
    expect(
      CredentialValidator.checkNewPassword(''),
      CredentialIssue.passwordMissing,
    );
    expect(
      CredentialValidator.checkNewPassword('12345678901234'),
      CredentialIssue.passwordTooShort,
    );
    expect(CredentialValidator.checkNewPassword('123456789012345'), isNull);
    expect(
      CredentialValidator.checkNewPassword('😀😀😀😀😀😀😀😀'),
      CredentialIssue.passwordTooShort,
    );
    expect(CredentialValidator.checkName('  '), CredentialIssue.nameMissing);
    expect(CredentialValidator.checkCode(' '), CredentialIssue.codeMissing);
  });

  test('review hides the middle of a mobile number only', () {
    expect(CredentialValidator.displayIdentifier('9800005678'), '98••••5678');
    expect(
      CredentialValidator.displayIdentifier('+977 980-000-5678'),
      '+9••••••••5678',
    );
    expect(CredentialValidator.displayIdentifier('a@b.co'), 'a@b.co');
  });

  test('mock registration enables sign in and rejects duplicates', () async {
    final auth = MockAuthService();
    Future<RegisterResult> register(String id) => auth.register(
      role: UserRole.traveller,
      name: 'Test Person',
      identifier: id,
      password: 'long enough',
    );
    expect(await register('Me@Example.com'), isA<RegisterSuccess>());
    expect(await register('me@example.com'), isA<RegisterDuplicate>());
    expect(
      await auth.signIn(
        role: UserRole.traveller,
        identifier: 'me@example.com',
        password: 'long enough',
      ),
      isA<SignInSuccess>(),
    );
    expect(
      await auth.signIn(
        role: UserRole.caretaker,
        identifier: 'me@example.com',
        password: 'long enough',
      ),
      isA<SignInRejected>(),
    );
  });

  test('mock recovery never reports a code as sent', () async {
    final auth = MockAuthService();
    expect(
      await auth.requestPasswordReset(
        role: UserRole.traveller,
        identifier: 'me@example.com',
      ),
      isA<ResetUnavailable>(),
    );
    expect(
      await auth.verifyResetCode(
        role: UserRole.traveller,
        identifier: 'me@example.com',
        code: '1',
      ),
      isA<ResetUnavailable>(),
    );
    expect(
      await auth.completePasswordReset(
        role: UserRole.traveller,
        identifier: 'me@example.com',
        code: '1',
        newPassword: 'long enough',
      ),
      isA<ResetUnavailable>(),
    );
  });
}
