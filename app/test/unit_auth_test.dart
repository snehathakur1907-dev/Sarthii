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

  test('new passwords need at least 8 characters', () {
    expect(
      CredentialValidator.checkNewPassword(''),
      CredentialIssue.passwordMissing,
    );
    expect(
      CredentialValidator.checkNewPassword('1234567'),
      CredentialIssue.passwordTooShort,
    );
    expect(CredentialValidator.checkNewPassword('12345678'), isNull);
    // Characters are counted, not bytes.
    expect(
      CredentialValidator.checkNewPassword('😀😀😀😀😀😀😀'),
      CredentialIssue.passwordTooShort,
    );
    expect(CredentialValidator.checkNewPassword('😀😀😀😀😀😀😀😀'), isNull);
    expect(
      CredentialValidator.checkConfirmPassword('12345678', '12345679'),
      CredentialIssue.passwordMismatch,
    );
    expect(
      CredentialValidator.checkConfirmPassword('12345678', '12345678'),
      isNull,
    );
    expect(CredentialValidator.checkName('  '), CredentialIssue.nameMissing);
    expect(CredentialValidator.checkCode(' '), CredentialIssue.codeMissing);
  });

  test('registration email and mobile are checked separately', () {
    expect(CredentialValidator.checkEmail(''), CredentialIssue.emailMissing);
    expect(
      CredentialValidator.checkEmail('9800001234'),
      CredentialIssue.emailInvalid,
    );
    expect(CredentialValidator.checkEmail('me@example.com'), isNull);
    expect(CredentialValidator.checkMobile(''), CredentialIssue.mobileMissing);
    expect(
      CredentialValidator.checkMobile('me@example.com'),
      CredentialIssue.mobileInvalid,
    );
    expect(CredentialValidator.checkMobile('98 0000 1234'), isNull);
    for (final valid in [
      '9600000000',
      '9720000000',
      '9740000000',
      '9820000000',
      '9840000000',
      '9880000000',
    ]) {
      expect(CredentialValidator.checkMobile(valid), isNull, reason: valid);
    }
    for (final invalid in [
      '9300000000',
      '9730000000',
      '9830000000',
      '9898000000',
    ]) {
      expect(
        CredentialValidator.checkMobile(invalid),
        CredentialIssue.mobileInvalid,
        reason: invalid,
      );
    }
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
    Future<RegisterResult> register(String email, String mobile) =>
        auth.register(
          role: UserRole.traveller,
          name: 'Test Person',
          email: email,
          mobile: mobile,
          password: 'long enough',
        );
    expect(
      await register('Me@Example.com', '9800001234'),
      isA<RegisterSuccess>(),
    );
    expect(
      await register('me@example.com', '9800009999'),
      isA<RegisterDuplicate>(),
    );
    expect(
      await register('other@example.com', '9800001234'),
      isA<RegisterDuplicate>(),
    );
    // The mobile number signs in to the same account.
    expect(
      await auth.signIn(
        role: UserRole.traveller,
        identifier: '9800001234',
        password: 'long enough',
      ),
      isA<SignInSuccess>(),
    );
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
