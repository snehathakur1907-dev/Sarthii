import '../models/account_link.dart';
import '../models/signed_in_account.dart';
import 'caretaker_link_service.dart';
import 'linked_traveller_service.dart';

sealed class LinkCodeResult {
  const LinkCodeResult();
}

final class LinkCodeCreated extends LinkCodeResult {
  const LinkCodeCreated(this.code);

  final LinkCode code;
}

/// Only a signed-in traveller can make a code.
final class LinkCodeNotAllowed extends LinkCodeResult {
  const LinkCodeNotAllowed();
}

final class LinkCodeUnavailable extends LinkCodeResult {
  const LinkCodeUnavailable();
}

/// Too many new codes in a short time (backend 429
/// `LINK_CODE_GENERATION_RATE_LIMITED`); the screen asks the person to wait,
/// with no countdown.
final class LinkCodeRateLimited extends LinkCodeResult {
  const LinkCodeRateLimited();
}

sealed class LinkRequestResult {
  const LinkRequestResult();
}

/// The request is waiting for the traveller; it gives no access yet.
final class LinkRequestSent extends LinkRequestResult {
  const LinkRequestSent(this.link);

  final AccountLink link;
}

/// No such code (or not a code at all).
final class LinkCodeInvalid extends LinkRequestResult {
  const LinkCodeInvalid();
}

final class LinkCodeExpired extends LinkRequestResult {
  const LinkCodeExpired();
}

final class LinkCodeAlreadyUsed extends LinkRequestResult {
  const LinkCodeAlreadyUsed();
}

/// This caretaker already asked this traveller and is waiting.
final class LinkAlreadyPending extends LinkRequestResult {
  const LinkAlreadyPending(this.travellerName);

  final String travellerName;
}

final class LinkAlreadyActive extends LinkRequestResult {
  const LinkAlreadyActive(this.travellerName);

  final String travellerName;
}

/// Wrong role or the same account on both sides.
final class LinkRequestNotAllowed extends LinkRequestResult {
  const LinkRequestNotAllowed();
}

final class LinkRequestUnavailable extends LinkRequestResult {
  const LinkRequestUnavailable();
}

/// Too many tries with wrong codes (backend 429
/// `LINK_CODE_SUBMISSION_RATE_LIMITED`); no countdown is shown.
final class LinkRequestRateLimited extends LinkRequestResult {
  const LinkRequestRateLimited();
}

sealed class LinkDecisionResult {
  const LinkDecisionResult();
}

final class LinkApproved extends LinkDecisionResult {
  const LinkApproved(this.link);

  final AccountLink link;
}

final class LinkDeclined extends LinkDecisionResult {
  const LinkDeclined(this.link);

  final AccountLink link;
}

/// No pending request with this id for this traveller.
final class LinkDecisionNotPending extends LinkDecisionResult {
  const LinkDecisionNotPending();
}

final class LinkDecisionUnavailable extends LinkDecisionResult {
  const LinkDecisionUnavailable();
}

sealed class UnlinkResult {
  const UnlinkResult();
}

/// The link is gone: the caretaker has no access from now on.
final class Unlinked extends UnlinkResult {
  const Unlinked(this.link);

  final AccountLink link;
}

/// There is no active link between this account and the other one.
final class UnlinkNotLinked extends UnlinkResult {
  const UnlinkNotLinked();
}

final class UnlinkUnavailable extends UnlinkResult {
  const UnlinkUnavailable();
}

sealed class ContactResult {
  const ContactResult();
}

/// The other person's mobile number, for an active link only.
final class ContactNumber extends ContactResult {
  const ContactNumber(this.phoneNumber);

  final String phoneNumber;
}

/// Linked, but the other person signed up without a mobile number.
final class ContactNoNumber extends ContactResult {
  const ContactNoNumber();
}

/// Contact permission or availability could not be checked right now.
final class ContactUnavailable extends ContactResult {
  const ContactUnavailable();
}

/// No active link with that person (never linked, or unlinked).
final class ContactNotLinked extends ContactResult {
  const ContactNotLinked();
}

/// The one source of caretaker–traveller relationships (3F).
///
/// It also answers the older read-only interfaces, so traveller profiles,
/// caretaker dashboards and every authorization check read the same links.
/// Only active links count there. A code alone never grants access: the
/// traveller must approve the request it creates. No endpoints are assumed.
abstract interface class AccountLinkService
    implements LinkedTravellerService, CaretakerLinkService {
  /// True when links exist only inside this app session on this phone (the
  /// temporary mock); screens then say so instead of implying that another
  /// phone can take part.
  bool get isLocalOnly;

  /// Makes a new code for [traveller], replacing any unused one.
  Future<LinkCodeResult> createCode(SignedInAccount traveller);

  /// The traveller's unused code, or null; it may have expired.
  Future<LinkCode?> currentCode(String travellerId);

  Future<LinkRequestResult> requestLink({
    required SignedInAccount caretaker,
    required String code,
  });

  /// Requests waiting for this traveller's decision.
  Future<List<AccountLink>> pendingForTraveller(String travellerId);

  /// This caretaker's requests that are waiting or were declined.
  Future<List<AccountLink>> requestsFromCaretaker(String caretakerId);

  Future<LinkDecisionResult> approve({
    required SignedInAccount traveller,
    required String linkId,
  });

  Future<LinkDecisionResult> decline({
    required SignedInAccount traveller,
    required String linkId,
  });

  /// The caretaker withdraws their own still-pending request.
  Future<LinkDecisionResult> cancelRequest({
    required SignedInAccount caretaker,
    required String requestId,
  });

  /// Ends [account]'s own active link with [otherId] (a caretaker id for a
  /// traveller, a traveller id for a caretaker). Either side may unlink;
  /// nobody else can. Other links and both accounts' own data are kept.
  Future<UnlinkResult> unlink({
    required SignedInAccount account,
    required String otherId,
  });

  /// The phone number of [otherId] for [account], checked against the
  /// active links on every call (3H.2). Numbers are never invented.
  Future<ContactResult> contactFor({
    required SignedInAccount account,
    required String otherId,
  });
}
