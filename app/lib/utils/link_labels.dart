import '../l10n/generated/app_localizations.dart';
import '../models/account_link.dart';

/// The traveller's name on a link, or "Traveller" when they gave none.
String linkTravellerName(AppLocalizations l10n, AccountLink link) =>
    link.travellerName.trim().isEmpty
    ? l10n.roleTravellerLabel
    : link.travellerName.trim();

/// The caretaker's name on a link, or "Caretaker" when they gave none.
String linkCaretakerName(AppLocalizations l10n, AccountLink link) =>
    link.caretakerName.trim().isEmpty
    ? l10n.roleCaretakerLabel
    : link.caretakerName.trim();
