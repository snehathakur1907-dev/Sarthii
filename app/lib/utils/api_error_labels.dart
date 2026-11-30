import '../l10n/generated/app_localizations.dart';
import '../services/api_failure.dart';

/// Friendly, localized wording for an [ApiErrorKind]. Services usually show
/// a more specific message; this is the general fallback. Never shows the
/// server's own message.
String apiErrorMessage(AppLocalizations l10n, ApiErrorKind kind) =>
    switch (kind) {
      ApiErrorKind.timeout => l10n.apiErrorTimeout,
      ApiErrorKind.noConnection => l10n.apiErrorNoConnection,
      ApiErrorKind.unauthorized => l10n.apiErrorSignInAgain,
      ApiErrorKind.forbidden => l10n.apiErrorNotAllowed,
      ApiErrorKind.notFound => l10n.apiErrorNotFound,
      ApiErrorKind.conflict => l10n.apiErrorConflict,
      ApiErrorKind.invalidInput => l10n.apiErrorInvalidInput,
      ApiErrorKind.rateLimited => l10n.apiErrorTooManyTries,
      ApiErrorKind.serviceUnavailable => l10n.apiErrorServiceUnavailable,
      ApiErrorKind.serviceFailed => l10n.apiErrorServiceFailed,
      ApiErrorKind.cancelled => l10n.apiErrorCancelled,
      ApiErrorKind.unknown => l10n.apiErrorUnknown,
    };
