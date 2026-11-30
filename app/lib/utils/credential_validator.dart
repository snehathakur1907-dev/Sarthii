import 'identifier_normalizer.dart';

/// Problems found before an account request is sent.
enum CredentialIssue {
  nameMissing,
  identifierMissing,
  identifierInvalid,
  passwordMissing,
  passwordTooShort,
  codeMissing,
}

/// Client-side checks only; the server remains responsible for real
/// validation.
abstract final class CredentialValidator {
  /// Backend Phase 4 contract: count Unicode characters, minimum 15.
  static const minimumPasswordLength = 15;

  static CredentialIssue? checkName(String value) =>
      value.trim().isEmpty ? CredentialIssue.nameMissing : null;

  /// Accepts the exact email and Nepali-mobile forms normalized for the API.
  static CredentialIssue? checkIdentifier(String value) {
    if (value.trim().isEmpty) return CredentialIssue.identifierMissing;
    return IdentifierNormalizer.normalize(value) is InvalidIdentifier
        ? CredentialIssue.identifierInvalid
        : null;
  }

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

  static CredentialIssue? checkCode(String value) =>
      value.trim().isEmpty ? CredentialIssue.codeMissing : null;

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
