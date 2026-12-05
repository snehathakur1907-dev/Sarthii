import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ne.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ne'),
  ];

  /// The fixed Sarthi brand wordmark.
  ///
  /// In en, this message translates to:
  /// **'SARTHI'**
  String get sarthiBrand;

  /// Tagline on the temporary foundation view.
  ///
  /// In en, this message translates to:
  /// **'Your Travel Guide'**
  String get travelGuideTagline;

  /// Temporary foundation verification label.
  ///
  /// In en, this message translates to:
  /// **'Application foundation'**
  String get applicationFoundation;

  /// Screen-reader description of the original Sarthi logo.
  ///
  /// In en, this message translates to:
  /// **'Sarthi logo: route line with two pins'**
  String get logoSemantics;

  /// Opens the temporary navigation check by path.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get nextAction;

  /// Opens the temporary navigation check by route name.
  ///
  /// In en, this message translates to:
  /// **'By name'**
  String get namedRouteAction;

  /// Accessibility label for the named-route action icon.
  ///
  /// In en, this message translates to:
  /// **'Route'**
  String get routeIconLabel;

  /// Title and icon label on the temporary navigation view.
  ///
  /// In en, this message translates to:
  /// **'Navigation check'**
  String get navigationCheckTitle;

  /// Temporary navigation verification message.
  ///
  /// In en, this message translates to:
  /// **'Routes are connected.'**
  String get routesConnected;

  /// Title and icon label for an unknown route.
  ///
  /// In en, this message translates to:
  /// **'Page unavailable'**
  String get pageUnavailable;

  /// Unknown-route recovery instruction.
  ///
  /// In en, this message translates to:
  /// **'Return to the Sarthi foundation.'**
  String get returnToFoundation;

  /// Returns from an unknown route to the foundation view.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get homeAction;

  /// Returns from the navigation check to the previous view.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get backAction;

  /// Heading for the temporary language verification control.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageLabel;

  /// English language option, shown by its own name.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get englishOption;

  /// Nepali language option, shown by its own name.
  ///
  /// In en, this message translates to:
  /// **'नेपाली'**
  String get nepaliOption;

  /// Indicates the currently selected language.
  ///
  /// In en, this message translates to:
  /// **'Selected language: {language}'**
  String selectedLanguage(String language);

  /// Shown when saving a language choice fails.
  ///
  /// In en, this message translates to:
  /// **'Language could not be saved. Choose it again to retry.'**
  String get languageSaveFailed;

  /// Header wordmark; stays "Sarthi" in both languages.
  ///
  /// In en, this message translates to:
  /// **'Sarthi'**
  String get headerWordmark;

  /// Visible text of the header language pill.
  ///
  /// In en, this message translates to:
  /// **'EN / नेपाली'**
  String get languageSwitchLabel;

  /// Screen-reader label of the header language pill.
  ///
  /// In en, this message translates to:
  /// **'Change language'**
  String get languageSwitchSemantics;

  /// Reads the current instruction aloud.
  ///
  /// In en, this message translates to:
  /// **'Listen'**
  String get listenAction;

  /// Opens help from a caretaker.
  ///
  /// In en, this message translates to:
  /// **'HELP'**
  String get helpAction;

  /// Reveals the typed password.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// Hides the typed password again.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// Description of the map pin artwork.
  ///
  /// In en, this message translates to:
  /// **'Map pin'**
  String get artworkPlace;

  /// Description of the microbus artwork.
  ///
  /// In en, this message translates to:
  /// **'Blue microbus'**
  String get artworkBus;

  /// Description of the star artwork.
  ///
  /// In en, this message translates to:
  /// **'Gold star'**
  String get artworkDone;

  /// Description of the warning artwork.
  ///
  /// In en, this message translates to:
  /// **'Warning sign'**
  String get artworkHelp;

  /// Description of the home picture.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get artworkHome;

  /// Description of the centre picture.
  ///
  /// In en, this message translates to:
  /// **'Centre'**
  String get artworkCentre;

  /// Description of the market picture.
  ///
  /// In en, this message translates to:
  /// **'Market'**
  String get artworkMarket;

  /// Description of the walking picture.
  ///
  /// In en, this message translates to:
  /// **'Walking person'**
  String get artworkWalk;

  /// Description of the traveller picture.
  ///
  /// In en, this message translates to:
  /// **'Traveller'**
  String get artworkTraveller;

  /// Description of the caretaker picture.
  ///
  /// In en, this message translates to:
  /// **'Caretaker'**
  String get artworkCaretaker;

  /// Description of the phone picture.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get artworkPhone;

  /// Debug-only button that opens the component gallery.
  ///
  /// In en, this message translates to:
  /// **'Component gallery'**
  String get galleryOpenAction;

  /// Title of the debug-only component gallery.
  ///
  /// In en, this message translates to:
  /// **'Component gallery'**
  String get galleryTitle;

  /// Gallery section heading.
  ///
  /// In en, this message translates to:
  /// **'Buttons'**
  String get galleryButtons;

  /// Gallery section heading.
  ///
  /// In en, this message translates to:
  /// **'Fields'**
  String get galleryFields;

  /// Gallery section heading.
  ///
  /// In en, this message translates to:
  /// **'Pictures'**
  String get galleryIllustrations;

  /// Gallery section heading.
  ///
  /// In en, this message translates to:
  /// **'Step labels'**
  String get gallerySteps;

  /// Gallery section heading.
  ///
  /// In en, this message translates to:
  /// **'Linked people'**
  String get galleryPeople;

  /// Sample primary button label.
  ///
  /// In en, this message translates to:
  /// **'Start trip'**
  String get galleryPrimarySample;

  /// Sample route button label.
  ///
  /// In en, this message translates to:
  /// **'Easy route'**
  String get galleryRouteSample;

  /// Sample route button detail text.
  ///
  /// In en, this message translates to:
  /// **'Sample route detail'**
  String get galleryRouteDetail;

  /// Sample field label.
  ///
  /// In en, this message translates to:
  /// **'Email or mobile'**
  String get galleryFieldLabel;

  /// Sample password field label.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get galleryPasswordLabel;

  /// Sample friendly field error.
  ///
  /// In en, this message translates to:
  /// **'Please check this and try again.'**
  String get galleryErrorSample;

  /// Sample linked-person name.
  ///
  /// In en, this message translates to:
  /// **'Sample person'**
  String get gallerySampleName;

  /// Sample linked-person status.
  ///
  /// In en, this message translates to:
  /// **'Linked (sample data)'**
  String get gallerySampleStatus;

  /// Gallery status before any tap.
  ///
  /// In en, this message translates to:
  /// **'No action yet'**
  String get galleryNoAction;

  /// Explains temporary icons in the gallery.
  ///
  /// In en, this message translates to:
  /// **'Grey icons are temporary until the original artwork is approved.'**
  String get galleryTemporaryNote;

  /// Journey step label; numbers are pre-formatted for the locale.
  ///
  /// In en, this message translates to:
  /// **'STEP {current} OF {total}'**
  String stepIndicator(String current, String total);

  /// Screen-reader text of the journey step label.
  ///
  /// In en, this message translates to:
  /// **'Step {current} of {total}'**
  String stepIndicatorSemantics(String current, String total);

  /// Gallery status after a component is tapped.
  ///
  /// In en, this message translates to:
  /// **'Last action: {action}'**
  String galleryLastAction(String action);

  /// Role-choice card for the person travelling (S02).
  ///
  /// In en, this message translates to:
  /// **'Traveller'**
  String get roleTravellerCard;

  /// Role-choice card for a caretaker (S02).
  ///
  /// In en, this message translates to:
  /// **'Caretaker'**
  String get roleCaretakerCard;

  /// Destination card that starts a new-place request (D01).
  ///
  /// In en, this message translates to:
  /// **'New place'**
  String get newPlaceCard;

  /// Gallery section heading.
  ///
  /// In en, this message translates to:
  /// **'Role cards'**
  String get galleryRoles;

  /// Gallery section heading.
  ///
  /// In en, this message translates to:
  /// **'Destination cards'**
  String get galleryDestinations;

  /// Sample saved-place name in the gallery.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get gallerySampleHome;

  /// Sample saved-place name in the gallery.
  ///
  /// In en, this message translates to:
  /// **'Work / Centre'**
  String get gallerySampleCentre;

  /// Sample saved-place name in the gallery.
  ///
  /// In en, this message translates to:
  /// **'Market'**
  String get gallerySampleMarket;

  /// Opens the role choice from the welcome screen (S01).
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get welcomeStartAction;

  /// Title of the role choice (S02).
  ///
  /// In en, this message translates to:
  /// **'Who are you?'**
  String get roleChoiceTitle;

  /// Chooses the traveller account (S02).
  ///
  /// In en, this message translates to:
  /// **'I am travelling'**
  String get iAmTravellingAction;

  /// Chooses the caretaker account (S02).
  ///
  /// In en, this message translates to:
  /// **'I am a caretaker'**
  String get iAmCaretakerAction;

  /// Title of T01.
  ///
  /// In en, this message translates to:
  /// **'Traveller sign in'**
  String get travellerSignInTitle;

  /// Title of C01.
  ///
  /// In en, this message translates to:
  /// **'Caretaker sign in'**
  String get caretakerSignInTitle;

  /// Supporting text on T01/C01.
  ///
  /// In en, this message translates to:
  /// **'Enter your details to continue.'**
  String get signInIntro;

  /// Account identifier field label.
  ///
  /// In en, this message translates to:
  /// **'Email or mobile number'**
  String get identifierLabel;

  /// Account identifier field hint.
  ///
  /// In en, this message translates to:
  /// **'Enter email or mobile'**
  String get identifierHint;

  /// Email field label on T04/C02.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get emailLabel;

  /// Email field hint.
  ///
  /// In en, this message translates to:
  /// **'Enter your email'**
  String get emailHint;

  /// Mobile field label on T04/C02.
  ///
  /// In en, this message translates to:
  /// **'Mobile number'**
  String get mobileLabel;

  /// Mobile field hint.
  ///
  /// In en, this message translates to:
  /// **'For example 98XXXXXXXX'**
  String get mobileHint;

  /// Second password field on T04/C02.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get confirmPasswordLabel;

  /// Email field is empty.
  ///
  /// In en, this message translates to:
  /// **'Please enter your email.'**
  String get emailMissing;

  /// Email is not valid.
  ///
  /// In en, this message translates to:
  /// **'Please check your email.'**
  String get emailInvalid;

  /// Mobile field is empty.
  ///
  /// In en, this message translates to:
  /// **'Please enter your mobile number.'**
  String get mobileMissing;

  /// Mobile number is not valid.
  ///
  /// In en, this message translates to:
  /// **'Please check your mobile number.'**
  String get mobileInvalid;

  /// Confirm password does not match.
  ///
  /// In en, this message translates to:
  /// **'The two passwords are not the same.'**
  String get passwordMismatch;

  /// Password field label.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordLabel;

  /// Submits the sign-in form.
  ///
  /// In en, this message translates to:
  /// **'Login to Sarthi'**
  String get loginAction;

  /// Returns from sign-in to S02.
  ///
  /// In en, this message translates to:
  /// **'Back to role selection'**
  String get backToRoleAction;

  /// Validation message.
  ///
  /// In en, this message translates to:
  /// **'Please enter your email or mobile number.'**
  String get identifierMissing;

  /// Validation message.
  ///
  /// In en, this message translates to:
  /// **'Please check your email or mobile number.'**
  String get identifierInvalid;

  /// Validation message.
  ///
  /// In en, this message translates to:
  /// **'Please enter your password.'**
  String get passwordMissing;

  /// Shown when sign-in cannot be attempted.
  ///
  /// In en, this message translates to:
  /// **'Sign in is not working right now. Please try again later.'**
  String get signInUnavailable;

  /// No description provided for @signInRateLimited.
  ///
  /// In en, this message translates to:
  /// **'There have been too many sign-in tries. Please wait a while, then try again.'**
  String get signInRateLimited;

  /// No description provided for @signInUseTraveller.
  ///
  /// In en, this message translates to:
  /// **'These details belong to a traveller account. Go back and choose Traveller.'**
  String get signInUseTraveller;

  /// No description provided for @signInUseCaretaker.
  ///
  /// In en, this message translates to:
  /// **'These details belong to a caretaker account. Go back and choose Caretaker.'**
  String get signInUseCaretaker;

  /// Debug-only button that opens the welcome screen.
  ///
  /// In en, this message translates to:
  /// **'Welcome screen'**
  String get openWelcomeAction;

  /// Opens password recovery from sign in (FD26).
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPasswordAction;

  /// Opens registration from sign in, and confirms it on T05.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get createAccountAction;

  /// Title of T03.
  ///
  /// In en, this message translates to:
  /// **'Try your password again'**
  String get signInFailedTitle;

  /// Message on T03.
  ///
  /// In en, this message translates to:
  /// **'That email, mobile number or password did not match.'**
  String get signInFailedMessage;

  /// Returns from T03 to sign in.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgainAction;

  /// Title of T04.
  ///
  /// In en, this message translates to:
  /// **'Create your account'**
  String get registerTravellerTitle;

  /// Title of C02 (FD22).
  ///
  /// In en, this message translates to:
  /// **'Caretaker account'**
  String get registerCaretakerTitle;

  /// Supporting text on T04/C02.
  ///
  /// In en, this message translates to:
  /// **'Enter your name, email, mobile number and a password.'**
  String get registerIntro;

  /// Name field label.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get nameLabel;

  /// Hint under a new password field.
  ///
  /// In en, this message translates to:
  /// **'Use at least {count} characters.'**
  String passwordRule(String count);

  /// Moves to the next step.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueAction;

  /// Validation message.
  ///
  /// In en, this message translates to:
  /// **'Please enter your name.'**
  String get nameMissing;

  /// Validation message for a short new password.
  ///
  /// In en, this message translates to:
  /// **'Please use at least {count} characters.'**
  String passwordTooShort(String count);

  /// No description provided for @passwordTooLong.
  ///
  /// In en, this message translates to:
  /// **'This password is too long. Use a passphrase that is no more than 72 bytes.'**
  String get passwordTooLong;

  /// No description provided for @passwordCompromised.
  ///
  /// In en, this message translates to:
  /// **'This password is widely known and is not safe. Please choose a different passphrase.'**
  String get passwordCompromised;

  /// Title of T05.
  ///
  /// In en, this message translates to:
  /// **'Check your details'**
  String get reviewTitle;

  /// Name line on T05.
  ///
  /// In en, this message translates to:
  /// **'Name: {name}'**
  String reviewName(String name);

  /// Email on T05.
  ///
  /// In en, this message translates to:
  /// **'Email: {value}'**
  String reviewEmail(String value);

  /// Mobile number on T05.
  ///
  /// In en, this message translates to:
  /// **'Mobile: {value}'**
  String reviewMobile(String value);

  /// Password line on T05; the password is never shown.
  ///
  /// In en, this message translates to:
  /// **'Password: ••••••••'**
  String get reviewPassword;

  /// Returns from T05 to the form.
  ///
  /// In en, this message translates to:
  /// **'Edit details'**
  String get editDetailsAction;

  /// Registration duplicate message.
  ///
  /// In en, this message translates to:
  /// **'An account with this email or mobile number already exists. Try signing in.'**
  String get registerDuplicate;

  /// Registration unavailable message.
  ///
  /// In en, this message translates to:
  /// **'Your account could not be created right now. Please try again later.'**
  String get registerUnavailable;

  /// The backend rejected registration fields rather than being unavailable.
  ///
  /// In en, this message translates to:
  /// **'Some details were not accepted. Choose Edit details and check your email, mobile number and password.'**
  String get registerInvalidDetails;

  /// Registration confirmation title.
  ///
  /// In en, this message translates to:
  /// **'Your account is ready'**
  String get registeredTitle;

  /// Registration confirmation message.
  ///
  /// In en, this message translates to:
  /// **'You can now sign in with your email or mobile number and password.'**
  String get registeredMessage;

  /// Goes to sign in after a confirmation.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInAction;

  /// Title of T06.
  ///
  /// In en, this message translates to:
  /// **'Reset your password'**
  String get resetTitle;

  /// Supporting text on T06.
  ///
  /// In en, this message translates to:
  /// **'Enter the registered email for your account.'**
  String get resetIntro;

  /// Requests a reset code on T06.
  ///
  /// In en, this message translates to:
  /// **'Send reset code'**
  String get sendCodeAction;

  /// Shown when recovery cannot be done.
  ///
  /// In en, this message translates to:
  /// **'Password reset is not available right now. No code was sent. Please try again later.'**
  String get resetUnavailable;

  /// Title of T07 for a mobile number.
  ///
  /// In en, this message translates to:
  /// **'Check your phone'**
  String get codeTitlePhone;

  /// Title of T07 for an email address.
  ///
  /// In en, this message translates to:
  /// **'Check your email'**
  String get codeTitleEmail;

  /// Supporting text on T07.
  ///
  /// In en, this message translates to:
  /// **'If this email is registered and the message was accepted, enter the 6-digit code from the email.'**
  String get codeIntro;

  /// Reset code field label.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get codeLabel;

  /// Validation message.
  ///
  /// In en, this message translates to:
  /// **'Please enter the code.'**
  String get codeMissing;

  /// No description provided for @codeFormatInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter all 6 digits from the email.'**
  String get codeFormatInvalid;

  /// Shown when a reset code is wrong or expired.
  ///
  /// In en, this message translates to:
  /// **'That code did not match. Please check it and try again.'**
  String get codeInvalid;

  /// Requests another reset code on T07.
  ///
  /// In en, this message translates to:
  /// **'Send a new code'**
  String get resendCodeAction;

  /// Shown only after the service accepts a new request.
  ///
  /// In en, this message translates to:
  /// **'A new code was requested.'**
  String get codeResent;

  /// No description provided for @codeExpired.
  ///
  /// In en, this message translates to:
  /// **'That code has expired. Send a new code and try again.'**
  String get codeExpired;

  /// No description provided for @codeAttemptsExceeded.
  ///
  /// In en, this message translates to:
  /// **'There were too many incorrect tries. Send a new code to continue.'**
  String get codeAttemptsExceeded;

  /// No description provided for @resetRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Please wait before asking for another code.'**
  String get resetRateLimited;

  /// No description provided for @resetAuthorizationExpired.
  ///
  /// In en, this message translates to:
  /// **'This reset has expired or was already used. Start again to get a new code.'**
  String get resetAuthorizationExpired;

  /// Disabled resend button during the cooldown.
  ///
  /// In en, this message translates to:
  /// **'Send a new code in {count}s'**
  String resendCodeCountdown(String count);

  /// Title of T09.
  ///
  /// In en, this message translates to:
  /// **'Create a new password'**
  String get newPasswordTitle;

  /// Supporting text on T09.
  ///
  /// In en, this message translates to:
  /// **'Choose a password you can remember.'**
  String get newPasswordIntro;

  /// New password field label.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPasswordLabel;

  /// Password reset confirmation title.
  ///
  /// In en, this message translates to:
  /// **'Password changed'**
  String get passwordChangedTitle;

  /// Password reset confirmation message.
  ///
  /// In en, this message translates to:
  /// **'You can now sign in with your new password.'**
  String get passwordChangedMessage;

  /// Signs out and returns to sign in.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOutAction;

  /// Message for an unknown link.
  ///
  /// In en, this message translates to:
  /// **'This page could not be opened.'**
  String get pageUnavailableMessage;

  /// Title of D01.
  ///
  /// In en, this message translates to:
  /// **'Where are you going?'**
  String get travellerHomeTitle;

  /// Greeting with the signed-in traveller's name on D01.
  ///
  /// In en, this message translates to:
  /// **'Hello, {name}.'**
  String greeting(String name);

  /// Greeting on D01 when no name is known.
  ///
  /// In en, this message translates to:
  /// **'Hello.'**
  String get greetingNoName;

  /// Default name of a home place.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get placeHome;

  /// Default name of a work or centre place.
  ///
  /// In en, this message translates to:
  /// **'Work / Centre'**
  String get placeCentre;

  /// Default name of a market place.
  ///
  /// In en, this message translates to:
  /// **'Market'**
  String get placeMarket;

  /// Default name of a place without a name.
  ///
  /// In en, this message translates to:
  /// **'Saved place'**
  String get placeOther;

  /// Opens recent trips from D01.
  ///
  /// In en, this message translates to:
  /// **'Recent trips'**
  String get recentTripsAction;

  /// Opens settings from D01.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsAction;

  /// Shown while saved places load.
  ///
  /// In en, this message translates to:
  /// **'Loading your places…'**
  String get placesLoading;

  /// Shown when saved places cannot load.
  ///
  /// In en, this message translates to:
  /// **'Your places could not be loaded. Please try again.'**
  String get placesLoadFailed;

  /// Shown on D01 when no places are saved.
  ///
  /// In en, this message translates to:
  /// **'You have no saved places yet. Your caretaker can add them.'**
  String get noSavedPlaces;

  /// Title after choosing a destination.
  ///
  /// In en, this message translates to:
  /// **'Going to {place}'**
  String goingToTitle(String place);

  /// Title when a destination is not one of the traveller's places.
  ///
  /// In en, this message translates to:
  /// **'Place not found'**
  String get placeNotFoundTitle;

  /// Message when a destination is not one of the traveller's places.
  ///
  /// In en, this message translates to:
  /// **'This place is not in your saved places.'**
  String get placeNotFound;

  /// Title of N01.
  ///
  /// In en, this message translates to:
  /// **'Choose a new place'**
  String get newPlaceTitle;

  /// Message on N01 (FD22).
  ///
  /// In en, this message translates to:
  /// **'Your caretaker can help save a familiar place.'**
  String get newPlaceMessage;

  /// Action on N01.
  ///
  /// In en, this message translates to:
  /// **'Ask your caretaker to add a place'**
  String get askCaretakerPlaceAction;

  /// Title of N02 with the linked caretaker's name.
  ///
  /// In en, this message translates to:
  /// **'Ask {name} for a place'**
  String placeRequestTitle(String name);

  /// Message on N02.
  ///
  /// In en, this message translates to:
  /// **'Send a request to {name}.'**
  String placeRequestMessage(String name);

  /// Sends a place request on N02.
  ///
  /// In en, this message translates to:
  /// **'Send request'**
  String get sendRequestAction;

  /// Leaves a screen without doing anything.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancelAction;

  /// Title of N03, shown only after the service confirms.
  ///
  /// In en, this message translates to:
  /// **'Request sent'**
  String get placeRequestSentTitle;

  /// Message on N03.
  ///
  /// In en, this message translates to:
  /// **'{name} can now see your request to add a place.'**
  String placeRequestSentMessage(String name);

  /// Returns to the traveller home.
  ///
  /// In en, this message translates to:
  /// **'Back home'**
  String get backHomeAction;

  /// Shown when a place request is still waiting.
  ///
  /// In en, this message translates to:
  /// **'Request already sent'**
  String get placeRequestPendingTitle;

  /// Shown when a place request is still waiting.
  ///
  /// In en, this message translates to:
  /// **'You have already asked {name} for a place. Please wait for them to add it.'**
  String placeRequestPendingMessage(String name);

  /// Shown when no caretaker is linked.
  ///
  /// In en, this message translates to:
  /// **'No caretaker linked'**
  String get noCaretakerTitle;

  /// Shown when no caretaker is linked.
  ///
  /// In en, this message translates to:
  /// **'To ask for a new place, you need a linked caretaker. You can link one from your profile.'**
  String get noCaretakerMessage;

  /// Shown when a place request cannot be sent.
  ///
  /// In en, this message translates to:
  /// **'Your request could not be sent right now. Please try again later.'**
  String get placeRequestUnavailable;

  /// Generic loading text.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get loadingMessage;

  /// Generic loading failure.
  ///
  /// In en, this message translates to:
  /// **'This could not be loaded. Please try again.'**
  String get loadFailed;

  /// Empty state of Y01.
  ///
  /// In en, this message translates to:
  /// **'You have no trips yet. Your finished trips will appear here.'**
  String get noTripsYet;

  /// Trip places on Y01/Y02.
  ///
  /// In en, this message translates to:
  /// **'{from} → {to}'**
  String tripRoute(String from, String to);

  /// Outcome of a finished trip.
  ///
  /// In en, this message translates to:
  /// **'Arrived'**
  String get tripArrived;

  /// Outcome of a trip ended before arrival.
  ///
  /// In en, this message translates to:
  /// **'Ended early'**
  String get tripEndedEarly;

  /// Relative day.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// Relative day.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// Trip row detail on Y01.
  ///
  /// In en, this message translates to:
  /// **'{day} · {outcome}'**
  String tripSummary(String day, String outcome);

  /// Trip times on Y02.
  ///
  /// In en, this message translates to:
  /// **'{day} · {start}–{end}'**
  String tripTimes(String day, String start, String end);

  /// Starts choosing the same destination again.
  ///
  /// In en, this message translates to:
  /// **'Repeat {place} trip'**
  String repeatTripAction(String place);

  /// Opens the newest trip.
  ///
  /// In en, this message translates to:
  /// **'View last trip'**
  String get viewLastTripAction;

  /// Title of Y02 for an arrived trip.
  ///
  /// In en, this message translates to:
  /// **'Trip completed'**
  String get tripCompletedTitle;

  /// Title of Y02 for a trip ended early.
  ///
  /// In en, this message translates to:
  /// **'Trip ended'**
  String get tripEndedTitle;

  /// Title when a trip is not one of the traveller's.
  ///
  /// In en, this message translates to:
  /// **'Trip not found'**
  String get tripNotFoundTitle;

  /// Message when a trip is not one of the traveller's.
  ///
  /// In en, this message translates to:
  /// **'This trip is not in your recent trips.'**
  String get tripNotFound;

  /// Title of L01 and the profile button's screen-reader name.
  ///
  /// In en, this message translates to:
  /// **'My profile'**
  String get profileTitle;

  /// Account role shown on the profile.
  ///
  /// In en, this message translates to:
  /// **'Traveller'**
  String get roleTravellerLabel;

  /// Account card title on the profile.
  ///
  /// In en, this message translates to:
  /// **'{name} • {role}'**
  String accountNameRole(String name, String role);

  /// Masked mobile number on the profile.
  ///
  /// In en, this message translates to:
  /// **'Mobile: {value}'**
  String accountMobile(String value);

  /// Email address on the profile.
  ///
  /// In en, this message translates to:
  /// **'Email: {value}'**
  String accountEmail(String value);

  /// Section heading on the profile.
  ///
  /// In en, this message translates to:
  /// **'Linked caretakers'**
  String get linkedCaretakersTitle;

  /// Shown when no caretaker is linked.
  ///
  /// In en, this message translates to:
  /// **'No caretakers are linked yet.'**
  String get noLinkedCaretakers;

  /// Status of a linked caretaker.
  ///
  /// In en, this message translates to:
  /// **'Linked'**
  String get linkedStatus;

  /// Starts linking a caretaker (3F).
  ///
  /// In en, this message translates to:
  /// **'Link a caretaker'**
  String get linkCaretakerAction;

  /// Returns from the profile to the traveller home.
  ///
  /// In en, this message translates to:
  /// **'Back to home'**
  String get backToHomeAction;

  /// Role name on the caretaker profile (L02).
  ///
  /// In en, this message translates to:
  /// **'Caretaker'**
  String get roleCaretakerLabel;

  /// C06 title before a traveller is chosen.
  ///
  /// In en, this message translates to:
  /// **'Your travellers'**
  String get caretakerHomeTitle;

  /// C06 title when several travellers are linked.
  ///
  /// In en, this message translates to:
  /// **'Choose a traveller'**
  String get chooseTravellerTitle;

  /// Shown above the linked travellers to choose from.
  ///
  /// In en, this message translates to:
  /// **'Choose a traveller to support.'**
  String get chooseTravellerMessage;

  /// C06 title for the chosen traveller.
  ///
  /// In en, this message translates to:
  /// **'{name}’s journey'**
  String travellerJourneyTitle(String name);

  /// Shown when a caretaker has no linked traveller.
  ///
  /// In en, this message translates to:
  /// **'No travellers are linked yet. Use Link a traveller to send a request.'**
  String get noLinkedTravellers;

  /// Opens journey progress (C08, later).
  ///
  /// In en, this message translates to:
  /// **'View progress'**
  String get viewProgressAction;

  /// Opens alerts (C09, later).
  ///
  /// In en, this message translates to:
  /// **'Alerts'**
  String get alertsAction;

  /// Opens the traveller's saved places (C12, later).
  ///
  /// In en, this message translates to:
  /// **'Saved places'**
  String get savedPlacesAction;

  /// Opens caretaker tools (C07).
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get moreAction;

  /// Goes back to choosing a traveller.
  ///
  /// In en, this message translates to:
  /// **'Choose another traveller'**
  String get changeTravellerAction;

  /// Section heading on L02.
  ///
  /// In en, this message translates to:
  /// **'Linked travellers'**
  String get linkedTravellersTitle;

  /// Status of the chosen traveller on L02.
  ///
  /// In en, this message translates to:
  /// **'Supporting now • Linked'**
  String get supportingNowStatus;

  /// Starts linking a traveller (3F).
  ///
  /// In en, this message translates to:
  /// **'Link a traveller'**
  String get linkTravellerAction;

  /// Returns from L02 to C06.
  ///
  /// In en, this message translates to:
  /// **'Back to journey'**
  String get backToJourneyAction;

  /// C07 title (Figma says Caregiver; FD22).
  ///
  /// In en, this message translates to:
  /// **'Caretaker tools'**
  String get caretakerToolsTitle;

  /// C07: which traveller the tools are for.
  ///
  /// In en, this message translates to:
  /// **'For {name}'**
  String toolsForTraveller(String name);

  /// C07: call the traveller (later).
  ///
  /// In en, this message translates to:
  /// **'Call {name}'**
  String callTravellerAction(String name);

  /// C07: journey history (C17, later).
  ///
  /// In en, this message translates to:
  /// **'Journey history'**
  String get journeyHistoryAction;

  /// C07: place requests from the traveller (later).
  ///
  /// In en, this message translates to:
  /// **'Place requests'**
  String get placeRequestsAction;

  /// Gallery section heading (debug only).
  ///
  /// In en, this message translates to:
  /// **'Menu rows'**
  String get galleryMenuRows;

  /// C12 empty state.
  ///
  /// In en, this message translates to:
  /// **'{name} has no saved places yet.'**
  String noPlacesForTraveller(String name);

  /// C12 when the link was removed.
  ///
  /// In en, this message translates to:
  /// **'You are no longer linked to {name}, so their places cannot be shown.'**
  String placesAccessDenied(String name);

  /// Returns to C06.
  ///
  /// In en, this message translates to:
  /// **'Back to dashboard'**
  String get backToDashboardAction;

  /// C12 action and C13 title.
  ///
  /// In en, this message translates to:
  /// **'Add a place'**
  String get addPlaceAction;

  /// C13 picture choice heading.
  ///
  /// In en, this message translates to:
  /// **'Picture'**
  String get placePictureLabel;

  /// Picture choice for a place that is not home, centre or market.
  ///
  /// In en, this message translates to:
  /// **'Other place'**
  String get placeKindOther;

  /// C13 name field.
  ///
  /// In en, this message translates to:
  /// **'Short place name'**
  String get placeNameLabel;

  /// Hint under the place name field.
  ///
  /// In en, this message translates to:
  /// **'For example, Asan Market or Office A'**
  String get placeNameHint;

  /// Validation: Other place without a name.
  ///
  /// In en, this message translates to:
  /// **'Give this place a name.'**
  String get placeNameMissing;

  /// Validation: name too long.
  ///
  /// In en, this message translates to:
  /// **'Use 40 characters or fewer.'**
  String get placeNameTooLong;

  /// No description provided for @chooseSavedPlaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a place'**
  String get chooseSavedPlaceTitle;

  /// Instruction above places within one category.
  ///
  /// In en, this message translates to:
  /// **'Choose which {category} you want to visit.'**
  String choosePlaceInCategory(String category);

  /// Fallback for legacy places without a short name.
  ///
  /// In en, this message translates to:
  /// **'{category} {number}'**
  String numberedPlaceLabel(String category, String number);

  /// Validation: duplicate name.
  ///
  /// In en, this message translates to:
  /// **'There is already a place called {place}.'**
  String placeNameTaken(String place);

  /// Says map location and route are not part of this form yet.
  ///
  /// In en, this message translates to:
  /// **'Choosing the place on a map and the familiar route will be added in a later version.'**
  String get placeMapLater;

  /// C14 title.
  ///
  /// In en, this message translates to:
  /// **'Check the place'**
  String get checkPlaceTitle;

  /// C14 primary action.
  ///
  /// In en, this message translates to:
  /// **'Save place'**
  String get savePlaceAction;

  /// C14: back to the form.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get editAction;

  /// C15 title.
  ///
  /// In en, this message translates to:
  /// **'{place} saved'**
  String placeSavedTitle(String place);

  /// C15 message.
  ///
  /// In en, this message translates to:
  /// **'The new place is ready for {name}.'**
  String placeSavedMessage(String name);

  /// C15 when the request was closed after saving.
  ///
  /// In en, this message translates to:
  /// **'{name}’s request is answered.'**
  String requestAnswered(String name);

  /// C15 when saving worked but closing the request did not.
  ///
  /// In en, this message translates to:
  /// **'The place is saved, but the request is still open. You can close it from Place requests.'**
  String get requestStillOpen;

  /// C15 action.
  ///
  /// In en, this message translates to:
  /// **'View places'**
  String get viewPlacesAction;

  /// X01 title.
  ///
  /// In en, this message translates to:
  /// **'Edit {place}'**
  String editPlaceTitle(String place);

  /// X01 primary action.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get saveChangesAction;

  /// X01 action.
  ///
  /// In en, this message translates to:
  /// **'Remove place'**
  String get removePlaceAction;

  /// X01/X02 when the place is gone.
  ///
  /// In en, this message translates to:
  /// **'This place is no longer saved.'**
  String get placeNoLongerSaved;

  /// X02 title.
  ///
  /// In en, this message translates to:
  /// **'Remove {place}?'**
  String removePlaceTitle(String place);

  /// X02 message.
  ///
  /// In en, this message translates to:
  /// **'This removes it from {name}’s saved places.'**
  String removePlaceMessage(String name);

  /// X02 safe choice.
  ///
  /// In en, this message translates to:
  /// **'Keep place'**
  String get keepPlaceAction;

  /// X02 confirm removal.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get removeAction;

  /// X03 title.
  ///
  /// In en, this message translates to:
  /// **'Place removed'**
  String get placeRemovedTitle;

  /// X03 message.
  ///
  /// In en, this message translates to:
  /// **'{place} was removed from {name}’s saved places.'**
  String placeRemovedMessage(String place, String name);

  /// X10 title.
  ///
  /// In en, this message translates to:
  /// **'Place updated'**
  String get placeUpdatedTitle;

  /// X10 message.
  ///
  /// In en, this message translates to:
  /// **'Your changes are saved for {name}.'**
  String placeUpdatedMessage(String name);

  /// Returns to C12.
  ///
  /// In en, this message translates to:
  /// **'Back to saved places'**
  String get backToPlacesAction;

  /// A change was refused because the link was removed.
  ///
  /// In en, this message translates to:
  /// **'You are no longer linked to {name}. Nothing was changed.'**
  String placeChangeDenied(String name);

  /// A change failed (for example no connection).
  ///
  /// In en, this message translates to:
  /// **'This could not be done. Please try again.'**
  String get changeFailed;

  /// Request list empty state.
  ///
  /// In en, this message translates to:
  /// **'There are no place requests right now.'**
  String get noPlaceRequests;

  /// Request row detail.
  ///
  /// In en, this message translates to:
  /// **'Asked for a new place'**
  String get placeRequestRowDetail;

  /// Request detail title.
  ///
  /// In en, this message translates to:
  /// **'Request from {name}'**
  String placeRequestFromTitle(String name);

  /// Request detail message.
  ///
  /// In en, this message translates to:
  /// **'{name} asked you to add a new place. Ask {name} which place they need, then add it.'**
  String placeRequestFromMessage(String name);

  /// Request detail secondary action.
  ///
  /// In en, this message translates to:
  /// **'Close request'**
  String get closeRequestAction;

  /// Close confirmation title.
  ///
  /// In en, this message translates to:
  /// **'Close this request?'**
  String get closeRequestTitle;

  /// Close confirmation message.
  ///
  /// In en, this message translates to:
  /// **'{name} can ask again later. No message is sent to {name}.'**
  String closeRequestMessage(String name);

  /// Close confirmation safe choice.
  ///
  /// In en, this message translates to:
  /// **'Keep request'**
  String get keepRequestAction;

  /// After closing a request.
  ///
  /// In en, this message translates to:
  /// **'Request closed'**
  String get requestClosedTitle;

  /// After closing a request.
  ///
  /// In en, this message translates to:
  /// **'{name}’s request is closed.'**
  String requestClosedMessage(String name);

  /// Returns to the request list.
  ///
  /// In en, this message translates to:
  /// **'Back to place requests'**
  String get backToRequestsAction;

  /// The request was already answered.
  ///
  /// In en, this message translates to:
  /// **'This request is no longer open.'**
  String get requestNotOpen;

  /// Closing refused because the link was removed.
  ///
  /// In en, this message translates to:
  /// **'You are no longer linked to this traveller. Nothing was changed.'**
  String get requestDenied;

  /// C06/C08: no active journey.
  ///
  /// In en, this message translates to:
  /// **'{name} is not sharing a journey right now.'**
  String notOnJourney(String name);

  /// C06: active journey.
  ///
  /// In en, this message translates to:
  /// **'On the way to {place}'**
  String onJourneyTo(String place);

  /// C06: the traveller's current step.
  ///
  /// In en, this message translates to:
  /// **'Now: {step}'**
  String currentStepLine(String step);

  /// When the journey snapshot was last updated.
  ///
  /// In en, this message translates to:
  /// **'Last update: {time}'**
  String lastUpdateAt(String time);

  /// Warning for an old journey snapshot.
  ///
  /// In en, this message translates to:
  /// **'The last update was at {time}. This may be out of date.'**
  String journeyStale(String time);

  /// C06: at least one alert is not yet seen.
  ///
  /// In en, this message translates to:
  /// **'There is a new alert.'**
  String get newAlertNotice;

  /// C06 status-card progress message while alerts load independently.
  ///
  /// In en, this message translates to:
  /// **'Checking alerts…'**
  String get alertsLoading;

  /// C06 notice when alerts fail but journey status remains available.
  ///
  /// In en, this message translates to:
  /// **'Alerts are not available right now. Journey information is still shown.'**
  String get alertsUnavailableJourneyStillShown;

  /// Journey, alerts or history after the link was removed.
  ///
  /// In en, this message translates to:
  /// **'You are no longer linked to {name}, so this cannot be shown.'**
  String notLinkedCannotShow(String name);

  /// C08 title.
  ///
  /// In en, this message translates to:
  /// **'Journey progress'**
  String get journeyProgressTitle;

  /// Step state label.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get stepDone;

  /// Step state label.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get stepNow;

  /// Step state label.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get stepNext;

  /// Step state label.
  ///
  /// In en, this message translates to:
  /// **'Then'**
  String get stepLater;

  /// One journey step with its state.
  ///
  /// In en, this message translates to:
  /// **'{state} · {step}'**
  String stepLine(String state, String step);

  /// Reloads the journey.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get checkAgainAction;

  /// Alert list empty state.
  ///
  /// In en, this message translates to:
  /// **'There are no alerts for {name}.'**
  String noAlerts(String name);

  /// C09 title for a HELP alert.
  ///
  /// In en, this message translates to:
  /// **'{name} needs help'**
  String alertHelpTitle(String name);

  /// C09 title for a late alert.
  ///
  /// In en, this message translates to:
  /// **'{name} said the bus is late'**
  String alertLateTitle(String name);

  /// Alert not yet seen.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get alertStatusNew;

  /// Alert marked as seen.
  ///
  /// In en, this message translates to:
  /// **'Seen'**
  String get alertStatusSeen;

  /// Alert row detail.
  ///
  /// In en, this message translates to:
  /// **'{when} · {status}'**
  String alertWhenStatus(String when, String status);

  /// The traveller's own words.
  ///
  /// In en, this message translates to:
  /// **'“{note}”'**
  String alertNote(String note);

  /// The last journey step reached.
  ///
  /// In en, this message translates to:
  /// **'Last step: {step}'**
  String alertLastStep(String step);

  /// When the alert was raised.
  ///
  /// In en, this message translates to:
  /// **'Sent: {when}'**
  String alertSent(String when);

  /// C09: acknowledge the alert.
  ///
  /// In en, this message translates to:
  /// **'Mark as seen'**
  String get markSeenAction;

  /// C10 title.
  ///
  /// In en, this message translates to:
  /// **'Alert marked as seen'**
  String get alertSeenTitle;

  /// C10 message; no delivery is claimed.
  ///
  /// In en, this message translates to:
  /// **'Contact {name} to help. {name} is not told automatically yet.'**
  String alertSeenMessage(String name);

  /// C09: acknowledged elsewhere.
  ///
  /// In en, this message translates to:
  /// **'This alert was already marked as seen.'**
  String get alertAlreadySeen;

  /// C09: alert not found.
  ///
  /// In en, this message translates to:
  /// **'This alert is no longer available.'**
  String get alertNotAvailable;

  /// Returns to the alert list.
  ///
  /// In en, this message translates to:
  /// **'Back to alerts'**
  String get backToAlertsAction;

  /// C17 empty state.
  ///
  /// In en, this message translates to:
  /// **'{name} has no finished trips yet.'**
  String noTripsForTraveller(String name);

  /// C18: trip not found.
  ///
  /// In en, this message translates to:
  /// **'This trip is not in this traveller’s history.'**
  String get tripNotInHistory;

  /// L03 intro.
  ///
  /// In en, this message translates to:
  /// **'Give this code to a person you trust.'**
  String get linkCodeIntro;

  /// L03 code card label.
  ///
  /// In en, this message translates to:
  /// **'Your short code'**
  String get linkCodeLabel;

  /// L03: when the code stops working.
  ///
  /// In en, this message translates to:
  /// **'Works until {time}. It can be used once.'**
  String linkCodeWorksUntil(String time);

  /// L03: expired code.
  ///
  /// In en, this message translates to:
  /// **'This code has expired. Make a new one.'**
  String get linkCodeExpired;

  /// L03 explanation.
  ///
  /// In en, this message translates to:
  /// **'Your caretaker enters this code in their caretaker account. They cannot see anything until you say yes.'**
  String get linkCodeExplain;

  /// Shown while links are kept only in this app session.
  ///
  /// In en, this message translates to:
  /// **'Test version: linking works only between accounts on this phone while the app is open.'**
  String get linkLocalOnly;

  /// L03: replace the code.
  ///
  /// In en, this message translates to:
  /// **'Make a new code'**
  String get newCodeAction;

  /// Returns to the profile.
  ///
  /// In en, this message translates to:
  /// **'Back to profile'**
  String get backToProfileAction;

  /// Traveller: caretakers waiting for an answer.
  ///
  /// In en, this message translates to:
  /// **'Requests to link'**
  String get linkRequestsTitle;

  /// Traveller: a waiting request.
  ///
  /// In en, this message translates to:
  /// **'Wants to link • Tap to answer'**
  String get linkRequestRowStatus;

  /// L04 intro.
  ///
  /// In en, this message translates to:
  /// **'Ask the traveller for their short code.'**
  String get enterCodeIntro;

  /// L04 field.
  ///
  /// In en, this message translates to:
  /// **'Linking code'**
  String get linkCodeFieldLabel;

  /// L04 primary action.
  ///
  /// In en, this message translates to:
  /// **'Send link request'**
  String get sendLinkRequestAction;

  /// L04: empty code.
  ///
  /// In en, this message translates to:
  /// **'Enter the code.'**
  String get linkCodeMissing;

  /// L04: unknown code.
  ///
  /// In en, this message translates to:
  /// **'This code is not right. Check it with the traveller.'**
  String get linkCodeInvalid;

  /// L04: expired code.
  ///
  /// In en, this message translates to:
  /// **'This code has expired. Ask the traveller for a new one.'**
  String get linkCodeExpiredError;

  /// L04: used code.
  ///
  /// In en, this message translates to:
  /// **'This code was already used. Ask the traveller for a new one.'**
  String get linkCodeUsed;

  /// L04: duplicate request.
  ///
  /// In en, this message translates to:
  /// **'You already asked {name}. Wait for {name} to answer.'**
  String linkAlreadyPending(String name);

  /// L04: already linked.
  ///
  /// In en, this message translates to:
  /// **'You are already linked to {name}.'**
  String linkAlreadyActive(String name);

  /// L04: wrong role or own account.
  ///
  /// In en, this message translates to:
  /// **'This code cannot be used with this account.'**
  String get linkNotAllowed;

  /// L05 title.
  ///
  /// In en, this message translates to:
  /// **'Request sent'**
  String get linkRequestSentTitle;

  /// L05 message.
  ///
  /// In en, this message translates to:
  /// **'Waiting for {name} to approve your request. A code does not give access until the traveller approves.'**
  String linkRequestSentMessage(String name);

  /// Caretaker: outgoing requests.
  ///
  /// In en, this message translates to:
  /// **'Requests you sent'**
  String get linkRequestsSentTitle;

  /// Caretaker: pending request.
  ///
  /// In en, this message translates to:
  /// **'Waiting for approval'**
  String get linkWaitingStatus;

  /// Caretaker: declined request.
  ///
  /// In en, this message translates to:
  /// **'Not approved'**
  String get linkDeclinedStatus;

  /// L06 title.
  ///
  /// In en, this message translates to:
  /// **'Approve caretaker?'**
  String get approveCaretakerTitle;

  /// L06 card.
  ///
  /// In en, this message translates to:
  /// **'Wants to support you on your journeys.'**
  String get approveCaretakerWants;

  /// L06 advice.
  ///
  /// In en, this message translates to:
  /// **'Only approve someone you know.'**
  String get approveOnlyKnown;

  /// L06: continue to the sharing details.
  ///
  /// In en, this message translates to:
  /// **'Yes, link caretaker'**
  String get yesLinkAction;

  /// L06: decline.
  ///
  /// In en, this message translates to:
  /// **'Decline request'**
  String get declineRequestAction;

  /// L06/T10: request already answered.
  ///
  /// In en, this message translates to:
  /// **'This request is no longer waiting.'**
  String get linkRequestGone;

  /// T10 title.
  ///
  /// In en, this message translates to:
  /// **'Share with {name}?'**
  String shareWithTitle(String name);

  /// T10: list intro.
  ///
  /// In en, this message translates to:
  /// **'If you say yes, {name} can:'**
  String shareIntro(String name);

  /// T10 list item.
  ///
  /// In en, this message translates to:
  /// **'see and change your saved places'**
  String get sharePlaces;

  /// T10 list item.
  ///
  /// In en, this message translates to:
  /// **'see your finished trips'**
  String get shareTrips;

  /// T10 list item.
  ///
  /// In en, this message translates to:
  /// **'see your journey steps and live GPS location while you travel'**
  String get shareJourney;

  /// T10 list item.
  ///
  /// In en, this message translates to:
  /// **'get your help alerts'**
  String get shareAlerts;

  /// T10: what is not shared.
  ///
  /// In en, this message translates to:
  /// **'{name} cannot see your password. Location is shared only during journeys you choose to share.'**
  String shareNot(String name);

  /// T10: unlinking is not built yet.
  ///
  /// In en, this message translates to:
  /// **'Stopping sharing will be added in a later version.'**
  String get shareStopLater;

  /// T10: approve.
  ///
  /// In en, this message translates to:
  /// **'Yes, share'**
  String get yesShareAction;

  /// T10: leave the request waiting.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notNowAction;

  /// L07 title.
  ///
  /// In en, this message translates to:
  /// **'Accounts linked'**
  String get linkedTitle;

  /// L07 message.
  ///
  /// In en, this message translates to:
  /// **'{name} can now support you during journeys.'**
  String linkedMessage(String name);

  /// L07 card.
  ///
  /// In en, this message translates to:
  /// **'{traveller} ↔ {caretaker}'**
  String linkedPair(String traveller, String caretaker);

  /// L07 card.
  ///
  /// In en, this message translates to:
  /// **'Link approved by traveller'**
  String get linkedApprovedBy;

  /// After declining.
  ///
  /// In en, this message translates to:
  /// **'Request declined'**
  String get requestDeclinedTitle;

  /// After declining.
  ///
  /// In en, this message translates to:
  /// **'{name} cannot see anything about you.'**
  String requestDeclinedMessage(String name);

  /// Screen-reader text of a code, read letter by letter.
  ///
  /// In en, this message translates to:
  /// **'{label}: {code}'**
  String codeSpoken(String label, String code);

  /// L08 connected-account title.
  ///
  /// In en, this message translates to:
  /// **'{name}’s account'**
  String accountOfTitle(String name);

  /// L08 status.
  ///
  /// In en, this message translates to:
  /// **'Linked to you'**
  String get linkedToYou;

  /// L08 for a traveller: what the caretaker sees.
  ///
  /// In en, this message translates to:
  /// **'{name} can see your saved places, trips, journey steps and help alerts.'**
  String caretakerCanSee(String name);

  /// L08 for a caretaker: what they see.
  ///
  /// In en, this message translates to:
  /// **'You can see {name}’s saved places, trips, journey steps and help alerts.'**
  String youCanSee(String name);

  /// L08: choose this traveller and open C06.
  ///
  /// In en, this message translates to:
  /// **'Support {name}'**
  String supportTravellerAction(String name);

  /// L08: start unlinking.
  ///
  /// In en, this message translates to:
  /// **'Unlink {name}'**
  String unlinkAction(String name);

  /// Unlink confirmation title.
  ///
  /// In en, this message translates to:
  /// **'Unlink {name}?'**
  String unlinkTitle(String name);

  /// Unlink confirmation for a traveller.
  ///
  /// In en, this message translates to:
  /// **'{name} will no longer see your saved places, trips, journeys or alerts. Your own places and trips stay with you. You can link again later with a new code.'**
  String unlinkTravellerMessage(String name);

  /// Unlink confirmation for a caretaker.
  ///
  /// In en, this message translates to:
  /// **'You will no longer see {name}’s places, trips, journeys or alerts, or get their place requests. {name}’s own places and trips are kept. {name} can give you a new code later.'**
  String unlinkCaretakerMessage(String name);

  /// Unlink confirmation: safe choice.
  ///
  /// In en, this message translates to:
  /// **'Keep link'**
  String get keepLinkAction;

  /// Unlink confirmation: confirm.
  ///
  /// In en, this message translates to:
  /// **'Unlink'**
  String get unlinkConfirmAction;

  /// After unlinking.
  ///
  /// In en, this message translates to:
  /// **'Accounts unlinked'**
  String get unlinkedTitle;

  /// After a traveller unlinks.
  ///
  /// In en, this message translates to:
  /// **'{name} can no longer see anything about you.'**
  String unlinkedTravellerMessage(String name);

  /// After a caretaker unlinks.
  ///
  /// In en, this message translates to:
  /// **'You can no longer see anything about {name}.'**
  String unlinkedCaretakerMessage(String name);

  /// L08/unlink when the link is gone.
  ///
  /// In en, this message translates to:
  /// **'This account is no longer linked.'**
  String get accountNoLongerLinked;

  /// J01 title.
  ///
  /// In en, this message translates to:
  /// **'Choose your route'**
  String get chooseRouteTitle;

  /// Route kind.
  ///
  /// In en, this message translates to:
  /// **'Easiest'**
  String get routeKindEasiest;

  /// Route kind.
  ///
  /// In en, this message translates to:
  /// **'Fastest'**
  String get routeKindFastest;

  /// Route kind.
  ///
  /// In en, this message translates to:
  /// **'Less walking'**
  String get routeKindLessWalking;

  /// Route button label with duration.
  ///
  /// In en, this message translates to:
  /// **'{kind} · {time}'**
  String routeKindWithTime(String kind, String time);

  /// Route duration.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String routeMinutes(String minutes);

  /// Route summary.
  ///
  /// In en, this message translates to:
  /// **'1 bus'**
  String get routeOneBus;

  /// Route summary.
  ///
  /// In en, this message translates to:
  /// **'{count} buses'**
  String routeBuses(String count);

  /// Route summary for a walking route.
  ///
  /// In en, this message translates to:
  /// **'No bus'**
  String get routeNoBus;

  /// Route summary.
  ///
  /// In en, this message translates to:
  /// **'change once'**
  String get routeChangeOnce;

  /// Route summary.
  ///
  /// In en, this message translates to:
  /// **'change {count} times'**
  String routeChanges(String count);

  /// Route summary.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min walk'**
  String routeWalk(String minutes);

  /// Route summary: number of steps.
  ///
  /// In en, this message translates to:
  /// **'{count} steps'**
  String routeSteps(String count);

  /// Route that cannot be started.
  ///
  /// In en, this message translates to:
  /// **'Not complete yet'**
  String get routeIncomplete;

  /// J01: no usable route.
  ///
  /// In en, this message translates to:
  /// **'No route is ready for {place} yet. Ask your caretaker for help.'**
  String noRoutes(String place);

  /// J02 title.
  ///
  /// In en, this message translates to:
  /// **'Your trip to {place}'**
  String routeOverviewTitle(String place);

  /// J02 numbered step.
  ///
  /// In en, this message translates to:
  /// **'{number}. {step}'**
  String routeStepLine(String number, String step);

  /// J02 primary action.
  ///
  /// In en, this message translates to:
  /// **'Start trip'**
  String get startTripAction;

  /// J02: back to J01.
  ///
  /// In en, this message translates to:
  /// **'Change route'**
  String get changeRouteAction;

  /// J02: incomplete route.
  ///
  /// In en, this message translates to:
  /// **'This route is not complete, so it cannot be started. Choose another route or ask your caretaker.'**
  String get routeIncompleteNotice;

  /// J02: route gone.
  ///
  /// In en, this message translates to:
  /// **'This route is no longer available.'**
  String get routeNotFound;

  /// Shown for practice route data.
  ///
  /// In en, this message translates to:
  /// **'Practice route: these are not real directions.'**
  String get practiceRouteNotice;

  /// Route summary: a single step.
  ///
  /// In en, this message translates to:
  /// **'1 step'**
  String get routeOneStep;

  /// Step heading (J03).
  ///
  /// In en, this message translates to:
  /// **'Walk to the bus stop'**
  String get stepTitleWalkToStop;

  /// Step heading (J04).
  ///
  /// In en, this message translates to:
  /// **'Get on the bus'**
  String get stepTitleBoard;

  /// Step heading (riding).
  ///
  /// In en, this message translates to:
  /// **'Ride the bus'**
  String get stepTitleRide;

  /// Step heading (R04).
  ///
  /// In en, this message translates to:
  /// **'Change buses'**
  String get stepTitleTransfer;

  /// Step heading (J05).
  ///
  /// In en, this message translates to:
  /// **'Get off the bus'**
  String get stepTitleGetOff;

  /// Step heading (J06).
  ///
  /// In en, this message translates to:
  /// **'Walk to {place}'**
  String stepTitleWalkToPlace(String place);

  /// Confirms the walking step.
  ///
  /// In en, this message translates to:
  /// **'I am at the stop'**
  String get stepDoneAtStop;

  /// Confirms boarding.
  ///
  /// In en, this message translates to:
  /// **'I am on the bus'**
  String get stepDoneOnBus;

  /// Confirms the riding step.
  ///
  /// In en, this message translates to:
  /// **'Next step'**
  String get stepDoneRide;

  /// Confirms a change of bus.
  ///
  /// In en, this message translates to:
  /// **'I am on the next bus'**
  String get stepDoneTransfer;

  /// Confirms getting off.
  ///
  /// In en, this message translates to:
  /// **'I got off safely'**
  String get stepDoneGotOff;

  /// Confirms the last step.
  ///
  /// In en, this message translates to:
  /// **'I am at {place}'**
  String stepDoneAtPlace(String place);

  /// J07 title.
  ///
  /// In en, this message translates to:
  /// **'You have arrived!'**
  String get arrivedTitle;

  /// J07 message; arrival is what the traveller confirmed, not GPS.
  ///
  /// In en, this message translates to:
  /// **'Well done, {name}. You said you are at {place}.'**
  String arrivedMessage(String name, String place);

  /// J07 message without a name.
  ///
  /// In en, this message translates to:
  /// **'Well done. You said you are at {place}.'**
  String arrivedMessageNoName(String place);

  /// J07: back home.
  ///
  /// In en, this message translates to:
  /// **'Finish trip'**
  String get finishTripAction;

  /// Journey screen without a journey.
  ///
  /// In en, this message translates to:
  /// **'There is no trip in progress.'**
  String get noTripInProgress;

  /// D01: opens practice mode.
  ///
  /// In en, this message translates to:
  /// **'Practice a trip'**
  String get practiceAction;

  /// Practice introduction.
  ///
  /// In en, this message translates to:
  /// **'This is practice only. The steps are made up. Do not follow them on a real street or bus.'**
  String get practiceIntro;

  /// Practice introduction.
  ///
  /// In en, this message translates to:
  /// **'Practice trips are not saved and are not sent to your caretaker.'**
  String get practiceNoRecord;

  /// Starts the practice journey.
  ///
  /// In en, this message translates to:
  /// **'Start practice'**
  String get startPracticeAction;

  /// Shown on every practice step.
  ///
  /// In en, this message translates to:
  /// **'Practice mode — not real directions'**
  String get practiceBanner;

  /// Destination name in practice mode.
  ///
  /// In en, this message translates to:
  /// **'the practice place'**
  String get practicePlace;

  /// Practice step.
  ///
  /// In en, this message translates to:
  /// **'Walk to the practice bus stop.'**
  String get practiceStepWalk;

  /// Practice step.
  ///
  /// In en, this message translates to:
  /// **'Pretend to get on the bus. Ask where it goes.'**
  String get practiceStepBoard;

  /// Practice step.
  ///
  /// In en, this message translates to:
  /// **'Pretend to ride. Count three stops.'**
  String get practiceStepRide;

  /// Practice step.
  ///
  /// In en, this message translates to:
  /// **'Pretend the bus has stopped. Get off carefully.'**
  String get practiceStepGetOff;

  /// Practice step.
  ///
  /// In en, this message translates to:
  /// **'Walk to the practice place.'**
  String get practiceStepWalkToPlace;

  /// Step screen: take a break.
  ///
  /// In en, this message translates to:
  /// **'Pause trip'**
  String get pauseTripAction;

  /// Boarding step: report a late bus.
  ///
  /// In en, this message translates to:
  /// **'Bus is late'**
  String get busLateAction;

  /// Pause screen title (Figma 1:1459).
  ///
  /// In en, this message translates to:
  /// **'Take a break'**
  String get pausedTitle;

  /// Pause screen message.
  ///
  /// In en, this message translates to:
  /// **'Continue when you are ready. You will start again at step {step}.'**
  String pausedMessage(String step);

  /// Resume from pause.
  ///
  /// In en, this message translates to:
  /// **'Continue trip'**
  String get continueTripAction;

  /// Opens sharing controls.
  ///
  /// In en, this message translates to:
  /// **'Journey sharing'**
  String get journeySharingAction;

  /// Starts ending the trip.
  ///
  /// In en, this message translates to:
  /// **'End trip'**
  String get endTripAction;

  /// End confirmation (Figma 1:1496).
  ///
  /// In en, this message translates to:
  /// **'End this trip?'**
  String get endTripTitle;

  /// End confirmation when sharing.
  ///
  /// In en, this message translates to:
  /// **'Your caretaker will see in Sarthi that you ended the trip. Journey updates will stop.'**
  String get endTripMessageShared;

  /// End confirmation without sharing.
  ///
  /// In en, this message translates to:
  /// **'Your trip will stop here.'**
  String get endTripMessage;

  /// Sign-out during a trip.
  ///
  /// In en, this message translates to:
  /// **'You are on a trip. Signing out ends it.'**
  String get endTripSignOutMessage;

  /// End confirmation: safe choice.
  ///
  /// In en, this message translates to:
  /// **'Keep travelling'**
  String get keepTravellingAction;

  /// End confirmation: confirm.
  ///
  /// In en, this message translates to:
  /// **'Yes, end trip'**
  String get yesEndTripAction;

  /// Sign-out during a trip: confirm.
  ///
  /// In en, this message translates to:
  /// **'End trip and sign out'**
  String get endAndSignOutAction;

  /// After ending a real trip.
  ///
  /// In en, this message translates to:
  /// **'You ended this trip. It is saved in your recent trips.'**
  String get tripEndedMessage;

  /// After ending a practice trip.
  ///
  /// In en, this message translates to:
  /// **'You ended this practice trip. It was not saved.'**
  String get practiceEndedMessage;

  /// Delay screen (Figma 1:1151).
  ///
  /// In en, this message translates to:
  /// **'The bus is late'**
  String get busLateTitle;

  /// Delay screen message.
  ///
  /// In en, this message translates to:
  /// **'Stay at the bus stop. You can wait or choose another route.'**
  String get busLateMessage;

  /// Delay screen when sharing.
  ///
  /// In en, this message translates to:
  /// **'Your caretaker can see this in Sarthi.'**
  String get busLateShared;

  /// Delay screen: wait.
  ///
  /// In en, this message translates to:
  /// **'Keep waiting'**
  String get keepWaitingAction;

  /// Delay screen: end and choose a route.
  ///
  /// In en, this message translates to:
  /// **'Choose another route'**
  String get chooseAnotherRouteAction;

  /// Waiting screen (Figma 1:1190).
  ///
  /// In en, this message translates to:
  /// **'Wait at the bus stop'**
  String get waitingTitle;

  /// Waiting screen message.
  ///
  /// In en, this message translates to:
  /// **'Take your time. Tap when your bus arrives.'**
  String get waitingMessage;

  /// Waiting screen: back to the step.
  ///
  /// In en, this message translates to:
  /// **'The bus is here'**
  String get busIsHereAction;

  /// Sharing screen (Figma 1:1720).
  ///
  /// In en, this message translates to:
  /// **'Share your journey'**
  String get sharingTitle;

  /// Sharing screen explanation.
  ///
  /// In en, this message translates to:
  /// **'While sharing is on, your linked caretakers can see your live GPS location, confirmed step, and when you pause, report a delay, end or arrive. Turn sharing off at any time to stop location updates.'**
  String get sharingExplain;

  /// Sharing on (Figma 1:1760).
  ///
  /// In en, this message translates to:
  /// **'Sharing is on. Your caretakers can see your journey steps and live GPS location.'**
  String get sharingOnStatus;

  /// Sharing off (Figma 1:1796).
  ///
  /// In en, this message translates to:
  /// **'Sharing is off. Your caretakers will not get updates about this trip.'**
  String get sharingOffStatus;

  /// Sharing screen.
  ///
  /// In en, this message translates to:
  /// **'Turn sharing on'**
  String get turnSharingOnAction;

  /// Sharing screen.
  ///
  /// In en, this message translates to:
  /// **'Turn sharing off'**
  String get turnSharingOffAction;

  /// Sharing screen without a caretaker.
  ///
  /// In en, this message translates to:
  /// **'No caretaker is linked, so nothing is shared.'**
  String get sharingNoCaretaker;

  /// Sharing screen in practice mode.
  ///
  /// In en, this message translates to:
  /// **'Practice trips are never shared.'**
  String get sharingPractice;

  /// Returns to the journey.
  ///
  /// In en, this message translates to:
  /// **'Back to my trip'**
  String get backToTripAction;

  /// Arrival when sharing.
  ///
  /// In en, this message translates to:
  /// **'Your caretaker can see in Sarthi that you arrived.'**
  String get arrivedShared;

  /// Another trip cannot start.
  ///
  /// In en, this message translates to:
  /// **'You already have a trip in progress.'**
  String get tripInProgressNotice;

  /// Opens the trip in progress.
  ///
  /// In en, this message translates to:
  /// **'Go to my trip'**
  String get goToMyTripAction;

  /// C06/C08 status.
  ///
  /// In en, this message translates to:
  /// **'{name} paused the journey'**
  String journeyPausedStatus(String name);

  /// C06/C08 status.
  ///
  /// In en, this message translates to:
  /// **'{name} said the bus is late'**
  String journeyDelayedStatus(String name);

  /// C06/C08 status.
  ///
  /// In en, this message translates to:
  /// **'{name} ended the journey early'**
  String journeyEndedStatus(String name);

  /// C06/C08 status.
  ///
  /// In en, this message translates to:
  /// **'{name} said they arrived at {place}'**
  String journeyArrivedStatus(String name, String place);

  /// C08: progress is traveller-confirmed.
  ///
  /// In en, this message translates to:
  /// **'Steps are marked only when {name} taps them. GPS location never advances a step.'**
  String journeyConfirmedNote(String name);

  /// J02: sharing status before starting (FD40).
  ///
  /// In en, this message translates to:
  /// **'Journey sharing will be on: your caretaker will see your journey steps and live GPS location.'**
  String get sharingBeforeStartOn;

  /// H02 title (Figma 1:1269).
  ///
  /// In en, this message translates to:
  /// **'Help is here'**
  String get helpTitle;

  /// H02 with one linked caretaker.
  ///
  /// In en, this message translates to:
  /// **'{name} is your trusted contact.'**
  String helpOneCaretaker(String name);

  /// H02 with several caretakers.
  ///
  /// In en, this message translates to:
  /// **'Your linked caretakers can help you.'**
  String get helpManyCaretakers;

  /// No caretaker to ask.
  ///
  /// In en, this message translates to:
  /// **'No caretaker is linked, so a help request cannot be sent. Ask an adult you trust who is near you.'**
  String get helpNoCaretaker;

  /// Shown on every help screen.
  ///
  /// In en, this message translates to:
  /// **'Sarthi is not an emergency service. If you are in danger now, ask a nearby adult or the police for help.'**
  String get emergencyNote;

  /// Sends a help request.
  ///
  /// In en, this message translates to:
  /// **'Send help request'**
  String get sendHelpAction;

  /// H02: lost assistance.
  ///
  /// In en, this message translates to:
  /// **'I feel lost'**
  String get feelLostAction;

  /// Get-off step: missed-stop assistance.
  ///
  /// In en, this message translates to:
  /// **'I missed my stop'**
  String get missedStopAction;

  /// Last walking step: cannot-find assistance.
  ///
  /// In en, this message translates to:
  /// **'I cannot find it'**
  String get cannotFindAction;

  /// H01 title (Figma 1:1230).
  ///
  /// In en, this message translates to:
  /// **'Stay in a safe place'**
  String get assistLostTitle;

  /// H01 guidance.
  ///
  /// In en, this message translates to:
  /// **'Move away from traffic. Stay where you are.'**
  String get assistLostMessage;

  /// Missed-stop assistance.
  ///
  /// In en, this message translates to:
  /// **'You missed your stop'**
  String get assistMissedTitle;

  /// Missed-stop guidance: stay calm, ask the driver or conductor, contact the caretaker; no directions.
  ///
  /// In en, this message translates to:
  /// **'Stay calm and stay on the bus for now. Ask the driver or conductor for help. Contact your caretaker before you get off somewhere you do not know.'**
  String get assistMissedMessage;

  /// Cannot-find assistance.
  ///
  /// In en, this message translates to:
  /// **'You cannot find it'**
  String get assistCannotFindTitle;

  /// Cannot-find guidance.
  ///
  /// In en, this message translates to:
  /// **'Stay where you are, somewhere safe. Do not walk around looking for it.'**
  String get assistCannotFindMessage;

  /// Help request assistance.
  ///
  /// In en, this message translates to:
  /// **'Ask for help'**
  String get assistHelpTitle;

  /// Help request guidance.
  ///
  /// In en, this message translates to:
  /// **'Send a help request. Your caretaker will see it in Sarthi.'**
  String get assistHelpMessage;

  /// Consent to include the step when sharing is off.
  ///
  /// In en, this message translates to:
  /// **'Also send my current step'**
  String get includeStepLabel;

  /// Explains the consent choice.
  ///
  /// In en, this message translates to:
  /// **'Journey sharing is off. Your step is sent only if you choose this.'**
  String get includeStepHint;

  /// Sharing on: the step goes with the request.
  ///
  /// In en, this message translates to:
  /// **'Your current step will be included.'**
  String get stepIncludedNote;

  /// Explicit, time-limited contact consent for an assistance alert.
  ///
  /// In en, this message translates to:
  /// **'Sending lets linked caretakers use your saved mobile number to call you about this request for 24 hours. If you have no saved number, they cannot call.'**
  String get alertContactConsentNote;

  /// Help request failed.
  ///
  /// In en, this message translates to:
  /// **'The help request could not be sent. Please try again.'**
  String get helpSendFailed;

  /// H06 title (Figma 1:1421).
  ///
  /// In en, this message translates to:
  /// **'Help request sent'**
  String get helpSentTitle;

  /// H06 message; no external delivery is claimed.
  ///
  /// In en, this message translates to:
  /// **'Your caretaker can see your request in Sarthi. Stay in a safe place.'**
  String get helpSentMessage;

  /// Help screens in practice mode.
  ///
  /// In en, this message translates to:
  /// **'Practice: no help request is sent.'**
  String get practiceHelpNote;

  /// H06 in practice mode.
  ///
  /// In en, this message translates to:
  /// **'Practice: this is what you would see. No request was sent.'**
  String get practiceHelpSentMessage;

  /// Returns to the journey step.
  ///
  /// In en, this message translates to:
  /// **'Back to my step'**
  String get backToStepAction;

  /// Caretaker alert title.
  ///
  /// In en, this message translates to:
  /// **'{name} feels lost'**
  String alertLostTitle(String name);

  /// Caretaker alert title.
  ///
  /// In en, this message translates to:
  /// **'{name} said they missed their stop'**
  String alertMissedStopTitle(String name);

  /// Caretaker alert title.
  ///
  /// In en, this message translates to:
  /// **'{name} cannot find the place'**
  String alertCannotFindTitle(String name);

  /// Listen while speaking: stops speech.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stopListenAction;

  /// No voice installed for the app language.
  ///
  /// In en, this message translates to:
  /// **'This phone has no {language} voice, so Sarthi cannot read this aloud. A voice can be added in the phone\'s text-to-speech settings.'**
  String speechUnavailable(String language);

  /// Speech engine failed.
  ///
  /// In en, this message translates to:
  /// **'Sarthi could not read this aloud on this phone.'**
  String get speechFailed;

  /// Language name in messages.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageNameEnglish;

  /// Language name in messages.
  ///
  /// In en, this message translates to:
  /// **'Nepali'**
  String get languageNameNepali;

  /// Closes a message.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get okAction;

  /// Call when several caretakers are linked.
  ///
  /// In en, this message translates to:
  /// **'Call a caretaker'**
  String get callCaretakerChoose;

  /// Caretaker picker.
  ///
  /// In en, this message translates to:
  /// **'Choose who to call.'**
  String get chooseCaretakerToCall;

  /// Call screen explanation.
  ///
  /// In en, this message translates to:
  /// **'Your phone app will open with {name}\'s number. You press call yourself. Sarthi cannot tell if the call is answered.'**
  String callExplain(String name);

  /// Masked number on the call screen.
  ///
  /// In en, this message translates to:
  /// **'Number: {number}'**
  String callNumber(String number);

  /// Opens the dialler.
  ///
  /// In en, this message translates to:
  /// **'Call on phone'**
  String get openPhoneAppAction;

  /// After opening the dialler (traveller).
  ///
  /// In en, this message translates to:
  /// **'The phone app was opened. If no one answers, stay in a safe place and try again or send a help request.'**
  String get callOpened;

  /// After opening the dialler (caretaker).
  ///
  /// In en, this message translates to:
  /// **'The phone app was opened.'**
  String get callOpenedCaretaker;

  /// Dialler could not open.
  ///
  /// In en, this message translates to:
  /// **'The phone app could not be opened on this phone.'**
  String get callFailed;

  /// No number for the linked person.
  ///
  /// In en, this message translates to:
  /// **'{name} has no phone number in Sarthi, so they cannot be called from here.'**
  String callNoNumber(String name);

  /// Honest call-screen state when alert-scoped contact lookup fails.
  ///
  /// In en, this message translates to:
  /// **'Contact information could not be checked. Please try again.'**
  String get callContactUnavailable;

  /// Call screen in practice mode.
  ///
  /// In en, this message translates to:
  /// **'Practice: no call is made and the phone app does not open.'**
  String get practiceCallNote;

  /// Practice call button.
  ///
  /// In en, this message translates to:
  /// **'Practise calling'**
  String get practiceCallAction;

  /// After the practice call button.
  ///
  /// In en, this message translates to:
  /// **'Practice: in a real trip, your phone app would open now.'**
  String get practiceCallDone;

  /// E01 title (Figma 1:1605).
  ///
  /// In en, this message translates to:
  /// **'Your settings'**
  String get settingsTitle;

  /// C19 title (Figma 1:2661; "Caregiver" there).
  ///
  /// In en, this message translates to:
  /// **'Caretaker settings'**
  String get caretakerSettingsTitle;

  /// Settings row.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageAction;

  /// Settings row.
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get textSizeAction;

  /// Settings row (E03).
  ///
  /// In en, this message translates to:
  /// **'Trusted caretakers'**
  String get trustedCaretakersAction;

  /// Caretaker settings row (C20).
  ///
  /// In en, this message translates to:
  /// **'SMS updates'**
  String get smsUpdatesAction;

  /// E08 title (Figma 1:1869).
  ///
  /// In en, this message translates to:
  /// **'Choose your language'**
  String get chooseLanguageTitle;

  /// Language choice, always in its own language.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageOptionEnglish;

  /// Language choice, always in its own language.
  ///
  /// In en, this message translates to:
  /// **'नेपाली'**
  String get languageOptionNepali;

  /// E08 note.
  ///
  /// In en, this message translates to:
  /// **'Sarthi will open in this language next time. The EN / नेपाली button at the top changes it too.'**
  String get languageSavedNote;

  /// E02 title.
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get textSizeTitle;

  /// Text-size choice.
  ///
  /// In en, this message translates to:
  /// **'Standard text'**
  String get textStandardOption;

  /// Text-size choice.
  ///
  /// In en, this message translates to:
  /// **'Large text'**
  String get textLargeOption;

  /// E02 status (Figma 1:1644).
  ///
  /// In en, this message translates to:
  /// **'Large text is on.'**
  String get largeTextOnStatus;

  /// E02 status.
  ///
  /// In en, this message translates to:
  /// **'Standard text is on.'**
  String get standardTextStatus;

  /// E02 note.
  ///
  /// In en, this message translates to:
  /// **'Your phone\'s own text size is always used. Large text makes it bigger again.'**
  String get textSizePhoneNote;

  /// A preference could not be saved.
  ///
  /// In en, this message translates to:
  /// **'This setting could not be saved. Please try again.'**
  String get settingSaveFailed;

  /// Sharing setting explanation.
  ///
  /// In en, this message translates to:
  /// **'Linking makes someone your caretaker. This setting decides whether new trips share confirmed steps, journey status and live GPS location. You can stop sharing at any time during a trip. Practice trips are never shared.'**
  String get sharingDefaultExplain;

  /// Sharing setting on.
  ///
  /// In en, this message translates to:
  /// **'New trips will be shared with your linked caretakers. You can turn sharing off during a trip.'**
  String get sharingDefaultOn;

  /// Sharing setting off.
  ///
  /// In en, this message translates to:
  /// **'New trips will not be shared. Your caretakers will not get trip updates.'**
  String get sharingDefaultOff;

  /// Turns the sharing setting on.
  ///
  /// In en, this message translates to:
  /// **'Share my trips'**
  String get shareTripsAction;

  /// Turns the sharing setting off.
  ///
  /// In en, this message translates to:
  /// **'Do not share my trips'**
  String get dontShareTripsAction;

  /// J02 when the setting is off.
  ///
  /// In en, this message translates to:
  /// **'Journey sharing will be off for this trip. You can change this in Settings.'**
  String get sharingBeforeStartOff;

  /// J02: opens the sharing setting.
  ///
  /// In en, this message translates to:
  /// **'Sharing settings'**
  String get sharingSettingsAction;

  /// E03 title (Figma 1:1680).
  ///
  /// In en, this message translates to:
  /// **'Your caretakers'**
  String get trustedCaretakersTitle;

  /// C20 explanation (Figma 1:2698).
  ///
  /// In en, this message translates to:
  /// **'Choose whether you want journey messages by SMS. Sending SMS is not available in this version, so no SMS is sent yet. Alerts in Sarthi always stay on.'**
  String get smsExplain;

  /// C21 status (Figma 1:2737).
  ///
  /// In en, this message translates to:
  /// **'Preference saved: SMS updates on. No SMS can be sent yet; you will see alerts in Sarthi.'**
  String get smsOnStatus;

  /// C22 status (Figma 1:2773).
  ///
  /// In en, this message translates to:
  /// **'SMS updates off. Alerts in Sarthi remain on.'**
  String get smsOffStatus;

  /// C20 action.
  ///
  /// In en, this message translates to:
  /// **'Turn SMS updates on'**
  String get turnSmsOnAction;

  /// C20 action.
  ///
  /// In en, this message translates to:
  /// **'Turn SMS updates off'**
  String get turnSmsOffAction;

  /// E07 title (Figma 1:1832).
  ///
  /// In en, this message translates to:
  /// **'Sign out?'**
  String get signOutTitle;

  /// E07 message.
  ///
  /// In en, this message translates to:
  /// **'You can sign in again later. Your language and text size stay the same.'**
  String get signOutMessage;

  /// E07 safe choice.
  ///
  /// In en, this message translates to:
  /// **'Stay signed in'**
  String get staySignedInAction;

  /// Short line under a Settings menu row.
  ///
  /// In en, this message translates to:
  /// **'On: new trips are shared'**
  String get sharingDetailOn;

  /// Short line under a Settings menu row.
  ///
  /// In en, this message translates to:
  /// **'Off: new trips are not shared'**
  String get sharingDetailOff;

  /// Short line under a Settings menu row.
  ///
  /// In en, this message translates to:
  /// **'Saved as on. No SMS is sent yet.'**
  String get smsDetailOn;

  /// Short line under a Settings menu row.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get smsDetailOff;

  /// T03 button: opens simple guidance; sends nothing.
  ///
  /// In en, this message translates to:
  /// **'Ask a caretaker for help'**
  String get askCaretakerHelpAction;

  /// Help before sign-in (no account data).
  ///
  /// In en, this message translates to:
  /// **'Getting help'**
  String get generalHelpTitle;

  /// Help before sign-in.
  ///
  /// In en, this message translates to:
  /// **'Sarthi cannot contact anyone until you sign in. Ask a person you trust to help you: your caretaker, someone in your family, or a teacher. Show them this screen.'**
  String get generalHelpMessage;

  /// Help before sign-in, shown when the role is known.
  ///
  /// In en, this message translates to:
  /// **'If you forgot your password, they can help you make a new one with Forgot password?.'**
  String get generalHelpPasswordNote;

  /// Return to the sign-in screen.
  ///
  /// In en, this message translates to:
  /// **'Back to sign in'**
  String get backToSignInAction;

  /// Caretaker HELP screen.
  ///
  /// In en, this message translates to:
  /// **'Help for caretakers'**
  String get caretakerHelpTitle;

  /// Caretaker HELP screen.
  ///
  /// In en, this message translates to:
  /// **'Help requests and updates from your travellers appear in Sarthi, under Alerts and on the journey screen.'**
  String get caretakerHelpMessage;

  /// Caretaker HELP screen.
  ///
  /// In en, this message translates to:
  /// **'Sarthi is not an emergency service. If a traveller may be in danger, call them yourself or contact local emergency services.'**
  String get caretakerHelpSafety;

  /// Caretaker HELP: opens the alert list for the chosen traveller.
  ///
  /// In en, this message translates to:
  /// **'Open alerts'**
  String get openAlertsAction;

  /// Network error: the request timed out.
  ///
  /// In en, this message translates to:
  /// **'The connection took too long. Please try again.'**
  String get apiErrorTimeout;

  /// Network error: no connection to the service.
  ///
  /// In en, this message translates to:
  /// **'Could not connect. Check your internet and try again.'**
  String get apiErrorNoConnection;

  /// Network error: the service returned an error.
  ///
  /// In en, this message translates to:
  /// **'The service could not finish this. Please try again later.'**
  String get apiErrorServiceFailed;

  /// Network error: the request was cancelled.
  ///
  /// In en, this message translates to:
  /// **'The request was stopped.'**
  String get apiErrorCancelled;

  /// Network error: any other failure.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get apiErrorUnknown;

  /// Network error: the session ended or was refused (401).
  ///
  /// In en, this message translates to:
  /// **'Please sign in again.'**
  String get apiErrorSignInAgain;

  /// Network error: the account may not do this (403).
  ///
  /// In en, this message translates to:
  /// **'You cannot do this with this account.'**
  String get apiErrorNotAllowed;

  /// Network error: the item no longer exists or cannot be seen (404).
  ///
  /// In en, this message translates to:
  /// **'This is no longer available.'**
  String get apiErrorNotFound;

  /// Network error: already done, already pending or no longer pending (409).
  ///
  /// In en, this message translates to:
  /// **'This has already changed. Please check and try again.'**
  String get apiErrorConflict;

  /// Network error: the server refused the values (400/422).
  ///
  /// In en, this message translates to:
  /// **'Please check what you entered and try again.'**
  String get apiErrorInvalidInput;

  /// Network error: rate limited (429). No countdown is shown.
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Please wait a while, then try again.'**
  String get apiErrorTooManyTries;

  /// Network error: the service or database is unavailable (503).
  ///
  /// In en, this message translates to:
  /// **'Sarthi is not available right now. Please try again later.'**
  String get apiErrorServiceUnavailable;

  /// No description provided for @sessionRestoring.
  ///
  /// In en, this message translates to:
  /// **'Checking your secure sign-in. Please wait.'**
  String get sessionRestoring;

  /// No description provided for @chooseRequestCaretakerMessage.
  ///
  /// In en, this message translates to:
  /// **'Choose the caretaker who should help add this place.'**
  String get chooseRequestCaretakerMessage;

  /// No description provided for @placeRequestBackendText.
  ///
  /// In en, this message translates to:
  /// **'Please help me add a new familiar place.'**
  String get placeRequestBackendText;

  /// No description provided for @editDisplayNameAction.
  ///
  /// In en, this message translates to:
  /// **'Edit name'**
  String get editDisplayNameAction;

  /// No description provided for @editDisplayNameTitle.
  ///
  /// In en, this message translates to:
  /// **'Change your name'**
  String get editDisplayNameTitle;

  /// No description provided for @cancelLinkRequestTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel this link request?'**
  String get cancelLinkRequestTitle;

  /// No description provided for @cancelLinkRequestMessage.
  ///
  /// In en, this message translates to:
  /// **'The traveller will no longer see this request. You can ask again with a new code.'**
  String get cancelLinkRequestMessage;

  /// No description provided for @liveLocationTitle.
  ///
  /// In en, this message translates to:
  /// **'Live location'**
  String get liveLocationTitle;

  /// No description provided for @trackingActive.
  ///
  /// In en, this message translates to:
  /// **'Live tracking is connected'**
  String get trackingActive;

  /// No description provided for @trackingStarting.
  ///
  /// In en, this message translates to:
  /// **'Connecting to live tracking'**
  String get trackingStarting;

  /// No description provided for @trackingDisconnected.
  ///
  /// In en, this message translates to:
  /// **'Connection lost. Trying again.'**
  String get trackingDisconnected;

  /// No description provided for @trackingUnavailable.
  ///
  /// In en, this message translates to:
  /// **'GPS location is unavailable'**
  String get trackingUnavailable;

  /// No description provided for @trackingOff.
  ///
  /// In en, this message translates to:
  /// **'Live location sharing is off'**
  String get trackingOff;

  /// No description provided for @travellerGpsConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting live GPS sharing. No location has been delivered yet.'**
  String get travellerGpsConnecting;

  /// No description provided for @travellerGpsSharingActive.
  ///
  /// In en, this message translates to:
  /// **'Live GPS location sharing is active.'**
  String get travellerGpsSharingActive;

  /// No description provided for @travellerGpsPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Live GPS cannot start because location permission was denied. Allow location access in your phone settings.'**
  String get travellerGpsPermissionDenied;

  /// No description provided for @travellerGpsServiceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Live GPS cannot start because your phone\'s location service is unavailable.'**
  String get travellerGpsServiceUnavailable;

  /// No description provided for @travellerGpsConnectionLost.
  ///
  /// In en, this message translates to:
  /// **'Live GPS is not reaching your caretakers because its connection was lost. Reconnecting now.'**
  String get travellerGpsConnectionLost;

  /// No description provided for @travellerGpsUpdateRejected.
  ///
  /// In en, this message translates to:
  /// **'The latest GPS location was not accepted by the server. Live location is not being delivered.'**
  String get travellerGpsUpdateRejected;

  /// No description provided for @noLiveLocation.
  ///
  /// In en, this message translates to:
  /// **'No GPS location has been received yet.'**
  String get noLiveLocation;

  /// No description provided for @liveLocationStale.
  ///
  /// In en, this message translates to:
  /// **'This location is old. The traveller may be offline.'**
  String get liveLocationStale;

  /// No description provided for @liveLocationUpdated.
  ///
  /// In en, this message translates to:
  /// **'Last location update: {time}'**
  String liveLocationUpdated(String time);

  /// No description provided for @mapMarkerLabel.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s latest GPS location'**
  String mapMarkerLabel(String name);

  /// No description provided for @openStreetMapAttribution.
  ///
  /// In en, this message translates to:
  /// **'OpenStreetMap contributors'**
  String get openStreetMapAttribution;

  /// No description provided for @trackingNotificationTitle.
  ///
  /// In en, this message translates to:
  /// **'SARTHI journey sharing'**
  String get trackingNotificationTitle;

  /// No description provided for @trackingNotificationText.
  ///
  /// In en, this message translates to:
  /// **'Your live location is shared with linked caretakers.'**
  String get trackingNotificationText;

  /// No description provided for @trackingNotificationChannel.
  ///
  /// In en, this message translates to:
  /// **'Journey location sharing'**
  String get trackingNotificationChannel;

  /// No description provided for @journeySyncOnline.
  ///
  /// In en, this message translates to:
  /// **'Online. Your journey progress is saved.'**
  String get journeySyncOnline;

  /// No description provided for @journeySyncOffline.
  ///
  /// In en, this message translates to:
  /// **'You are offline. You can keep following the saved steps. Progress will send later, but HELP alerts and live location cannot reach your caretakers now.'**
  String get journeySyncOffline;

  /// No description provided for @journeySyncing.
  ///
  /// In en, this message translates to:
  /// **'Back online. Sending your saved journey progress in order.'**
  String get journeySyncing;

  /// No description provided for @journeySyncFailed.
  ///
  /// In en, this message translates to:
  /// **'Your progress is safe on this phone, but it could not be sent. Try again when the connection is ready.'**
  String get journeySyncFailed;

  /// No description provided for @journeySyncConflict.
  ///
  /// In en, this message translates to:
  /// **'Your progress is safe on this phone, but it does not match the journey on the server. Do not start another trip; try again or ask a trusted person for help.'**
  String get journeySyncConflict;

  /// No description provided for @journeySyncSessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Your progress is safe on this phone, but your session ended. Sign in again before it can be sent.'**
  String get journeySyncSessionExpired;

  /// No description provided for @retrySyncAction.
  ///
  /// In en, this message translates to:
  /// **'Try sending progress again'**
  String get retrySyncAction;

  /// No description provided for @offlineHelpUnavailable.
  ///
  /// In en, this message translates to:
  /// **'You are offline. HELP requests and live location cannot reach your caretakers. You can still call with the phone app if a number is available.'**
  String get offlineHelpUnavailable;

  /// No description provided for @placeWork.
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get placeWork;

  /// No description provided for @routeKindWalking.
  ///
  /// In en, this message translates to:
  /// **'Walking'**
  String get routeKindWalking;

  /// No description provided for @routeKindWalkingBus.
  ///
  /// In en, this message translates to:
  /// **'Walking + Bus'**
  String get routeKindWalkingBus;

  /// No description provided for @destinationLocationTitle.
  ///
  /// In en, this message translates to:
  /// **'Destination on map'**
  String get destinationLocationTitle;

  /// No description provided for @moveMapPinHint.
  ///
  /// In en, this message translates to:
  /// **'Move the map, then place the pin at the exact point.'**
  String get moveMapPinHint;

  /// No description provided for @placePinAction.
  ///
  /// In en, this message translates to:
  /// **'Place pin here'**
  String get placePinAction;

  /// No description provided for @startingPointTitle.
  ///
  /// In en, this message translates to:
  /// **'Starting point'**
  String get startingPointTitle;

  /// No description provided for @savedStartingPoint.
  ///
  /// In en, this message translates to:
  /// **'Saved place'**
  String get savedStartingPoint;

  /// No description provided for @mapStartingPoint.
  ///
  /// In en, this message translates to:
  /// **'Choose a starting point on the map'**
  String get mapStartingPoint;

  /// No description provided for @travellerCurrentLocation.
  ///
  /// In en, this message translates to:
  /// **'Traveller\'s current location'**
  String get travellerCurrentLocation;

  /// No description provided for @currentLocationExplain.
  ///
  /// In en, this message translates to:
  /// **'The Traveller\'s GPS position is resolved when navigation starts, after permission is granted.'**
  String get currentLocationExplain;

  /// No description provided for @routeTypeTitle.
  ///
  /// In en, this message translates to:
  /// **'Route type'**
  String get routeTypeTitle;

  /// No description provided for @boardingPointTitle.
  ///
  /// In en, this message translates to:
  /// **'Bus boarding point'**
  String get boardingPointTitle;

  /// No description provided for @exitPointTitle.
  ///
  /// In en, this message translates to:
  /// **'Bus exit point'**
  String get exitPointTitle;

  /// No description provided for @routePreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Preview instructions'**
  String get routePreviewTitle;

  /// No description provided for @routePreviewFailed.
  ///
  /// In en, this message translates to:
  /// **'Walking directions could not be generated. Check the points and try again.'**
  String get routePreviewFailed;

  /// No description provided for @realGpsMode.
  ///
  /// In en, this message translates to:
  /// **'Real GPS navigation'**
  String get realGpsMode;

  /// No description provided for @simulationMode.
  ///
  /// In en, this message translates to:
  /// **'Navigation simulation'**
  String get simulationMode;

  /// No description provided for @chooseNavigationMode.
  ///
  /// In en, this message translates to:
  /// **'Choose navigation mode'**
  String get chooseNavigationMode;

  /// No description provided for @simulationNotice.
  ///
  /// In en, this message translates to:
  /// **'Simulation uses configured waypoints. It is not the Traveller\'s actual location.'**
  String get simulationNotice;

  /// No description provided for @liveGpsLabel.
  ///
  /// In en, this message translates to:
  /// **'Live GPS'**
  String get liveGpsLabel;

  /// No description provided for @simulationLabel.
  ///
  /// In en, this message translates to:
  /// **'Simulation'**
  String get simulationLabel;

  /// No description provided for @routeProgressLegend.
  ///
  /// In en, this message translates to:
  /// **'Light route: completed. Dark route: remaining.'**
  String get routeProgressLegend;

  /// No description provided for @confirmedProgressMarker.
  ///
  /// In en, this message translates to:
  /// **'Last confirmed journey waypoint'**
  String get confirmedProgressMarker;

  /// No description provided for @currentLocationNeedsRealGps.
  ///
  /// In en, this message translates to:
  /// **'Traveller\'s current location requires Real GPS navigation.'**
  String get currentLocationNeedsRealGps;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ne'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ne':
      return AppLocalizationsNe();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
