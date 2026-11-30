import '../l10n/generated/app_localizations.dart';
import 'credential_validator.dart';

/// Friendly, localized text for a validation problem.
String? credentialMessage(AppLocalizations l10n, CredentialIssue? issue) {
  final count = '${CredentialValidator.minimumPasswordLength}';
  return switch (issue) {
    CredentialIssue.nameMissing => l10n.nameMissing,
    CredentialIssue.identifierMissing => l10n.identifierMissing,
    CredentialIssue.identifierInvalid => l10n.identifierInvalid,
    CredentialIssue.passwordMissing => l10n.passwordMissing,
    CredentialIssue.passwordTooShort => l10n.passwordTooShort(count),
    CredentialIssue.codeMissing => l10n.codeMissing,
    null => null,
  };
}
