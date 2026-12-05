import 'identifier_normalizer.dart';

/// Problems found before an account request is sent.
enum CredentialIssue {
  nameMissing,
  identifierMissing,
  identifierInvalid,
  emailMissing,
  emailInvalid,
  mobileMissing,
  mobileInvalid,
  passwordMissing,
  passwordTooShort,
  passwordMismatch,
  codeMissing,
  codeInvalid,
}

/// Client-side checks only; the server remains responsible for real
/// validation.
abstract final class CredentialValidator {
  /// Backend contract: count Unicode characters, minimum 8 (DECISIONS.md).
  static const minimumPasswordLength = 8;

  static CredentialIssue? checkName(String value) =>
      value.trim().isEmpty ? CredentialIssue.nameMissing : null;

  /// Accepts the exact email and Nepali-mobile forms normalized for the API.
  static CredentialIssue? checkIdentifier(String value) {
    if (value.trim().isEmpty) return CredentialIssue.identifierMissing;
    return IdentifierNormalizer.normalize(value) is InvalidIdentifier
        ? CredentialIssue.identifierInvalid
        : null;
  }

  /// Registration email: must be an email, not a mobile number.
  static CredentialIssue? checkEmail(String value) {
    if (value.trim().isEmpty) return CredentialIssue.emailMissing;
    return IdentifierNormalizer.normalize(value) is EmailIdentifier
        ? null
        : CredentialIssue.emailInvalid;
  }

  /// Registration mobile: must be a mobile number the API accepts.
  static CredentialIssue? checkMobile(String value) {
    if (value.trim().isEmpty) return CredentialIssue.mobileMissing;
    return !value.contains('@') &&
            IdentifierNormalizer.normalize(value) is MobileIdentifier
        ? null
        : CredentialIssue.mobileInvalid;
  }

  /// The second password field must repeat the first exactly.
  static CredentialIssue? checkConfirmPassword(
    String password,
    String confirm,
  ) => password == confirm ? null : CredentialIssue.passwordMismatch;

  /// For signing in: any existing password is accepted as typed.
  static CredentialIssue? checkPassword(String value) =>
      value.isEmpty ? CredentialIssue.passwordMissing : null;

  /// For a new password (registration or reset).
  static CredentialIssue? checkNewPassword(String value) {
    if (value.isEmpty) return CredentialIssue.passwordMissing;
    return value.runes.length < minimumPasswordLength
        ? CredentialIssue.passwordTooShort
        : null;
  }

  static CredentialIssue? checkCode(String value) {
    final code = value.trim();
    if (code.isEmpty) return CredentialIssue.codeMissing;
    return RegExp(r'^\d{6}$').hasMatch(code)
        ? null
        : CredentialIssue.codeInvalid;
  }

  static bool isEmail(String identifier) => identifier.contains('@');

  /// Hides the middle digits of a mobile number, as the Figma review screen
  /// does ("98••••1234"); email addresses are shown as typed.
  static String displayIdentifier(String identifier) {
    final trimmed = identifier.trim();
    if (isEmail(trimmed)) return trimmed;
    final digits = trimmed.replaceAll(RegExp(r'[\s-]'), '');
    if (digits.length <= 6) return digits;
    return '${digits.substring(0, 2)}'
        '${'•' * (digits.length - 6)}'
        '${digits.substring(digits.length - 4)}';
  }
}
