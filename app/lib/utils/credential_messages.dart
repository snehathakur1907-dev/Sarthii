import '../l10n/generated/app_localizations.dart';
import 'credential_validator.dart';

/// Friendly, localized text for a validation problem.
String? credentialMessage(AppLocalizations l10n, CredentialIssue? issue) {
  final count = '${CredentialValidator.minimumPasswordLength}';
  return switch (issue) {
    CredentialIssue.nameMissing => l10n.nameMissing,
    CredentialIssue.identifierMissing => l10n.identifierMissing,
    CredentialIssue.identifierInvalid => l10n.identifierInvalid,
    CredentialIssue.emailMissing => l10n.emailMissing,
    CredentialIssue.emailInvalid => l10n.emailInvalid,
    CredentialIssue.mobileMissing => l10n.mobileMissing,
    CredentialIssue.mobileInvalid => l10n.mobileInvalid,
    CredentialIssue.passwordMissing => l10n.passwordMissing,
    CredentialIssue.passwordTooShort => l10n.passwordTooShort(count),
    CredentialIssue.passwordMismatch => l10n.passwordMismatch,
    CredentialIssue.codeMissing => l10n.codeMissing,
    CredentialIssue.codeInvalid => l10n.codeFormatInvalid,
    null => null,
  };
}
