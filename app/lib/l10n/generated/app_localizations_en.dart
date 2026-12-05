// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get sarthiBrand => 'SARTHI';

  @override
  String get travelGuideTagline => 'Your Travel Guide';

  @override
  String get applicationFoundation => 'Application foundation';

  @override
  String get logoSemantics => 'Sarthi logo: route line with two pins';

  @override
  String get nextAction => 'Next';

  @override
  String get namedRouteAction => 'By name';

  @override
  String get routeIconLabel => 'Route';

  @override
  String get navigationCheckTitle => 'Navigation check';

  @override
  String get routesConnected => 'Routes are connected.';

  @override
  String get pageUnavailable => 'Page unavailable';

  @override
  String get returnToFoundation => 'Return to the Sarthi foundation.';

  @override
  String get homeAction => 'Home';

  @override
  String get backAction => 'Back';

  @override
  String get languageLabel => 'Language';

  @override
  String get englishOption => 'English';

  @override
  String get nepaliOption => 'नेपाली';

  @override
  String selectedLanguage(String language) {
    return 'Selected language: $language';
  }

  @override
  String get languageSaveFailed =>
      'Language could not be saved. Choose it again to retry.';

  @override
  String get headerWordmark => 'Sarthi';

  @override
  String get languageSwitchLabel => 'EN / नेपाली';

  @override
  String get languageSwitchSemantics => 'Change language';

  @override
  String get listenAction => 'Listen';

  @override
  String get helpAction => 'HELP';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get artworkPlace => 'Map pin';

  @override
  String get artworkBus => 'Blue microbus';

  @override
  String get artworkDone => 'Gold star';

  @override
  String get artworkHelp => 'Warning sign';

  @override
  String get artworkHome => 'Home';

  @override
  String get artworkCentre => 'Centre';

  @override
  String get artworkMarket => 'Market';

  @override
  String get artworkWalk => 'Walking person';

  @override
  String get artworkTraveller => 'Traveller';

  @override
  String get artworkCaretaker => 'Caretaker';

  @override
  String get artworkPhone => 'Phone';

  @override
  String get galleryOpenAction => 'Component gallery';

  @override
  String get galleryTitle => 'Component gallery';

  @override
  String get galleryButtons => 'Buttons';

  @override
  String get galleryFields => 'Fields';

  @override
  String get galleryIllustrations => 'Pictures';

  @override
  String get gallerySteps => 'Step labels';

  @override
  String get galleryPeople => 'Linked people';

  @override
  String get galleryPrimarySample => 'Start trip';

  @override
  String get galleryRouteSample => 'Easy route';

  @override
  String get galleryRouteDetail => 'Sample route detail';

  @override
  String get galleryFieldLabel => 'Email or mobile';

  @override
  String get galleryPasswordLabel => 'Password';

  @override
  String get galleryErrorSample => 'Please check this and try again.';

  @override
  String get gallerySampleName => 'Sample person';

  @override
  String get gallerySampleStatus => 'Linked (sample data)';

  @override
  String get galleryNoAction => 'No action yet';

  @override
  String get galleryTemporaryNote =>
      'Grey icons are temporary until the original artwork is approved.';

  @override
  String stepIndicator(String current, String total) {
    return 'STEP $current OF $total';
  }

  @override
  String stepIndicatorSemantics(String current, String total) {
    return 'Step $current of $total';
  }

  @override
  String galleryLastAction(String action) {
    return 'Last action: $action';
  }

  @override
  String get roleTravellerCard => 'Traveller';

  @override
  String get roleCaretakerCard => 'Caretaker';

  @override
  String get newPlaceCard => 'New place';

  @override
  String get galleryRoles => 'Role cards';

  @override
  String get galleryDestinations => 'Destination cards';

  @override
  String get gallerySampleHome => 'Home';

  @override
  String get gallerySampleCentre => 'Work / Centre';

  @override
  String get gallerySampleMarket => 'Market';

  @override
  String get welcomeStartAction => 'Start';

  @override
  String get roleChoiceTitle => 'Who are you?';

  @override
  String get iAmTravellingAction => 'I am travelling';

  @override
  String get iAmCaretakerAction => 'I am a caretaker';

  @override
  String get travellerSignInTitle => 'Traveller sign in';

  @override
  String get caretakerSignInTitle => 'Caretaker sign in';

  @override
  String get signInIntro => 'Enter your details to continue.';

  @override
  String get identifierLabel => 'Email or mobile number';

  @override
  String get identifierHint => 'Enter email or mobile';

  @override
  String get emailLabel => 'Email';

  @override
  String get emailHint => 'Enter your email';

  @override
  String get mobileLabel => 'Mobile number';

  @override
  String get mobileHint => 'For example 98XXXXXXXX';

  @override
  String get confirmPasswordLabel => 'Confirm password';

  @override
  String get emailMissing => 'Please enter your email.';

  @override
  String get emailInvalid => 'Please check your email.';

  @override
  String get mobileMissing => 'Please enter your mobile number.';

  @override
  String get mobileInvalid => 'Please check your mobile number.';

  @override
  String get passwordMismatch => 'The two passwords are not the same.';

  @override
  String get passwordLabel => 'Password';

  @override
  String get loginAction => 'Login to Sarthi';

  @override
  String get backToRoleAction => 'Back to role selection';

  @override
  String get identifierMissing => 'Please enter your email or mobile number.';

  @override
  String get identifierInvalid => 'Please check your email or mobile number.';

  @override
  String get passwordMissing => 'Please enter your password.';

  @override
  String get signInUnavailable =>
      'Sign in is not working right now. Please try again later.';

  @override
  String get signInRateLimited =>
      'There have been too many sign-in tries. Please wait a while, then try again.';

  @override
  String get signInUseTraveller =>
      'These details belong to a traveller account. Go back and choose Traveller.';

  @override
  String get signInUseCaretaker =>
      'These details belong to a caretaker account. Go back and choose Caretaker.';

  @override
  String get openWelcomeAction => 'Welcome screen';

  @override
  String get forgotPasswordAction => 'Forgot password?';

  @override
  String get createAccountAction => 'Create account';

  @override
  String get signInFailedTitle => 'Try your password again';

  @override
  String get signInFailedMessage =>
      'That email, mobile number or password did not match.';

  @override
  String get tryAgainAction => 'Try again';

  @override
  String get registerTravellerTitle => 'Create your account';

  @override
  String get registerCaretakerTitle => 'Caretaker account';

  @override
  String get registerIntro =>
      'Enter your name, email, mobile number and a password.';

  @override
  String get nameLabel => 'Name';

  @override
  String passwordRule(String count) {
    return 'Use at least $count characters.';
  }

  @override
  String get continueAction => 'Continue';

  @override
  String get nameMissing => 'Please enter your name.';

  @override
  String passwordTooShort(String count) {
    return 'Please use at least $count characters.';
  }

  @override
  String get passwordTooLong =>
      'This password is too long. Use a passphrase that is no more than 72 bytes.';

  @override
  String get passwordCompromised =>
      'This password is widely known and is not safe. Please choose a different passphrase.';

  @override
  String get reviewTitle => 'Check your details';

  @override
  String reviewName(String name) {
    return 'Name: $name';
  }

  @override
  String reviewEmail(String value) {
    return 'Email: $value';
  }

  @override
  String reviewMobile(String value) {
    return 'Mobile: $value';
  }

  @override
  String get reviewPassword => 'Password: ••••••••';

  @override
  String get editDetailsAction => 'Edit details';

  @override
  String get registerDuplicate =>
      'An account with this email or mobile number already exists. Try signing in.';

  @override
  String get registerUnavailable =>
      'Your account could not be created right now. Please try again later.';

  @override
  String get registerInvalidDetails =>
      'Some details were not accepted. Choose Edit details and check your email, mobile number and password.';

  @override
  String get registeredTitle => 'Your account is ready';

  @override
  String get registeredMessage =>
      'You can now sign in with your email or mobile number and password.';

  @override
  String get signInAction => 'Sign in';

  @override
  String get resetTitle => 'Reset your password';

  @override
  String get resetIntro => 'Enter the registered email for your account.';

  @override
  String get sendCodeAction => 'Send reset code';

  @override
  String get resetUnavailable =>
      'Password reset is not available right now. No code was sent. Please try again later.';

  @override
  String get codeTitlePhone => 'Check your phone';

  @override
  String get codeTitleEmail => 'Check your email';

  @override
  String get codeIntro =>
      'If this email is registered and the message was accepted, enter the 6-digit code from the email.';

  @override
  String get codeLabel => 'Code';

  @override
  String get codeMissing => 'Please enter the code.';

  @override
  String get codeFormatInvalid => 'Enter all 6 digits from the email.';

  @override
  String get codeInvalid =>
      'That code did not match. Please check it and try again.';

  @override
  String get resendCodeAction => 'Send a new code';

  @override
  String get codeResent => 'A new code was requested.';

  @override
  String get codeExpired =>
      'That code has expired. Send a new code and try again.';

  @override
  String get codeAttemptsExceeded =>
      'There were too many incorrect tries. Send a new code to continue.';

  @override
  String get resetRateLimited => 'Please wait before asking for another code.';

  @override
  String get resetAuthorizationExpired =>
      'This reset has expired or was already used. Start again to get a new code.';

  @override
  String resendCodeCountdown(String count) {
    return 'Send a new code in ${count}s';
  }

  @override
  String get newPasswordTitle => 'Create a new password';

  @override
  String get newPasswordIntro => 'Choose a password you can remember.';

  @override
  String get newPasswordLabel => 'New password';

  @override
  String get passwordChangedTitle => 'Password changed';

  @override
  String get passwordChangedMessage =>
      'You can now sign in with your new password.';

  @override
  String get signOutAction => 'Sign out';

  @override
  String get pageUnavailableMessage => 'This page could not be opened.';

  @override
  String get travellerHomeTitle => 'Where are you going?';

  @override
  String greeting(String name) {
    return 'Hello, $name.';
  }

  @override
  String get greetingNoName => 'Hello.';

  @override
  String get placeHome => 'Home';

  @override
  String get placeCentre => 'Work / Centre';

  @override
  String get placeMarket => 'Market';

  @override
  String get placeOther => 'Saved place';

  @override
  String get recentTripsAction => 'Recent trips';

  @override
  String get settingsAction => 'Settings';

  @override
  String get placesLoading => 'Loading your places…';

  @override
  String get placesLoadFailed =>
      'Your places could not be loaded. Please try again.';

  @override
  String get noSavedPlaces =>
      'You have no saved places yet. Your caretaker can add them.';

  @override
  String goingToTitle(String place) {
    return 'Going to $place';
  }

  @override
  String get placeNotFoundTitle => 'Place not found';

  @override
  String get placeNotFound => 'This place is not in your saved places.';

  @override
  String get newPlaceTitle => 'Choose a new place';

  @override
  String get newPlaceMessage =>
      'Your caretaker can help save a familiar place.';

  @override
  String get askCaretakerPlaceAction => 'Ask your caretaker to add a place';

  @override
  String placeRequestTitle(String name) {
    return 'Ask $name for a place';
  }

  @override
  String placeRequestMessage(String name) {
    return 'Send a request to $name.';
  }

  @override
  String get sendRequestAction => 'Send request';

  @override
  String get cancelAction => 'Cancel';

  @override
  String get placeRequestSentTitle => 'Request sent';

  @override
  String placeRequestSentMessage(String name) {
    return '$name can now see your request to add a place.';
  }

  @override
  String get backHomeAction => 'Back home';

  @override
  String get placeRequestPendingTitle => 'Request already sent';

  @override
  String placeRequestPendingMessage(String name) {
    return 'You have already asked $name for a place. Please wait for them to add it.';
  }

  @override
  String get noCaretakerTitle => 'No caretaker linked';

  @override
  String get noCaretakerMessage =>
      'To ask for a new place, you need a linked caretaker. You can link one from your profile.';

  @override
  String get placeRequestUnavailable =>
      'Your request could not be sent right now. Please try again later.';

  @override
  String get loadingMessage => 'Loading…';

  @override
  String get loadFailed => 'This could not be loaded. Please try again.';

  @override
  String get noTripsYet =>
      'You have no trips yet. Your finished trips will appear here.';

  @override
  String tripRoute(String from, String to) {
    return '$from → $to';
  }

  @override
  String get tripArrived => 'Arrived';

  @override
  String get tripEndedEarly => 'Ended early';

  @override
  String get today => 'Today';

  @override
  String get yesterday => 'Yesterday';

  @override
  String tripSummary(String day, String outcome) {
    return '$day · $outcome';
  }

  @override
  String tripTimes(String day, String start, String end) {
    return '$day · $start–$end';
  }

  @override
  String repeatTripAction(String place) {
    return 'Repeat $place trip';
  }

  @override
  String get viewLastTripAction => 'View last trip';

  @override
  String get tripCompletedTitle => 'Trip completed';

  @override
  String get tripEndedTitle => 'Trip ended';

  @override
  String get tripNotFoundTitle => 'Trip not found';

  @override
  String get tripNotFound => 'This trip is not in your recent trips.';

  @override
  String get profileTitle => 'My profile';

  @override
  String get roleTravellerLabel => 'Traveller';

  @override
  String accountNameRole(String name, String role) {
    return '$name • $role';
  }

  @override
  String accountMobile(String value) {
    return 'Mobile: $value';
  }

  @override
  String accountEmail(String value) {
    return 'Email: $value';
  }

  @override
  String get linkedCaretakersTitle => 'Linked caretakers';

  @override
  String get noLinkedCaretakers => 'No caretakers are linked yet.';

  @override
  String get linkedStatus => 'Linked';

  @override
  String get linkCaretakerAction => 'Link a caretaker';

  @override
  String get backToHomeAction => 'Back to home';

  @override
  String get roleCaretakerLabel => 'Caretaker';

  @override
  String get caretakerHomeTitle => 'Your travellers';

  @override
  String get chooseTravellerTitle => 'Choose a traveller';

  @override
  String get chooseTravellerMessage => 'Choose a traveller to support.';

  @override
  String travellerJourneyTitle(String name) {
    return '$name’s journey';
  }

  @override
  String get noLinkedTravellers =>
      'No travellers are linked yet. Use Link a traveller to send a request.';

  @override
  String get viewProgressAction => 'View progress';

  @override
  String get alertsAction => 'Alerts';

  @override
  String get savedPlacesAction => 'Saved places';

  @override
  String get moreAction => 'More';

  @override
  String get changeTravellerAction => 'Choose another traveller';

  @override
  String get linkedTravellersTitle => 'Linked travellers';

  @override
  String get supportingNowStatus => 'Supporting now • Linked';

  @override
  String get linkTravellerAction => 'Link a traveller';

  @override
  String get backToJourneyAction => 'Back to journey';

  @override
  String get caretakerToolsTitle => 'Caretaker tools';

  @override
  String toolsForTraveller(String name) {
    return 'For $name';
  }

  @override
  String callTravellerAction(String name) {
    return 'Call $name';
  }

  @override
  String get journeyHistoryAction => 'Journey history';

  @override
  String get placeRequestsAction => 'Place requests';

  @override
  String get galleryMenuRows => 'Menu rows';

  @override
  String noPlacesForTraveller(String name) {
    return '$name has no saved places yet.';
  }

  @override
  String placesAccessDenied(String name) {
    return 'You are no longer linked to $name, so their places cannot be shown.';
  }

  @override
  String get backToDashboardAction => 'Back to dashboard';

  @override
  String get addPlaceAction => 'Add a place';

  @override
  String get placePictureLabel => 'Picture';

  @override
  String get placeKindOther => 'Other place';

  @override
  String get placeNameLabel => 'Short place name';

  @override
  String get placeNameHint => 'For example, Asan Market or Office A';

  @override
  String get placeNameMissing => 'Give this place a name.';

  @override
  String get placeNameTooLong => 'Use 40 characters or fewer.';

  @override
  String get chooseSavedPlaceTitle => 'Choose a place';

  @override
  String choosePlaceInCategory(String category) {
    return 'Choose which $category you want to visit.';
  }

  @override
  String numberedPlaceLabel(String category, String number) {
    return '$category $number';
  }

  @override
  String placeNameTaken(String place) {
    return 'There is already a place called $place.';
  }

  @override
  String get placeMapLater =>
      'Choosing the place on a map and the familiar route will be added in a later version.';

  @override
  String get checkPlaceTitle => 'Check the place';

  @override
  String get savePlaceAction => 'Save place';

  @override
  String get editAction => 'Edit';

  @override
  String placeSavedTitle(String place) {
    return '$place saved';
  }

  @override
  String placeSavedMessage(String name) {
    return 'The new place is ready for $name.';
  }

  @override
  String requestAnswered(String name) {
    return '$name’s request is answered.';
  }

  @override
  String get requestStillOpen =>
      'The place is saved, but the request is still open. You can close it from Place requests.';

  @override
  String get viewPlacesAction => 'View places';

  @override
  String editPlaceTitle(String place) {
    return 'Edit $place';
  }

  @override
  String get saveChangesAction => 'Save changes';

  @override
  String get removePlaceAction => 'Remove place';

  @override
  String get placeNoLongerSaved => 'This place is no longer saved.';

  @override
  String removePlaceTitle(String place) {
    return 'Remove $place?';
  }

  @override
  String removePlaceMessage(String name) {
    return 'This removes it from $name’s saved places.';
  }

  @override
  String get keepPlaceAction => 'Keep place';

  @override
  String get removeAction => 'Remove';

  @override
  String get placeRemovedTitle => 'Place removed';

  @override
  String placeRemovedMessage(String place, String name) {
    return '$place was removed from $name’s saved places.';
  }

  @override
  String get placeUpdatedTitle => 'Place updated';

  @override
  String placeUpdatedMessage(String name) {
    return 'Your changes are saved for $name.';
  }

  @override
  String get backToPlacesAction => 'Back to saved places';

  @override
  String placeChangeDenied(String name) {
    return 'You are no longer linked to $name. Nothing was changed.';
  }

  @override
  String get changeFailed => 'This could not be done. Please try again.';

  @override
  String get noPlaceRequests => 'There are no place requests right now.';

  @override
  String get placeRequestRowDetail => 'Asked for a new place';

  @override
  String placeRequestFromTitle(String name) {
    return 'Request from $name';
  }

  @override
  String placeRequestFromMessage(String name) {
    return '$name asked you to add a new place. Ask $name which place they need, then add it.';
  }

  @override
  String get closeRequestAction => 'Close request';

  @override
  String get closeRequestTitle => 'Close this request?';

  @override
  String closeRequestMessage(String name) {
    return '$name can ask again later. No message is sent to $name.';
  }

  @override
  String get keepRequestAction => 'Keep request';

  @override
  String get requestClosedTitle => 'Request closed';

  @override
  String requestClosedMessage(String name) {
    return '$name’s request is closed.';
  }

  @override
  String get backToRequestsAction => 'Back to place requests';

  @override
  String get requestNotOpen => 'This request is no longer open.';

  @override
  String get requestDenied =>
      'You are no longer linked to this traveller. Nothing was changed.';

  @override
  String notOnJourney(String name) {
    return '$name is not sharing a journey right now.';
  }

  @override
  String onJourneyTo(String place) {
    return 'On the way to $place';
  }

  @override
  String currentStepLine(String step) {
    return 'Now: $step';
  }

  @override
  String lastUpdateAt(String time) {
    return 'Last update: $time';
  }

  @override
  String journeyStale(String time) {
    return 'The last update was at $time. This may be out of date.';
  }

  @override
  String get newAlertNotice => 'There is a new alert.';

  @override
  String get alertsLoading => 'Checking alerts…';

  @override
  String get alertsUnavailableJourneyStillShown =>
      'Alerts are not available right now. Journey information is still shown.';

  @override
  String notLinkedCannotShow(String name) {
    return 'You are no longer linked to $name, so this cannot be shown.';
  }

  @override
  String get journeyProgressTitle => 'Journey progress';

  @override
  String get stepDone => 'Completed';

  @override
  String get stepNow => 'Now';

  @override
  String get stepNext => 'Next';

  @override
  String get stepLater => 'Then';

  @override
  String stepLine(String state, String step) {
    return '$state · $step';
  }

  @override
  String get checkAgainAction => 'Check again';

  @override
  String noAlerts(String name) {
    return 'There are no alerts for $name.';
  }

  @override
  String alertHelpTitle(String name) {
    return '$name needs help';
  }

  @override
  String alertLateTitle(String name) {
    return '$name said the bus is late';
  }

  @override
  String get alertStatusNew => 'New';

  @override
  String get alertStatusSeen => 'Seen';

  @override
  String alertWhenStatus(String when, String status) {
    return '$when · $status';
  }

  @override
  String alertNote(String note) {
    return '“$note”';
  }

  @override
  String alertLastStep(String step) {
    return 'Last step: $step';
  }

  @override
  String alertSent(String when) {
    return 'Sent: $when';
  }

  @override
  String get markSeenAction => 'Mark as seen';

  @override
  String get alertSeenTitle => 'Alert marked as seen';

  @override
  String alertSeenMessage(String name) {
    return 'Contact $name to help. $name is not told automatically yet.';
  }

  @override
  String get alertAlreadySeen => 'This alert was already marked as seen.';

  @override
  String get alertNotAvailable => 'This alert is no longer available.';

  @override
  String get backToAlertsAction => 'Back to alerts';

  @override
  String noTripsForTraveller(String name) {
    return '$name has no finished trips yet.';
  }

  @override
  String get tripNotInHistory =>
      'This trip is not in this traveller’s history.';

  @override
  String get linkCodeIntro => 'Give this code to a person you trust.';

  @override
  String get linkCodeLabel => 'Your short code';

  @override
  String linkCodeWorksUntil(String time) {
    return 'Works until $time. It can be used once.';
  }

  @override
  String get linkCodeExpired => 'This code has expired. Make a new one.';

  @override
  String get linkCodeExplain =>
      'Your caretaker enters this code in their caretaker account. They cannot see anything until you say yes.';

  @override
  String get linkLocalOnly =>
      'Test version: linking works only between accounts on this phone while the app is open.';

  @override
  String get newCodeAction => 'Make a new code';

  @override
  String get backToProfileAction => 'Back to profile';

  @override
  String get linkRequestsTitle => 'Requests to link';

  @override
  String get linkRequestRowStatus => 'Wants to link • Tap to answer';

  @override
  String get enterCodeIntro => 'Ask the traveller for their short code.';

  @override
  String get linkCodeFieldLabel => 'Linking code';

  @override
  String get sendLinkRequestAction => 'Send link request';

  @override
  String get linkCodeMissing => 'Enter the code.';

  @override
  String get linkCodeInvalid =>
      'This code is not right. Check it with the traveller.';

  @override
  String get linkCodeExpiredError =>
      'This code has expired. Ask the traveller for a new one.';

  @override
  String get linkCodeUsed =>
      'This code was already used. Ask the traveller for a new one.';

  @override
  String linkAlreadyPending(String name) {
    return 'You already asked $name. Wait for $name to answer.';
  }

  @override
  String linkAlreadyActive(String name) {
    return 'You are already linked to $name.';
  }

  @override
  String get linkNotAllowed => 'This code cannot be used with this account.';

  @override
  String get linkRequestSentTitle => 'Request sent';

  @override
  String linkRequestSentMessage(String name) {
    return 'Waiting for $name to approve your request. A code does not give access until the traveller approves.';
  }

  @override
  String get linkRequestsSentTitle => 'Requests you sent';

  @override
  String get linkWaitingStatus => 'Waiting for approval';

  @override
  String get linkDeclinedStatus => 'Not approved';

  @override
  String get approveCaretakerTitle => 'Approve caretaker?';

  @override
  String get approveCaretakerWants => 'Wants to support you on your journeys.';

  @override
  String get approveOnlyKnown => 'Only approve someone you know.';

  @override
  String get yesLinkAction => 'Yes, link caretaker';

  @override
  String get declineRequestAction => 'Decline request';

  @override
  String get linkRequestGone => 'This request is no longer waiting.';

  @override
  String shareWithTitle(String name) {
    return 'Share with $name?';
  }

  @override
  String shareIntro(String name) {
    return 'If you say yes, $name can:';
  }

  @override
  String get sharePlaces => 'see and change your saved places';

  @override
  String get shareTrips => 'see your finished trips';

  @override
  String get shareJourney =>
      'see your journey steps and live GPS location while you travel';

  @override
  String get shareAlerts => 'get your help alerts';

  @override
  String shareNot(String name) {
    return '$name cannot see your password. Location is shared only during journeys you choose to share.';
  }

  @override
  String get shareStopLater =>
      'Stopping sharing will be added in a later version.';

  @override
  String get yesShareAction => 'Yes, share';

  @override
  String get notNowAction => 'Not now';

  @override
  String get linkedTitle => 'Accounts linked';

  @override
  String linkedMessage(String name) {
    return '$name can now support you during journeys.';
  }

  @override
  String linkedPair(String traveller, String caretaker) {
    return '$traveller ↔ $caretaker';
  }

  @override
  String get linkedApprovedBy => 'Link approved by traveller';

  @override
  String get requestDeclinedTitle => 'Request declined';

  @override
  String requestDeclinedMessage(String name) {
    return '$name cannot see anything about you.';
  }

  @override
  String codeSpoken(String label, String code) {
    return '$label: $code';
  }

  @override
  String accountOfTitle(String name) {
    return '$name’s account';
  }

  @override
  String get linkedToYou => 'Linked to you';

  @override
  String caretakerCanSee(String name) {
    return '$name can see your saved places, trips, journey steps and help alerts.';
  }

  @override
  String youCanSee(String name) {
    return 'You can see $name’s saved places, trips, journey steps and help alerts.';
  }

  @override
  String supportTravellerAction(String name) {
    return 'Support $name';
  }

  @override
  String unlinkAction(String name) {
    return 'Unlink $name';
  }

  @override
  String unlinkTitle(String name) {
    return 'Unlink $name?';
  }

  @override
  String unlinkTravellerMessage(String name) {
    return '$name will no longer see your saved places, trips, journeys or alerts. Your own places and trips stay with you. You can link again later with a new code.';
  }

  @override
  String unlinkCaretakerMessage(String name) {
    return 'You will no longer see $name’s places, trips, journeys or alerts, or get their place requests. $name’s own places and trips are kept. $name can give you a new code later.';
  }

  @override
  String get keepLinkAction => 'Keep link';

  @override
  String get unlinkConfirmAction => 'Unlink';

  @override
  String get unlinkedTitle => 'Accounts unlinked';

  @override
  String unlinkedTravellerMessage(String name) {
    return '$name can no longer see anything about you.';
  }

  @override
  String unlinkedCaretakerMessage(String name) {
    return 'You can no longer see anything about $name.';
  }

  @override
  String get accountNoLongerLinked => 'This account is no longer linked.';

  @override
  String get chooseRouteTitle => 'Choose your route';

  @override
  String get routeKindEasiest => 'Easiest';

  @override
  String get routeKindFastest => 'Fastest';

  @override
  String get routeKindLessWalking => 'Less walking';

  @override
  String routeKindWithTime(String kind, String time) {
    return '$kind · $time';
  }

  @override
  String routeMinutes(String minutes) {
    return '$minutes min';
  }

  @override
  String get routeOneBus => '1 bus';

  @override
  String routeBuses(String count) {
    return '$count buses';
  }

  @override
  String get routeNoBus => 'No bus';

  @override
  String get routeChangeOnce => 'change once';

  @override
  String routeChanges(String count) {
    return 'change $count times';
  }

  @override
  String routeWalk(String minutes) {
    return '$minutes min walk';
  }

  @override
  String routeSteps(String count) {
    return '$count steps';
  }

  @override
  String get routeIncomplete => 'Not complete yet';

  @override
  String noRoutes(String place) {
    return 'No route is ready for $place yet. Ask your caretaker for help.';
  }

  @override
  String routeOverviewTitle(String place) {
    return 'Your trip to $place';
  }

  @override
  String routeStepLine(String number, String step) {
    return '$number. $step';
  }

  @override
  String get startTripAction => 'Start trip';

  @override
  String get changeRouteAction => 'Change route';

  @override
  String get routeIncompleteNotice =>
      'This route is not complete, so it cannot be started. Choose another route or ask your caretaker.';

  @override
  String get routeNotFound => 'This route is no longer available.';

  @override
  String get practiceRouteNotice =>
      'Practice route: these are not real directions.';

  @override
  String get routeOneStep => '1 step';

  @override
  String get stepTitleWalkToStop => 'Walk to the bus stop';

  @override
  String get stepTitleBoard => 'Get on the bus';

  @override
  String get stepTitleRide => 'Ride the bus';

  @override
  String get stepTitleTransfer => 'Change buses';

  @override
  String get stepTitleGetOff => 'Get off the bus';

  @override
  String stepTitleWalkToPlace(String place) {
    return 'Walk to $place';
  }

  @override
  String get stepDoneAtStop => 'I am at the stop';

  @override
  String get stepDoneOnBus => 'I am on the bus';

  @override
  String get stepDoneRide => 'Next step';

  @override
  String get stepDoneTransfer => 'I am on the next bus';

  @override
  String get stepDoneGotOff => 'I got off safely';

  @override
  String stepDoneAtPlace(String place) {
    return 'I am at $place';
  }

  @override
  String get arrivedTitle => 'You have arrived!';

  @override
  String arrivedMessage(String name, String place) {
    return 'Well done, $name. You said you are at $place.';
  }

  @override
  String arrivedMessageNoName(String place) {
    return 'Well done. You said you are at $place.';
  }

  @override
  String get finishTripAction => 'Finish trip';

  @override
  String get noTripInProgress => 'There is no trip in progress.';

  @override
  String get practiceAction => 'Practice a trip';

  @override
  String get practiceIntro =>
      'This is practice only. The steps are made up. Do not follow them on a real street or bus.';

  @override
  String get practiceNoRecord =>
      'Practice trips are not saved and are not sent to your caretaker.';

  @override
  String get startPracticeAction => 'Start practice';

  @override
  String get practiceBanner => 'Practice mode — not real directions';

  @override
  String get practicePlace => 'the practice place';

  @override
  String get practiceStepWalk => 'Walk to the practice bus stop.';

  @override
  String get practiceStepBoard =>
      'Pretend to get on the bus. Ask where it goes.';

  @override
  String get practiceStepRide => 'Pretend to ride. Count three stops.';

  @override
  String get practiceStepGetOff =>
      'Pretend the bus has stopped. Get off carefully.';

  @override
  String get practiceStepWalkToPlace => 'Walk to the practice place.';

  @override
  String get pauseTripAction => 'Pause trip';

  @override
  String get busLateAction => 'Bus is late';

  @override
  String get pausedTitle => 'Take a break';

  @override
  String pausedMessage(String step) {
    return 'Continue when you are ready. You will start again at step $step.';
  }

  @override
  String get continueTripAction => 'Continue trip';

  @override
  String get journeySharingAction => 'Journey sharing';

  @override
  String get endTripAction => 'End trip';

  @override
  String get endTripTitle => 'End this trip?';

  @override
  String get endTripMessageShared =>
      'Your caretaker will see in Sarthi that you ended the trip. Journey updates will stop.';

  @override
  String get endTripMessage => 'Your trip will stop here.';

  @override
  String get endTripSignOutMessage => 'You are on a trip. Signing out ends it.';

  @override
  String get keepTravellingAction => 'Keep travelling';

  @override
  String get yesEndTripAction => 'Yes, end trip';

  @override
  String get endAndSignOutAction => 'End trip and sign out';

  @override
  String get tripEndedMessage =>
      'You ended this trip. It is saved in your recent trips.';

  @override
  String get practiceEndedMessage =>
      'You ended this practice trip. It was not saved.';

  @override
  String get busLateTitle => 'The bus is late';

  @override
  String get busLateMessage =>
      'Stay at the bus stop. You can wait or choose another route.';

  @override
  String get busLateShared => 'Your caretaker can see this in Sarthi.';

  @override
  String get keepWaitingAction => 'Keep waiting';

  @override
  String get chooseAnotherRouteAction => 'Choose another route';

  @override
  String get waitingTitle => 'Wait at the bus stop';

  @override
  String get waitingMessage => 'Take your time. Tap when your bus arrives.';

  @override
  String get busIsHereAction => 'The bus is here';

  @override
  String get sharingTitle => 'Share your journey';

  @override
  String get sharingExplain =>
      'While sharing is on, your linked caretakers can see your live GPS location, confirmed step, and when you pause, report a delay, end or arrive. Turn sharing off at any time to stop location updates.';

  @override
  String get sharingOnStatus =>
      'Sharing is on. Your caretakers can see your journey steps and live GPS location.';

  @override
  String get sharingOffStatus =>
      'Sharing is off. Your caretakers will not get updates about this trip.';

  @override
  String get turnSharingOnAction => 'Turn sharing on';

  @override
  String get turnSharingOffAction => 'Turn sharing off';

  @override
  String get sharingNoCaretaker =>
      'No caretaker is linked, so nothing is shared.';

  @override
  String get sharingPractice => 'Practice trips are never shared.';

  @override
  String get backToTripAction => 'Back to my trip';

  @override
  String get arrivedShared =>
      'Your caretaker can see in Sarthi that you arrived.';

  @override
  String get tripInProgressNotice => 'You already have a trip in progress.';

  @override
  String get goToMyTripAction => 'Go to my trip';

  @override
  String journeyPausedStatus(String name) {
    return '$name paused the journey';
  }

  @override
  String journeyDelayedStatus(String name) {
    return '$name said the bus is late';
  }

  @override
  String journeyEndedStatus(String name) {
    return '$name ended the journey early';
  }

  @override
  String journeyArrivedStatus(String name, String place) {
    return '$name said they arrived at $place';
  }

  @override
  String journeyConfirmedNote(String name) {
    return 'Steps are marked only when $name taps them. GPS location never advances a step.';
  }

  @override
  String get sharingBeforeStartOn =>
      'Journey sharing will be on: your caretaker will see your journey steps and live GPS location.';

  @override
  String get helpTitle => 'Help is here';

  @override
  String helpOneCaretaker(String name) {
    return '$name is your trusted contact.';
  }

  @override
  String get helpManyCaretakers => 'Your linked caretakers can help you.';

  @override
  String get helpNoCaretaker =>
      'No caretaker is linked, so a help request cannot be sent. Ask an adult you trust who is near you.';

  @override
  String get emergencyNote =>
      'Sarthi is not an emergency service. If you are in danger now, ask a nearby adult or the police for help.';

  @override
  String get sendHelpAction => 'Send help request';

  @override
  String get feelLostAction => 'I feel lost';

  @override
  String get missedStopAction => 'I missed my stop';

  @override
  String get cannotFindAction => 'I cannot find it';

  @override
  String get assistLostTitle => 'Stay in a safe place';

  @override
  String get assistLostMessage => 'Move away from traffic. Stay where you are.';

  @override
  String get assistMissedTitle => 'You missed your stop';

  @override
  String get assistMissedMessage =>
      'Stay calm and stay on the bus for now. Ask the driver or conductor for help. Contact your caretaker before you get off somewhere you do not know.';

  @override
  String get assistCannotFindTitle => 'You cannot find it';

  @override
  String get assistCannotFindMessage =>
      'Stay where you are, somewhere safe. Do not walk around looking for it.';

  @override
  String get assistHelpTitle => 'Ask for help';

  @override
  String get assistHelpMessage =>
      'Send a help request. Your caretaker will see it in Sarthi.';

  @override
  String get includeStepLabel => 'Also send my current step';

  @override
  String get includeStepHint =>
      'Journey sharing is off. Your step is sent only if you choose this.';

  @override
  String get stepIncludedNote => 'Your current step will be included.';

  @override
  String get alertContactConsentNote =>
      'Sending lets linked caretakers use your saved mobile number to call you about this request for 24 hours. If you have no saved number, they cannot call.';

  @override
  String get helpSendFailed =>
      'The help request could not be sent. Please try again.';

  @override
  String get helpSentTitle => 'Help request sent';

  @override
  String get helpSentMessage =>
      'Your caretaker can see your request in Sarthi. Stay in a safe place.';

  @override
  String get practiceHelpNote => 'Practice: no help request is sent.';

  @override
  String get practiceHelpSentMessage =>
      'Practice: this is what you would see. No request was sent.';

  @override
  String get backToStepAction => 'Back to my step';

  @override
  String alertLostTitle(String name) {
    return '$name feels lost';
  }

  @override
  String alertMissedStopTitle(String name) {
    return '$name said they missed their stop';
  }

  @override
  String alertCannotFindTitle(String name) {
    return '$name cannot find the place';
  }

  @override
  String get stopListenAction => 'Stop';

  @override
  String speechUnavailable(String language) {
    return 'This phone has no $language voice, so Sarthi cannot read this aloud. A voice can be added in the phone\'s text-to-speech settings.';
  }

  @override
  String get speechFailed => 'Sarthi could not read this aloud on this phone.';

  @override
  String get languageNameEnglish => 'English';

  @override
  String get languageNameNepali => 'Nepali';

  @override
  String get okAction => 'OK';

  @override
  String get callCaretakerChoose => 'Call a caretaker';

  @override
  String get chooseCaretakerToCall => 'Choose who to call.';

  @override
  String callExplain(String name) {
    return 'Your phone app will open with $name\'s number. You press call yourself. Sarthi cannot tell if the call is answered.';
  }

  @override
  String callNumber(String number) {
    return 'Number: $number';
  }

  @override
  String get openPhoneAppAction => 'Call on phone';

  @override
  String get callOpened =>
      'The phone app was opened. If no one answers, stay in a safe place and try again or send a help request.';

  @override
  String get callOpenedCaretaker => 'The phone app was opened.';

  @override
  String get callFailed => 'The phone app could not be opened on this phone.';

  @override
  String callNoNumber(String name) {
    return '$name has no phone number in Sarthi, so they cannot be called from here.';
  }

  @override
  String get callContactUnavailable =>
      'Contact information could not be checked. Please try again.';

  @override
  String get practiceCallNote =>
      'Practice: no call is made and the phone app does not open.';

  @override
  String get practiceCallAction => 'Practise calling';

  @override
  String get practiceCallDone =>
      'Practice: in a real trip, your phone app would open now.';

  @override
  String get settingsTitle => 'Your settings';

  @override
  String get caretakerSettingsTitle => 'Caretaker settings';

  @override
  String get languageAction => 'Language';

  @override
  String get textSizeAction => 'Text size';

  @override
  String get trustedCaretakersAction => 'Trusted caretakers';

  @override
  String get smsUpdatesAction => 'SMS updates';

  @override
  String get chooseLanguageTitle => 'Choose your language';

  @override
  String get languageOptionEnglish => 'English';

  @override
  String get languageOptionNepali => 'नेपाली';

  @override
  String get languageSavedNote =>
      'Sarthi will open in this language next time. The EN / नेपाली button at the top changes it too.';

  @override
  String get textSizeTitle => 'Text size';

  @override
  String get textStandardOption => 'Standard text';

  @override
  String get textLargeOption => 'Large text';

  @override
  String get largeTextOnStatus => 'Large text is on.';

  @override
  String get standardTextStatus => 'Standard text is on.';

  @override
  String get textSizePhoneNote =>
      'Your phone\'s own text size is always used. Large text makes it bigger again.';

  @override
  String get settingSaveFailed =>
      'This setting could not be saved. Please try again.';

  @override
  String get sharingDefaultExplain =>
      'Linking makes someone your caretaker. This setting decides whether new trips share confirmed steps, journey status and live GPS location. You can stop sharing at any time during a trip. Practice trips are never shared.';

  @override
  String get sharingDefaultOn =>
      'New trips will be shared with your linked caretakers. You can turn sharing off during a trip.';

  @override
  String get sharingDefaultOff =>
      'New trips will not be shared. Your caretakers will not get trip updates.';

  @override
  String get shareTripsAction => 'Share my trips';

  @override
  String get dontShareTripsAction => 'Do not share my trips';

  @override
  String get sharingBeforeStartOff =>
      'Journey sharing will be off for this trip. You can change this in Settings.';

  @override
  String get sharingSettingsAction => 'Sharing settings';

  @override
  String get trustedCaretakersTitle => 'Your caretakers';

  @override
  String get smsExplain =>
      'Choose whether you want journey messages by SMS. Sending SMS is not available in this version, so no SMS is sent yet. Alerts in Sarthi always stay on.';

  @override
  String get smsOnStatus =>
      'Preference saved: SMS updates on. No SMS can be sent yet; you will see alerts in Sarthi.';

  @override
  String get smsOffStatus => 'SMS updates off. Alerts in Sarthi remain on.';

  @override
  String get turnSmsOnAction => 'Turn SMS updates on';

  @override
  String get turnSmsOffAction => 'Turn SMS updates off';

  @override
  String get signOutTitle => 'Sign out?';

  @override
  String get signOutMessage =>
      'You can sign in again later. Your language and text size stay the same.';

  @override
  String get staySignedInAction => 'Stay signed in';

  @override
  String get sharingDetailOn => 'On: new trips are shared';

  @override
  String get sharingDetailOff => 'Off: new trips are not shared';

  @override
  String get smsDetailOn => 'Saved as on. No SMS is sent yet.';

  @override
  String get smsDetailOff => 'Off';

  @override
  String get askCaretakerHelpAction => 'Ask a caretaker for help';

  @override
  String get generalHelpTitle => 'Getting help';

  @override
  String get generalHelpMessage =>
      'Sarthi cannot contact anyone until you sign in. Ask a person you trust to help you: your caretaker, someone in your family, or a teacher. Show them this screen.';

  @override
  String get generalHelpPasswordNote =>
      'If you forgot your password, they can help you make a new one with Forgot password?.';

  @override
  String get backToSignInAction => 'Back to sign in';

  @override
  String get caretakerHelpTitle => 'Help for caretakers';

  @override
  String get caretakerHelpMessage =>
      'Help requests and updates from your travellers appear in Sarthi, under Alerts and on the journey screen.';

  @override
  String get caretakerHelpSafety =>
      'Sarthi is not an emergency service. If a traveller may be in danger, call them yourself or contact local emergency services.';

  @override
  String get openAlertsAction => 'Open alerts';

  @override
  String get apiErrorTimeout =>
      'The connection took too long. Please try again.';

  @override
  String get apiErrorNoConnection =>
      'Could not connect. Check your internet and try again.';

  @override
  String get apiErrorServiceFailed =>
      'The service could not finish this. Please try again later.';

  @override
  String get apiErrorCancelled => 'The request was stopped.';

  @override
  String get apiErrorUnknown => 'Something went wrong. Please try again.';

  @override
  String get apiErrorSignInAgain => 'Please sign in again.';

  @override
  String get apiErrorNotAllowed => 'You cannot do this with this account.';

  @override
  String get apiErrorNotFound => 'This is no longer available.';

  @override
  String get apiErrorConflict =>
      'This has already changed. Please check and try again.';

  @override
  String get apiErrorInvalidInput =>
      'Please check what you entered and try again.';

  @override
  String get apiErrorTooManyTries =>
      'Too many tries. Please wait a while, then try again.';

  @override
  String get apiErrorServiceUnavailable =>
      'Sarthi is not available right now. Please try again later.';

  @override
  String get sessionRestoring => 'Checking your secure sign-in. Please wait.';

  @override
  String get chooseRequestCaretakerMessage =>
      'Choose the caretaker who should help add this place.';

  @override
  String get placeRequestBackendText =>
      'Please help me add a new familiar place.';

  @override
  String get editDisplayNameAction => 'Edit name';

  @override
  String get editDisplayNameTitle => 'Change your name';

  @override
  String get cancelLinkRequestTitle => 'Cancel this link request?';

  @override
  String get cancelLinkRequestMessage =>
      'The traveller will no longer see this request. You can ask again with a new code.';

  @override
  String get liveLocationTitle => 'Live location';

  @override
  String get trackingActive => 'Live tracking is connected';

  @override
  String get trackingStarting => 'Connecting to live tracking';

  @override
  String get trackingDisconnected => 'Connection lost. Trying again.';

  @override
  String get trackingUnavailable => 'GPS location is unavailable';

  @override
  String get trackingOff => 'Live location sharing is off';

  @override
  String get travellerGpsConnecting =>
      'Connecting live GPS sharing. No location has been delivered yet.';

  @override
  String get travellerGpsSharingActive =>
      'Live GPS location sharing is active.';

  @override
  String get travellerGpsPermissionDenied =>
      'Live GPS cannot start because location permission was denied. Allow location access in your phone settings.';

  @override
  String get travellerGpsServiceUnavailable =>
      'Live GPS cannot start because your phone\'s location service is unavailable.';

  @override
  String get travellerGpsConnectionLost =>
      'Live GPS is not reaching your caretakers because its connection was lost. Reconnecting now.';

  @override
  String get travellerGpsUpdateRejected =>
      'The latest GPS location was not accepted by the server. Live location is not being delivered.';

  @override
  String get noLiveLocation => 'No GPS location has been received yet.';

  @override
  String get liveLocationStale =>
      'This location is old. The traveller may be offline.';

  @override
  String liveLocationUpdated(String time) {
    return 'Last location update: $time';
  }

  @override
  String mapMarkerLabel(String name) {
    return '$name\'s latest GPS location';
  }

  @override
  String get openStreetMapAttribution => 'OpenStreetMap contributors';

  @override
  String get trackingNotificationTitle => 'SARTHI journey sharing';

  @override
  String get trackingNotificationText =>
      'Your live location is shared with linked caretakers.';

  @override
  String get trackingNotificationChannel => 'Journey location sharing';

  @override
  String get journeySyncOnline => 'Online. Your journey progress is saved.';

  @override
  String get journeySyncOffline =>
      'You are offline. You can keep following the saved steps. Progress will send later, but HELP alerts and live location cannot reach your caretakers now.';

  @override
  String get journeySyncing =>
      'Back online. Sending your saved journey progress in order.';

  @override
  String get journeySyncFailed =>
      'Your progress is safe on this phone, but it could not be sent. Try again when the connection is ready.';

  @override
  String get journeySyncConflict =>
      'Your progress is safe on this phone, but it does not match the journey on the server. Do not start another trip; try again or ask a trusted person for help.';

  @override
  String get journeySyncSessionExpired =>
      'Your progress is safe on this phone, but your session ended. Sign in again before it can be sent.';

  @override
  String get retrySyncAction => 'Try sending progress again';

  @override
  String get offlineHelpUnavailable =>
      'You are offline. HELP requests and live location cannot reach your caretakers. You can still call with the phone app if a number is available.';

  @override
  String get placeWork => 'Work';

  @override
  String get routeKindWalking => 'Walking';

  @override
  String get routeKindWalkingBus => 'Walking + Bus';

  @override
  String get destinationLocationTitle => 'Destination on map';

  @override
  String get moveMapPinHint =>
      'Move the map, then place the pin at the exact point.';

  @override
  String get placePinAction => 'Place pin here';

  @override
  String get startingPointTitle => 'Starting point';

  @override
  String get savedStartingPoint => 'Saved place';

  @override
  String get mapStartingPoint => 'Choose a starting point on the map';

  @override
  String get travellerCurrentLocation => 'Traveller\'s current location';

  @override
  String get currentLocationExplain =>
      'The Traveller\'s GPS position is resolved when navigation starts, after permission is granted.';

  @override
  String get routeTypeTitle => 'Route type';

  @override
  String get boardingPointTitle => 'Bus boarding point';

  @override
  String get exitPointTitle => 'Bus exit point';

  @override
  String get routePreviewTitle => 'Preview instructions';

  @override
  String get routePreviewFailed =>
      'Walking directions could not be generated. Check the points and try again.';

  @override
  String get realGpsMode => 'Real GPS navigation';

  @override
  String get simulationMode => 'Navigation simulation';

  @override
  String get chooseNavigationMode => 'Choose navigation mode';

  @override
  String get simulationNotice =>
      'Simulation uses configured waypoints. It is not the Traveller\'s actual location.';

  @override
  String get liveGpsLabel => 'Live GPS';

  @override
  String get simulationLabel => 'Simulation';

  @override
  String get routeProgressLegend =>
      'Light route: completed. Dark route: remaining.';

  @override
  String get confirmedProgressMarker => 'Last confirmed journey waypoint';

  @override
  String get currentLocationNeedsRealGps =>
      'Traveller\'s current location requires Real GPS navigation.';
}
