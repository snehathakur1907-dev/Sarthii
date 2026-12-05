import '../models/saved_place.dart';
import '../models/user_role.dart';

/// Names and paths for the routes that currently have working views.
abstract final class AppRouteNames {
  static const foundation = 'foundation';
  static const navigationCheck = 'navigationCheck';
  static const componentGallery = 'componentGallery';
  static const welcome = 'welcome';
  static const roleChoice = 'roleChoice';
}

/// Account screens live under `/auth/<role>/...` and share one layout per
/// step for Traveller and Caretaker (FD7).
enum AuthStep {
  signIn('sign-in'),
  signInFailed('sign-in-failed'),
  register('register'),
  registerReview('register/check'),
  registered('registered'),
  forgotPassword('forgot-password'),
  resetCode('reset-code'),
  newPassword('new-password'),
  passwordChanged('password-changed');

  const AuthStep(this.segment);

  final String segment;
}

/// A feature with its own path segment under `/<role>/not-ready/`.
abstract interface class FeatureSegment {
  String get segment;
}

/// Situations the traveller can ask for help with (3H.1).
enum AssistKind implements FeatureSegment {
  lost('lost'),
  missedStop('missed-stop'),
  cannotFind('cannot-find'),
  needHelp('need-help');

  const AssistKind(this.segment);

  @override
  final String segment;
}

abstract final class AppRoutePaths {
  /// Entry point: redirects to Welcome, or to the signed-in placeholder home.
  static const root = '/';

  /// Phase 1C verification views; registered in debug builds only.
  static const foundation = '/debug/foundation';
  static const navigationCheck = '/debug/navigation-check';

  static const welcome = '/welcome';
  static const roleChoice = '/choose-role';

  static String auth(UserRole role, AuthStep step) =>
      '/auth/${role.name}/${step.segment}';

  static final travellerSignIn = auth(UserRole.traveller, AuthStep.signIn);
  static final caretakerSignIn = auth(UserRole.caretaker, AuthStep.signIn);

  /// Role home: D01 for travellers; C06 for caretakers (which shows the
  /// chosen traveller, or the list to choose from).
  static String home(UserRole role) => '/${role.name}/home';

  /// J01 route choice for one of the traveller's saved places (3G.1).
  static String travellerDestination(String placeId) =>
      '/traveller/places/${Uri.encodeComponent(placeId)}';

  /// A category containing more than one saved destination.
  static String travellerPlaceGroup(PlaceKind kind) =>
      '/traveller/place-groups/${kind.name}';

  /// J02 overview of one route to that place.
  static String travellerRoute(String placeId, String routeId) =>
      '${travellerDestination(placeId)}/routes/${Uri.encodeComponent(routeId)}';

  /// The journey in progress (steps, then arrival) and practice mode (3G.2).
  static const travellerJourney = '/traveller/journey';
  static const travellerPractice = '/traveller/practice';

  /// "End this trip?" (extra: `EndTripNext`) and journey sharing (3G.3).
  static const travellerJourneyEnd = '/traveller/journey/end';
  static const travellerJourneySharing = '/traveller/journey/sharing';

  /// N01 "Choose a new place".
  static const travellerNewPlace = '/traveller/new-place';

  /// N02 ask the caretaker for a place; N03 only after the service confirms.
  static const travellerPlaceRequest = '/traveller/new-place/request';
  static const travellerPlaceRequestSent = '/traveller/new-place/request/sent';

  /// L01 "My profile".
  static const travellerProfile = '/traveller/profile';

  /// Y01 recent trips and Y02 one trip.
  static const travellerTrips = '/traveller/trips';
  static String travellerTrip(String tripId) =>
      '/traveller/trips/${Uri.encodeComponent(tripId)}';

  /// L03 linking code, L06 approve, T10 sharing consent, L07 linked and
  /// the declined result (3F).
  static const travellerLink = '/traveller/link';
  static String travellerLinkRequest(String linkId) =>
      '/traveller/link/requests/${Uri.encodeComponent(linkId)}';
  static String travellerShareConsent(String linkId) =>
      '${travellerLinkRequest(linkId)}/share';
  static const travellerLinked = '/traveller/link/linked';
  static const travellerLinkDeclined = '/traveller/link/declined';

  /// L08 a linked caretaker, the unlink confirmation and result (3F.2).
  static String travellerCaretaker(String caretakerId) =>
      '/traveller/caretakers/${Uri.encodeComponent(caretakerId)}';
  static String travellerUnlink(String caretakerId) =>
      '${travellerCaretaker(caretakerId)}/unlink';
  static const travellerUnlinked = '/traveller/unlinked';

  /// H02 help, the assistance screen for one situation and H06 sent (3H.1).
  /// General help before sign-in (3I.2A): guidance only, no account data
  /// and nothing sent. [role] (from an account screen) adds "Back to sign
  /// in" and "Forgot password?".
  static const generalHelp = '/help';
  static String generalHelpFor(UserRole role) =>
      '$generalHelp?role=${role.name}';

  /// Caretaker guidance opened by HELP (3I.2A); sends nothing.
  static const caretakerHelp = '/caretaker/help';

  static const travellerHelp = '/traveller/help';
  static String travellerAssist(AssistKind kind) =>
      '/traveller/help/${kind.segment}';
  static const travellerHelpSent = '/traveller/help/sent';

  /// Calling a linked person (3H.2): the traveller picks a caretaker when
  /// several are linked; the caretaker calls the chosen traveller.
  static const travellerCall = '/traveller/call';
  static String travellerCallCaretaker(String caretakerId) =>
      '/traveller/call/${Uri.encodeComponent(caretakerId)}';
  static const caretakerCall = '/caretaker/call';
  static String caretakerCallForAlert(String alertId) =>
      '$caretakerCall?alert=${Uri.encodeQueryComponent(alertId)}';

  /// L02 caretaker profile and C07 caretaker tools.
  static const caretakerProfile = '/caretaker/profile';
  static const caretakerTools = '/caretaker/tools';

  /// C12 saved places of the chosen traveller, C13 add, C14 check, C15
  /// saved; X01 edit, X02 remove, X03 removed, X10 updated (3E.2).
  static const caretakerPlaces = '/caretaker/places';
  static const caretakerNewPlace = '/caretaker/places/new';
  static String caretakerNewPlaceForRequest(String requestId) =>
      '$caretakerNewPlace?request=${Uri.encodeQueryComponent(requestId)}';
  static const caretakerCheckPlace = '/caretaker/places/new/check';
  static const caretakerPlaceSaved = '/caretaker/places/saved';
  static const caretakerPlaceUpdated = '/caretaker/places/updated';
  static const caretakerPlaceRemoved = '/caretaker/places/removed';
  static String caretakerEditPlace(String placeId) =>
      '/caretaker/places/${Uri.encodeComponent(placeId)}';
  static String caretakerRemovePlace(String placeId) =>
      '${caretakerEditPlace(placeId)}/remove';

  /// Incoming place requests from all linked travellers (3E.2).
  static const caretakerRequests = '/caretaker/requests';
  static const caretakerRequestClosed = '/caretaker/requests/closed';
  static String caretakerRequest(String requestId) =>
      '/caretaker/requests/${Uri.encodeComponent(requestId)}';
  static String caretakerCloseRequest(String requestId) =>
      '${caretakerRequest(requestId)}/close';

  /// C08 journey progress, alerts (list, C09 detail, C10 seen) and C17/C18
  /// journey history of the chosen traveller (3E.3).
  static const caretakerJourney = '/caretaker/journey';
  static const caretakerAlerts = '/caretaker/alerts';
  static const caretakerAlertSeen = '/caretaker/alerts/seen';
  static String caretakerAlert(String alertId) =>
      '/caretaker/alerts/${Uri.encodeComponent(alertId)}';
  static const caretakerHistory = '/caretaker/history';
  static String caretakerTrip(String tripId) =>
      '/caretaker/history/${Uri.encodeComponent(tripId)}';

  /// L04 enter a traveller's code and L05 request sent (3F).
  static const caretakerLink = '/caretaker/link';
  static const caretakerLinkSent = '/caretaker/link/sent';

  /// L08 a linked traveller, the unlink confirmation and result (3F.2).
  static String caretakerTraveller(String travellerId) =>
      '/caretaker/travellers/${Uri.encodeComponent(travellerId)}';
  static String caretakerUnlink(String travellerId) =>
      '${caretakerTraveller(travellerId)}/unlink';
  static const caretakerUnlinked = '/caretaker/unlinked';

  /// Connected-account pages for [role]'s side of a link.
  static String connectedAccount(UserRole role, String otherId) =>
      role == UserRole.traveller
      ? travellerCaretaker(otherId)
      : caretakerTraveller(otherId);
  static String unlink(UserRole role, String otherId) =>
      role == UserRole.traveller
      ? travellerUnlink(otherId)
      : caretakerUnlink(otherId);
  static String unlinked(UserRole role) =>
      role == UserRole.traveller ? travellerUnlinked : caretakerUnlinked;
  static String profile(UserRole role) =>
      role == UserRole.traveller ? travellerProfile : caretakerProfile;

  /// Settings (3H.3): E01 / C19, E08 language, E02 text size, E07 sign out;
  /// traveller journey sharing (E04) and caretakers (E03); caretaker SMS
  /// (C20–C22).
  static String settings(UserRole role) => '/${role.name}/settings';
  static String settingsLanguage(UserRole role) => '${settings(role)}/language';
  static String settingsTextSize(UserRole role) =>
      '${settings(role)}/text-size';
  static String signOut(UserRole role) => '/${role.name}/sign-out';
  static const travellerSharingSettings = '/traveller/settings/sharing';
  static const travellerCaretakers = '/traveller/settings/caretakers';
  static const caretakerSms = '/caretaker/settings/sms';

  /// Debug builds only (FD19).
  static const componentGallery = '/debug/components';
}
