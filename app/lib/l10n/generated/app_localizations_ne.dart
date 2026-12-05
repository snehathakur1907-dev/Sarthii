// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Nepali (`ne`).
class AppLocalizationsNe extends AppLocalizations {
  AppLocalizationsNe([String locale = 'ne']) : super(locale);

  @override
  String get sarthiBrand => 'SARTHI';

  @override
  String get travelGuideTagline => 'तपाईंको यात्रा साथी';

  @override
  String get applicationFoundation => 'सार्थी एपको आधार';

  @override
  String get logoSemantics => 'सार्थीको लोगो: दुई स्थान चिन्ह जोड्ने बाटो';

  @override
  String get nextAction => 'अर्को';

  @override
  String get namedRouteAction => 'नामबाट';

  @override
  String get routeIconLabel => 'मार्ग';

  @override
  String get navigationCheckTitle => 'पृष्ठ जाँच';

  @override
  String get routesConnected => 'पृष्ठहरू जोडिएका छन्।';

  @override
  String get pageUnavailable => 'यो पृष्ठ उपलब्ध छैन';

  @override
  String get returnToFoundation => 'सार्थीको सुरु पृष्ठमा फर्कनुहोस्।';

  @override
  String get homeAction => 'सुरु';

  @override
  String get backAction => 'पछाडि';

  @override
  String get languageLabel => 'भाषा';

  @override
  String get englishOption => 'English';

  @override
  String get nepaliOption => 'नेपाली';

  @override
  String selectedLanguage(String language) {
    return 'छानिएको भाषा: $language';
  }

  @override
  String get languageSaveFailed =>
      'भाषा सेभ हुन सकेन। फेरि छानेर प्रयास गर्नुहोस्।';

  @override
  String get headerWordmark => 'Sarthi';

  @override
  String get languageSwitchLabel => 'EN / नेपाली';

  @override
  String get languageSwitchSemantics => 'भाषा बदल्नुहोस्';

  @override
  String get listenAction => 'सुन्नुहोस्';

  @override
  String get helpAction => 'सहयोग';

  @override
  String get showPassword => 'पासवर्ड देखाउनुहोस्';

  @override
  String get hidePassword => 'पासवर्ड लुकाउनुहोस्';

  @override
  String get artworkPlace => 'नक्सा चिन्ह';

  @override
  String get artworkBus => 'निलो माइक्रोबस';

  @override
  String get artworkDone => 'सुनौलो तारा';

  @override
  String get artworkHelp => 'चेतावनी चिन्ह';

  @override
  String get artworkHome => 'घर';

  @override
  String get artworkCentre => 'केन्द्र';

  @override
  String get artworkMarket => 'बजार';

  @override
  String get artworkWalk => 'हिँडिरहेको व्यक्ति';

  @override
  String get artworkTraveller => 'यात्री';

  @override
  String get artworkCaretaker => 'हेरचाहकर्ता';

  @override
  String get artworkPhone => 'फोन';

  @override
  String get galleryOpenAction => 'कम्पोनेन्ट ग्यालरी';

  @override
  String get galleryTitle => 'कम्पोनेन्ट ग्यालरी';

  @override
  String get galleryButtons => 'बटनहरू';

  @override
  String get galleryFields => 'फिल्डहरू';

  @override
  String get galleryIllustrations => 'चित्रहरू';

  @override
  String get gallerySteps => 'चरण लेबलहरू';

  @override
  String get galleryPeople => 'जोडिएका व्यक्तिहरू';

  @override
  String get galleryPrimarySample => 'यात्रा सुरु गर्नुहोस्';

  @override
  String get galleryRouteSample => 'सजिलो बाटो';

  @override
  String get galleryRouteDetail => 'नमूना बाटो विवरण';

  @override
  String get galleryFieldLabel => 'इमेल वा मोबाइल';

  @override
  String get galleryPasswordLabel => 'पासवर्ड';

  @override
  String get galleryErrorSample => 'कृपया जाँचेर फेरि प्रयास गर्नुहोस्।';

  @override
  String get gallerySampleName => 'नमूना व्यक्ति';

  @override
  String get gallerySampleStatus => 'जोडिएको (नमूना डाटा)';

  @override
  String get galleryNoAction => 'अहिलेसम्म कुनै कार्य छैन';

  @override
  String get galleryTemporaryNote =>
      'मूल चित्र स्वीकृत नभएसम्म खैरो चिन्हहरू अस्थायी हुन्।';

  @override
  String stepIndicator(String current, String total) {
    return 'चरण $current / $total';
  }

  @override
  String stepIndicatorSemantics(String current, String total) {
    return 'चरण $current, जम्मा $total';
  }

  @override
  String galleryLastAction(String action) {
    return 'पछिल्लो कार्य: $action';
  }

  @override
  String get roleTravellerCard => 'यात्री';

  @override
  String get roleCaretakerCard => 'हेरचाहकर्ता';

  @override
  String get newPlaceCard => 'नयाँ ठाउँ';

  @override
  String get galleryRoles => 'भूमिका कार्डहरू';

  @override
  String get galleryDestinations => 'गन्तव्य कार्डहरू';

  @override
  String get gallerySampleHome => 'घर';

  @override
  String get gallerySampleCentre => 'काम / केन्द्र';

  @override
  String get gallerySampleMarket => 'बजार';

  @override
  String get welcomeStartAction => 'सुरु गर्नुहोस्';

  @override
  String get roleChoiceTitle => 'तपाईं को हुनुहुन्छ?';

  @override
  String get iAmTravellingAction => 'म यात्रा गर्दैछु';

  @override
  String get iAmCaretakerAction => 'म हेरचाहकर्ता हुँ';

  @override
  String get travellerSignInTitle => 'यात्री साइन इन';

  @override
  String get caretakerSignInTitle => 'हेरचाहकर्ता साइन इन';

  @override
  String get signInIntro => 'जारी राख्न आफ्नो विवरण लेख्नुहोस्।';

  @override
  String get identifierLabel => 'इमेल वा मोबाइल नम्बर';

  @override
  String get identifierHint => 'इमेल वा मोबाइल लेख्नुहोस्';

  @override
  String get emailLabel => 'इमेल';

  @override
  String get emailHint => 'आफ्नो इमेल लेख्नुहोस्';

  @override
  String get mobileLabel => 'मोबाइल नम्बर';

  @override
  String get mobileHint => 'जस्तै 98XXXXXXXX';

  @override
  String get confirmPasswordLabel => 'पासवर्ड फेरि लेख्नुहोस्';

  @override
  String get emailMissing => 'कृपया आफ्नो इमेल लेख्नुहोस्।';

  @override
  String get emailInvalid => 'कृपया आफ्नो इमेल जाँच्नुहोस्।';

  @override
  String get mobileMissing => 'कृपया आफ्नो मोबाइल नम्बर लेख्नुहोस्।';

  @override
  String get mobileInvalid => 'कृपया आफ्नो मोबाइल नम्बर जाँच्नुहोस्।';

  @override
  String get passwordMismatch => 'दुवै पासवर्ड एउटै छैनन्।';

  @override
  String get passwordLabel => 'पासवर्ड';

  @override
  String get loginAction => 'सार्थीमा लगइन गर्नुहोस्';

  @override
  String get backToRoleAction => 'भूमिका छनोटमा फर्कनुहोस्';

  @override
  String get identifierMissing =>
      'कृपया आफ्नो इमेल वा मोबाइल नम्बर लेख्नुहोस्।';

  @override
  String get identifierInvalid =>
      'कृपया आफ्नो इमेल वा मोबाइल नम्बर जाँच्नुहोस्।';

  @override
  String get passwordMissing => 'कृपया आफ्नो पासवर्ड लेख्नुहोस्।';

  @override
  String get signInUnavailable =>
      'अहिले साइन इन भइरहेको छैन। कृपया पछि फेरि प्रयास गर्नुहोस्।';

  @override
  String get signInRateLimited =>
      'धेरै पटक साइन इन प्रयास भयो। केही समय पर्खेर फेरि प्रयास गर्नुहोस्।';

  @override
  String get signInUseTraveller =>
      'यी विवरण यात्री खाताका हुन्। पछाडि गएर यात्री छान्नुहोस्।';

  @override
  String get signInUseCaretaker =>
      'यी विवरण हेरचाहकर्ता खाताका हुन्। पछाडि गएर हेरचाहकर्ता छान्नुहोस्।';

  @override
  String get openWelcomeAction => 'स्वागत पृष्ठ';

  @override
  String get forgotPasswordAction => 'पासवर्ड बिर्सनुभयो?';

  @override
  String get createAccountAction => 'खाता बनाउनुहोस्';

  @override
  String get signInFailedTitle => 'फेरि पासवर्ड प्रयास गर्नुहोस्';

  @override
  String get signInFailedMessage => 'त्यो इमेल, मोबाइल नम्बर वा पासवर्ड मिलेन।';

  @override
  String get tryAgainAction => 'फेरि प्रयास गर्नुहोस्';

  @override
  String get registerTravellerTitle => 'आफ्नो खाता बनाउनुहोस्';

  @override
  String get registerCaretakerTitle => 'हेरचाहकर्ता खाता';

  @override
  String get registerIntro =>
      'आफ्नो नाम, इमेल, मोबाइल नम्बर र पासवर्ड लेख्नुहोस्।';

  @override
  String get nameLabel => 'नाम';

  @override
  String passwordRule(String count) {
    return 'कम्तीमा $count अक्षर प्रयोग गर्नुहोस्।';
  }

  @override
  String get continueAction => 'जारी राख्नुहोस्';

  @override
  String get nameMissing => 'कृपया आफ्नो नाम लेख्नुहोस्।';

  @override
  String passwordTooShort(String count) {
    return 'कृपया कम्तीमा $count अक्षर प्रयोग गर्नुहोस्।';
  }

  @override
  String get passwordTooLong =>
      'यो पासवर्ड धेरै लामो छ। ७२ बाइटभन्दा लामो नहुने पासफ्रेज प्रयोग गर्नुहोस्।';

  @override
  String get passwordCompromised =>
      'यो पासवर्ड धेरैलाई थाहा भएकोले सुरक्षित छैन। कृपया अर्को पासफ्रेज छान्नुहोस्।';

  @override
  String get reviewTitle => 'आफ्नो विवरण जाँच्नुहोस्';

  @override
  String reviewName(String name) {
    return 'नाम: $name';
  }

  @override
  String reviewEmail(String value) {
    return 'इमेल: $value';
  }

  @override
  String reviewMobile(String value) {
    return 'मोबाइल: $value';
  }

  @override
  String get reviewPassword => 'पासवर्ड: ••••••••';

  @override
  String get editDetailsAction => 'विवरण सच्याउनुहोस्';

  @override
  String get registerDuplicate =>
      'यो इमेल वा मोबाइल नम्बरको खाता पहिले नै छ। साइन इन गरेर हेर्नुहोस्।';

  @override
  String get registerUnavailable =>
      'अहिले खाता बन्न सकेन। कृपया पछि फेरि प्रयास गर्नुहोस्।';

  @override
  String get registerInvalidDetails =>
      'केही विवरण स्वीकार भएनन्। विवरण सच्याउनुहोस् छानेर आफ्नो इमेल, मोबाइल नम्बर र पासवर्ड जाँच्नुहोस्।';

  @override
  String get registeredTitle => 'तपाईंको खाता तयार छ';

  @override
  String get registeredMessage =>
      'अब आफ्नो इमेल वा मोबाइल नम्बर र पासवर्डले साइन इन गर्न सक्नुहुन्छ।';

  @override
  String get signInAction => 'साइन इन गर्नुहोस्';

  @override
  String get resetTitle => 'आफ्नो पासवर्ड रिसेट गर्नुहोस्';

  @override
  String get resetIntro => 'आफ्नो खातामा दर्ता भएको इमेल लेख्नुहोस्।';

  @override
  String get sendCodeAction => 'रिसेट कोड पठाउनुहोस्';

  @override
  String get resetUnavailable =>
      'अहिले पासवर्ड रिसेट उपलब्ध छैन। कुनै कोड पठाइएको छैन। कृपया पछि फेरि प्रयास गर्नुहोस्।';

  @override
  String get codeTitlePhone => 'आफ्नो फोन हेर्नुहोस्';

  @override
  String get codeTitleEmail => 'आफ्नो इमेल हेर्नुहोस्';

  @override
  String get codeIntro =>
      'यो इमेल दर्ता भएको छ र सन्देश स्वीकार भयो भने, इमेलमा आएको ६-अङ्कको कोड लेख्नुहोस्।';

  @override
  String get codeLabel => 'कोड';

  @override
  String get codeMissing => 'कृपया कोड लेख्नुहोस्।';

  @override
  String get codeFormatInvalid => 'इमेलमा आएका सबै ६ अङ्क लेख्नुहोस्।';

  @override
  String get codeInvalid =>
      'त्यो कोड मिलेन। कृपया जाँचेर फेरि प्रयास गर्नुहोस्।';

  @override
  String get resendCodeAction => 'नयाँ कोड पठाउनुहोस्';

  @override
  String get codeResent => 'नयाँ कोड माग गरियो।';

  @override
  String get codeExpired =>
      'यो कोडको समय सकियो। नयाँ कोड पठाएर फेरि प्रयास गर्नुहोस्।';

  @override
  String get codeAttemptsExceeded =>
      'धेरै पटक गलत कोड लेखियो। जारी राख्न नयाँ कोड पठाउनुहोस्।';

  @override
  String get resetRateLimited => 'अर्को कोड माग्नुअघि केही बेर पर्खनुहोस्।';

  @override
  String get resetAuthorizationExpired =>
      'यो रिसेटको समय सकियो वा पहिले नै प्रयोग भयो। नयाँ कोड लिन फेरि सुरु गर्नुहोस्।';

  @override
  String resendCodeCountdown(String count) {
    return '$count सेकेन्डपछि नयाँ कोड पठाउनुहोस्';
  }

  @override
  String get newPasswordTitle => 'नयाँ पासवर्ड बनाउनुहोस्';

  @override
  String get newPasswordIntro => 'सम्झन सकिने पासवर्ड छान्नुहोस्।';

  @override
  String get newPasswordLabel => 'नयाँ पासवर्ड';

  @override
  String get passwordChangedTitle => 'पासवर्ड परिवर्तन भयो';

  @override
  String get passwordChangedMessage =>
      'अब नयाँ पासवर्डले साइन इन गर्न सक्नुहुन्छ।';

  @override
  String get signOutAction => 'साइन आउट गर्नुहोस्';

  @override
  String get pageUnavailableMessage => 'यो पृष्ठ खोल्न सकिएन।';

  @override
  String get travellerHomeTitle => 'तपाईं कहाँ जाँदै हुनुहुन्छ?';

  @override
  String greeting(String name) {
    return 'नमस्ते, $name।';
  }

  @override
  String get greetingNoName => 'नमस्ते।';

  @override
  String get placeHome => 'घर';

  @override
  String get placeCentre => 'काम / केन्द्र';

  @override
  String get placeMarket => 'बजार';

  @override
  String get placeOther => 'सुरक्षित ठाउँ';

  @override
  String get recentTripsAction => 'हालका यात्राहरू';

  @override
  String get settingsAction => 'सेटिङ';

  @override
  String get placesLoading => 'तपाईंका ठाउँहरू खुल्दैछन्…';

  @override
  String get placesLoadFailed =>
      'तपाईंका ठाउँहरू खुल्न सकेनन्। कृपया फेरि प्रयास गर्नुहोस्।';

  @override
  String get noSavedPlaces =>
      'तपाईंका सुरक्षित ठाउँहरू अझै छैनन्। तपाईंको हेरचाहकर्ताले थप्न सक्नुहुन्छ।';

  @override
  String goingToTitle(String place) {
    return '$place जाँदै';
  }

  @override
  String get placeNotFoundTitle => 'ठाउँ भेटिएन';

  @override
  String get placeNotFound => 'यो ठाउँ तपाईंका सुरक्षित ठाउँहरूमा छैन।';

  @override
  String get newPlaceTitle => 'नयाँ ठाउँ छान्नुहोस्';

  @override
  String get newPlaceMessage =>
      'तपाईंको हेरचाहकर्ताले चिनेको ठाउँ सुरक्षित गर्न मद्दत गर्न सक्नुहुन्छ।';

  @override
  String get askCaretakerPlaceAction => 'हेरचाहकर्तालाई ठाउँ थप्न भन्नुहोस्';

  @override
  String placeRequestTitle(String name) {
    return '$nameलाई ठाउँ माग्नुहोस्';
  }

  @override
  String placeRequestMessage(String name) {
    return '$nameलाई अनुरोध पठाउनुहोस्।';
  }

  @override
  String get sendRequestAction => 'अनुरोध पठाउनुहोस्';

  @override
  String get cancelAction => 'रद्द गर्नुहोस्';

  @override
  String get placeRequestSentTitle => 'अनुरोध पठाइयो';

  @override
  String placeRequestSentMessage(String name) {
    return '$nameले अब ठाउँ थप्ने तपाईंको अनुरोध देख्न सक्नुहुन्छ।';
  }

  @override
  String get backHomeAction => 'गृहपृष्ठमा फर्कनुहोस्';

  @override
  String get placeRequestPendingTitle => 'अनुरोध पहिले नै पठाइएको छ';

  @override
  String placeRequestPendingMessage(String name) {
    return 'तपाईंले $nameलाई पहिले नै ठाउँ माग्नुभएको छ। उहाँले थप्दासम्म पर्खनुहोस्।';
  }

  @override
  String get noCaretakerTitle => 'कुनै हेरचाहकर्ता जोडिएको छैन';

  @override
  String get noCaretakerMessage =>
      'नयाँ ठाउँ माग्न जोडिएको हेरचाहकर्ता चाहिन्छ। तपाईं आफ्नो प्रोफाइलबाट जोड्न सक्नुहुन्छ।';

  @override
  String get placeRequestUnavailable =>
      'अहिले अनुरोध पठाउन सकिएन। कृपया पछि फेरि प्रयास गर्नुहोस्।';

  @override
  String get loadingMessage => 'खुल्दैछ…';

  @override
  String get loadFailed => 'यो खुल्न सकेन। कृपया फेरि प्रयास गर्नुहोस्।';

  @override
  String get noTripsYet =>
      'तपाईंका यात्राहरू अझै छैनन्। सकिएका यात्राहरू यहाँ देखिनेछन्।';

  @override
  String tripRoute(String from, String to) {
    return '$from → $to';
  }

  @override
  String get tripArrived => 'पुगियो';

  @override
  String get tripEndedEarly => 'बीचमै रोकियो';

  @override
  String get today => 'आज';

  @override
  String get yesterday => 'हिजो';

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
    return '$place यात्रा फेरि गर्नुहोस्';
  }

  @override
  String get viewLastTripAction => 'पछिल्लो यात्रा हेर्नुहोस्';

  @override
  String get tripCompletedTitle => 'यात्रा पूरा भयो';

  @override
  String get tripEndedTitle => 'यात्रा रोकियो';

  @override
  String get tripNotFoundTitle => 'यात्रा भेटिएन';

  @override
  String get tripNotFound => 'यो यात्रा तपाईंका हालका यात्राहरूमा छैन।';

  @override
  String get profileTitle => 'मेरो प्रोफाइल';

  @override
  String get roleTravellerLabel => 'यात्री';

  @override
  String accountNameRole(String name, String role) {
    return '$name • $role';
  }

  @override
  String accountMobile(String value) {
    return 'मोबाइल: $value';
  }

  @override
  String accountEmail(String value) {
    return 'इमेल: $value';
  }

  @override
  String get linkedCaretakersTitle => 'जोडिएका हेरचाहकर्ताहरू';

  @override
  String get noLinkedCaretakers => 'अहिलेसम्म कुनै हेरचाहकर्ता जोडिएको छैन।';

  @override
  String get linkedStatus => 'जोडिएको';

  @override
  String get linkCaretakerAction => 'हेरचाहकर्ता जोड्नुहोस्';

  @override
  String get backToHomeAction => 'गृहपृष्ठमा फर्कनुहोस्';

  @override
  String get roleCaretakerLabel => 'हेरचाहकर्ता';

  @override
  String get caretakerHomeTitle => 'तपाईंका यात्रीहरू';

  @override
  String get chooseTravellerTitle => 'यात्री छान्नुहोस्';

  @override
  String get chooseTravellerMessage => 'सहयोग गर्ने यात्री छान्नुहोस्।';

  @override
  String travellerJourneyTitle(String name) {
    return '$nameको यात्रा';
  }

  @override
  String get noLinkedTravellers =>
      'अहिलेसम्म कुनै यात्री जोडिएको छैन। अनुरोध पठाउन \"यात्री जोड्नुहोस्\" थिच्नुहोस्।';

  @override
  String get viewProgressAction => 'प्रगति हेर्नुहोस्';

  @override
  String get alertsAction => 'सूचनाहरू';

  @override
  String get savedPlacesAction => 'सुरक्षित ठाउँहरू';

  @override
  String get moreAction => 'थप';

  @override
  String get changeTravellerAction => 'अर्को यात्री छान्नुहोस्';

  @override
  String get linkedTravellersTitle => 'जोडिएका यात्रीहरू';

  @override
  String get supportingNowStatus => 'अहिले सहयोग गर्दै • जोडिएको';

  @override
  String get linkTravellerAction => 'यात्री जोड्नुहोस्';

  @override
  String get backToJourneyAction => 'यात्रामा फर्कनुहोस्';

  @override
  String get caretakerToolsTitle => 'हेरचाहकर्ताका साधनहरू';

  @override
  String toolsForTraveller(String name) {
    return '$nameका लागि';
  }

  @override
  String callTravellerAction(String name) {
    return '$nameलाई फोन गर्नुहोस्';
  }

  @override
  String get journeyHistoryAction => 'यात्रा इतिहास';

  @override
  String get placeRequestsAction => 'ठाउँका अनुरोधहरू';

  @override
  String get galleryMenuRows => 'मेनु पङ्क्तिहरू';

  @override
  String noPlacesForTraveller(String name) {
    return '$nameका सुरक्षित ठाउँहरू अझै छैनन्।';
  }

  @override
  String placesAccessDenied(String name) {
    return 'तपाईं अब $nameसँग जोडिनुभएको छैन, त्यसैले उहाँका ठाउँहरू देखाउन सकिँदैन।';
  }

  @override
  String get backToDashboardAction => 'ड्यासबोर्डमा फर्कनुहोस्';

  @override
  String get addPlaceAction => 'ठाउँ थप्नुहोस्';

  @override
  String get placePictureLabel => 'चित्र';

  @override
  String get placeKindOther => 'अर्को ठाउँ';

  @override
  String get placeNameLabel => 'ठाउँको छोटो नाम';

  @override
  String get placeNameHint => 'उदाहरण: असन बजार वा कार्यालय A';

  @override
  String get placeNameMissing => 'यो ठाउँलाई नाम दिनुहोस्।';

  @override
  String get placeNameTooLong => '४० अक्षर वा कम प्रयोग गर्नुहोस्।';

  @override
  String get chooseSavedPlaceTitle => 'ठाउँ छान्नुहोस्';

  @override
  String choosePlaceInCategory(String category) {
    return 'कुन $category मा जाने हो छान्नुहोस्।';
  }

  @override
  String numberedPlaceLabel(String category, String number) {
    return '$category $number';
  }

  @override
  String placeNameTaken(String place) {
    return '$place नामको ठाउँ पहिले नै छ।';
  }

  @override
  String get placeMapLater =>
      'नक्सामा ठाउँ छान्ने र परिचित बाटो पछिको संस्करणमा थपिनेछ।';

  @override
  String get checkPlaceTitle => 'ठाउँ जाँच्नुहोस्';

  @override
  String get savePlaceAction => 'ठाउँ सेभ गर्नुहोस्';

  @override
  String get editAction => 'सच्याउनुहोस्';

  @override
  String placeSavedTitle(String place) {
    return '$place सेभ भयो';
  }

  @override
  String placeSavedMessage(String name) {
    return 'नयाँ ठाउँ $nameका लागि तयार छ।';
  }

  @override
  String requestAnswered(String name) {
    return '$nameको अनुरोधको जवाफ दिइयो।';
  }

  @override
  String get requestStillOpen =>
      'ठाउँ सेभ भयो, तर अनुरोध अझै खुला छ। ठाउँका अनुरोधहरूबाट बन्द गर्न सक्नुहुन्छ।';

  @override
  String get viewPlacesAction => 'ठाउँहरू हेर्नुहोस्';

  @override
  String editPlaceTitle(String place) {
    return '$place सच्याउनुहोस्';
  }

  @override
  String get saveChangesAction => 'परिवर्तन सेभ गर्नुहोस्';

  @override
  String get removePlaceAction => 'ठाउँ हटाउनुहोस्';

  @override
  String get placeNoLongerSaved => 'यो ठाउँ अब सेभ गरिएको छैन।';

  @override
  String removePlaceTitle(String place) {
    return '$place हटाउने?';
  }

  @override
  String removePlaceMessage(String name) {
    return 'यसले यसलाई $nameका सुरक्षित ठाउँहरूबाट हटाउँछ।';
  }

  @override
  String get keepPlaceAction => 'ठाउँ राख्नुहोस्';

  @override
  String get removeAction => 'हटाउनुहोस्';

  @override
  String get placeRemovedTitle => 'ठाउँ हटाइयो';

  @override
  String placeRemovedMessage(String place, String name) {
    return '$place $nameका सुरक्षित ठाउँहरूबाट हटाइयो।';
  }

  @override
  String get placeUpdatedTitle => 'ठाउँ अद्यावधिक भयो';

  @override
  String placeUpdatedMessage(String name) {
    return 'तपाईंका परिवर्तनहरू $nameका लागि सेभ भए।';
  }

  @override
  String get backToPlacesAction => 'सुरक्षित ठाउँहरूमा फर्कनुहोस्';

  @override
  String placeChangeDenied(String name) {
    return 'तपाईं अब $nameसँग जोडिनुभएको छैन। केही परिवर्तन भएन।';
  }

  @override
  String get changeFailed => 'यो गर्न सकिएन। कृपया फेरि प्रयास गर्नुहोस्।';

  @override
  String get noPlaceRequests => 'अहिले ठाउँका कुनै अनुरोध छैनन्।';

  @override
  String get placeRequestRowDetail => 'नयाँ ठाउँ मागेको';

  @override
  String placeRequestFromTitle(String name) {
    return '$nameको अनुरोध';
  }

  @override
  String placeRequestFromMessage(String name) {
    return '$nameले नयाँ ठाउँ थप्न अनुरोध गर्नुभयो। कुन ठाउँ चाहिन्छ $nameलाई सोध्नुहोस्, अनि थप्नुहोस्।';
  }

  @override
  String get closeRequestAction => 'अनुरोध बन्द गर्नुहोस्';

  @override
  String get closeRequestTitle => 'यो अनुरोध बन्द गर्ने?';

  @override
  String closeRequestMessage(String name) {
    return '$nameले पछि फेरि माग्न सक्नुहुन्छ। $nameलाई कुनै सन्देश पठाइँदैन।';
  }

  @override
  String get keepRequestAction => 'अनुरोध राख्नुहोस्';

  @override
  String get requestClosedTitle => 'अनुरोध बन्द भयो';

  @override
  String requestClosedMessage(String name) {
    return '$nameको अनुरोध बन्द भयो।';
  }

  @override
  String get backToRequestsAction => 'ठाउँका अनुरोधहरूमा फर्कनुहोस्';

  @override
  String get requestNotOpen => 'यो अनुरोध अब खुला छैन।';

  @override
  String get requestDenied =>
      'तपाईं अब यो यात्रीसँग जोडिनुभएको छैन। केही परिवर्तन भएन।';

  @override
  String notOnJourney(String name) {
    return '$nameले अहिले कुनै यात्रा साझा गरिरहनुभएको छैन।';
  }

  @override
  String onJourneyTo(String place) {
    return '$place तर्फ जाँदै';
  }

  @override
  String currentStepLine(String step) {
    return 'अहिले: $step';
  }

  @override
  String lastUpdateAt(String time) {
    return 'पछिल्लो जानकारी: $time';
  }

  @override
  String journeyStale(String time) {
    return 'पछिल्लो जानकारी $time मा आएको थियो। यो पुरानो हुन सक्छ।';
  }

  @override
  String get newAlertNotice => 'नयाँ सूचना छ।';

  @override
  String get alertsLoading => 'सूचनाहरू जाँचिँदै छन्…';

  @override
  String get alertsUnavailableJourneyStillShown =>
      'सूचनाहरू अहिले उपलब्ध छैनन्। यात्राको जानकारी अझै देखाइएको छ।';

  @override
  String notLinkedCannotShow(String name) {
    return 'तपाईं अब $nameसँग जोडिनुभएको छैन, त्यसैले यो देखाउन सकिँदैन।';
  }

  @override
  String get journeyProgressTitle => 'यात्राको प्रगति';

  @override
  String get stepDone => 'पूरा भयो';

  @override
  String get stepNow => 'अहिले';

  @override
  String get stepNext => 'अर्को';

  @override
  String get stepLater => 'त्यसपछि';

  @override
  String stepLine(String state, String step) {
    return '$state · $step';
  }

  @override
  String get checkAgainAction => 'फेरि हेर्नुहोस्';

  @override
  String noAlerts(String name) {
    return '$nameका लागि कुनै सूचना छैन।';
  }

  @override
  String alertHelpTitle(String name) {
    return '$nameलाई सहयोग चाहिन्छ';
  }

  @override
  String alertLateTitle(String name) {
    return '$nameले बस ढिलो भएको बताउनुभयो';
  }

  @override
  String get alertStatusNew => 'नयाँ';

  @override
  String get alertStatusSeen => 'हेरिएको';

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
    return 'पछिल्लो चरण: $step';
  }

  @override
  String alertSent(String when) {
    return 'पठाइएको: $when';
  }

  @override
  String get markSeenAction => 'हेरेको भनी चिन्ह लगाउनुहोस्';

  @override
  String get alertSeenTitle => 'सूचना हेरेको भनी चिन्ह लगाइयो';

  @override
  String alertSeenMessage(String name) {
    return 'सहयोग गर्न $nameलाई सम्पर्क गर्नुहोस्। $nameलाई अहिले स्वतः जानकारी दिइँदैन।';
  }

  @override
  String get alertAlreadySeen =>
      'यो सूचना पहिले नै हेरेको भनी चिन्ह लगाइएको छ।';

  @override
  String get alertNotAvailable => 'यो सूचना अब उपलब्ध छैन।';

  @override
  String get backToAlertsAction => 'सूचनाहरूमा फर्कनुहोस्';

  @override
  String noTripsForTraveller(String name) {
    return '$nameका सकिएका यात्राहरू अझै छैनन्।';
  }

  @override
  String get tripNotInHistory => 'यो यात्रा यस यात्रीको इतिहासमा छैन।';

  @override
  String get linkCodeIntro => 'यो कोड आफूले विश्वास गर्ने व्यक्तिलाई दिनुहोस्।';

  @override
  String get linkCodeLabel => 'तपाईंको छोटो कोड';

  @override
  String linkCodeWorksUntil(String time) {
    return '$time सम्म चल्छ। एक पटक मात्र प्रयोग गर्न मिल्छ।';
  }

  @override
  String get linkCodeExpired => 'यो कोडको समय सकियो। नयाँ बनाउनुहोस्।';

  @override
  String get linkCodeExplain =>
      'तपाईंको हेरचाहकर्ताले यो कोड आफ्नो हेरचाहकर्ता खातामा हाल्नुहुन्छ। तपाईंले हो नभनेसम्म उहाँले केही देख्न सक्नुहुन्न।';

  @override
  String get linkLocalOnly =>
      'परीक्षण संस्करण: एप खुला रहँदा यही फोनका खाताहरूबीच मात्र जोड्न मिल्छ।';

  @override
  String get newCodeAction => 'नयाँ कोड बनाउनुहोस्';

  @override
  String get backToProfileAction => 'प्रोफाइलमा फर्कनुहोस्';

  @override
  String get linkRequestsTitle => 'जोड्ने अनुरोधहरू';

  @override
  String get linkRequestRowStatus => 'जोडिन चाहनुहुन्छ • जवाफ दिन थिच्नुहोस्';

  @override
  String get enterCodeIntro => 'यात्रीसँग उहाँको छोटो कोड माग्नुहोस्।';

  @override
  String get linkCodeFieldLabel => 'जोड्ने कोड';

  @override
  String get sendLinkRequestAction => 'जोड्ने अनुरोध पठाउनुहोस्';

  @override
  String get linkCodeMissing => 'कोड हाल्नुहोस्।';

  @override
  String get linkCodeInvalid => 'यो कोड मिलेन। यात्रीसँग जाँच गर्नुहोस्।';

  @override
  String get linkCodeExpiredError =>
      'यो कोडको समय सकियो। यात्रीसँग नयाँ कोड माग्नुहोस्।';

  @override
  String get linkCodeUsed =>
      'यो कोड पहिले नै प्रयोग भयो। यात्रीसँग नयाँ कोड माग्नुहोस्।';

  @override
  String linkAlreadyPending(String name) {
    return 'तपाईंले $nameलाई पहिले नै सोध्नुभयो। $nameको जवाफ कुर्नुहोस्।';
  }

  @override
  String linkAlreadyActive(String name) {
    return 'तपाईं $nameसँग पहिले नै जोडिनुभएको छ।';
  }

  @override
  String get linkNotAllowed => 'यो कोड यो खातासँग प्रयोग गर्न मिल्दैन।';

  @override
  String get linkRequestSentTitle => 'अनुरोध पठाइयो';

  @override
  String linkRequestSentMessage(String name) {
    return '$nameले तपाईंको अनुरोध स्वीकार गर्नुहुन्छ कि भनेर कुर्दै। यात्रीले स्वीकार नगरेसम्म कोडले मात्र पहुँच दिँदैन।';
  }

  @override
  String get linkRequestsSentTitle => 'तपाईंले पठाएका अनुरोधहरू';

  @override
  String get linkWaitingStatus => 'स्वीकृतिको प्रतीक्षामा';

  @override
  String get linkDeclinedStatus => 'स्वीकृत भएन';

  @override
  String get approveCaretakerTitle => 'हेरचाहकर्ता स्वीकार गर्ने?';

  @override
  String get approveCaretakerWants => 'तपाईंको यात्रामा सहयोग गर्न चाहनुहुन्छ।';

  @override
  String get approveOnlyKnown =>
      'आफूले चिनेको व्यक्तिलाई मात्र स्वीकार गर्नुहोस्।';

  @override
  String get yesLinkAction => 'हो, हेरचाहकर्ता जोड्नुहोस्';

  @override
  String get declineRequestAction => 'अनुरोध अस्वीकार गर्नुहोस्';

  @override
  String get linkRequestGone => 'यो अनुरोध अब बाँकी छैन।';

  @override
  String shareWithTitle(String name) {
    return '$nameसँग साझा गर्ने?';
  }

  @override
  String shareIntro(String name) {
    return 'तपाईंले हो भन्नुभयो भने $nameले:';
  }

  @override
  String get sharePlaces => 'तपाईंका सुरक्षित ठाउँहरू हेर्न र बदल्न सक्नुहुन्छ';

  @override
  String get shareTrips => 'तपाईंका सकिएका यात्राहरू हेर्न सक्नुहुन्छ';

  @override
  String get shareJourney =>
      'यात्रा गर्दा तपाईंका चरण र प्रत्यक्ष GPS स्थान हेर्न सक्नुहुन्छ';

  @override
  String get shareAlerts => 'तपाईंका सहयोग सूचनाहरू पाउन सक्नुहुन्छ';

  @override
  String shareNot(String name) {
    return '$nameले तपाईंको पासवर्ड देख्न सक्नुहुन्न। तपाईंले साझा रोजेको यात्रामा मात्र स्थान साझा हुन्छ।';
  }

  @override
  String get shareStopLater =>
      'साझा गर्न रोक्ने सुविधा पछिको संस्करणमा थपिनेछ।';

  @override
  String get yesShareAction => 'हो, साझा गर्नुहोस्';

  @override
  String get notNowAction => 'अहिले होइन';

  @override
  String get linkedTitle => 'खाताहरू जोडिए';

  @override
  String linkedMessage(String name) {
    return '$nameले अब यात्रामा तपाईंलाई सहयोग गर्न सक्नुहुन्छ।';
  }

  @override
  String linkedPair(String traveller, String caretaker) {
    return '$traveller ↔ $caretaker';
  }

  @override
  String get linkedApprovedBy => 'यात्रीले जोड्न स्वीकार गर्नुभयो';

  @override
  String get requestDeclinedTitle => 'अनुरोध अस्वीकार गरियो';

  @override
  String requestDeclinedMessage(String name) {
    return '$nameले तपाईंको बारेमा केही देख्न सक्नुहुन्न।';
  }

  @override
  String codeSpoken(String label, String code) {
    return '$label: $code';
  }

  @override
  String accountOfTitle(String name) {
    return '$nameको खाता';
  }

  @override
  String get linkedToYou => 'तपाईंसँग जोडिएको';

  @override
  String caretakerCanSee(String name) {
    return '$nameले तपाईंका सुरक्षित ठाउँ, यात्रा, यात्राका चरण र सहयोग सूचना हेर्न सक्नुहुन्छ।';
  }

  @override
  String youCanSee(String name) {
    return 'तपाईं $nameका सुरक्षित ठाउँ, यात्रा, यात्राका चरण र सहयोग सूचना हेर्न सक्नुहुन्छ।';
  }

  @override
  String supportTravellerAction(String name) {
    return '$nameलाई सहयोग गर्नुहोस्';
  }

  @override
  String unlinkAction(String name) {
    return '$nameसँगको जोडाइ हटाउनुहोस्';
  }

  @override
  String unlinkTitle(String name) {
    return '$nameसँगको जोडाइ हटाउने?';
  }

  @override
  String unlinkTravellerMessage(String name) {
    return '$nameले अब तपाईंका सुरक्षित ठाउँ, यात्रा, यात्राका चरण वा सूचना देख्नुहुने छैन। तपाईंका आफ्नै ठाउँ र यात्रा तपाईंसँगै रहन्छन्। पछि नयाँ कोडले फेरि जोड्न सक्नुहुन्छ।';
  }

  @override
  String unlinkCaretakerMessage(String name) {
    return 'तपाईंले अब $nameका ठाउँ, यात्रा, यात्राका चरण वा सूचना देख्नुहुने छैन, न त उहाँका ठाउँ अनुरोध पाउनुहुनेछ। $nameका आफ्नै ठाउँ र यात्रा राखिन्छन्। $nameले पछि नयाँ कोड दिन सक्नुहुन्छ।';
  }

  @override
  String get keepLinkAction => 'जोडाइ राख्नुहोस्';

  @override
  String get unlinkConfirmAction => 'जोडाइ हटाउनुहोस्';

  @override
  String get unlinkedTitle => 'खाताहरूको जोडाइ हटाइयो';

  @override
  String unlinkedTravellerMessage(String name) {
    return '$nameले अब तपाईंको बारेमा केही देख्न सक्नुहुन्न।';
  }

  @override
  String unlinkedCaretakerMessage(String name) {
    return 'तपाईं अब $nameको बारेमा केही देख्न सक्नुहुन्न।';
  }

  @override
  String get accountNoLongerLinked => 'यो खाता अब जोडिएको छैन।';

  @override
  String get chooseRouteTitle => 'आफ्नो बाटो छान्नुहोस्';

  @override
  String get routeKindEasiest => 'सबैभन्दा सजिलो';

  @override
  String get routeKindFastest => 'सबैभन्दा छिटो';

  @override
  String get routeKindLessWalking => 'कम हिँडाइ';

  @override
  String routeKindWithTime(String kind, String time) {
    return '$kind · $time';
  }

  @override
  String routeMinutes(String minutes) {
    return '$minutes मिनेट';
  }

  @override
  String get routeOneBus => '१ बस';

  @override
  String routeBuses(String count) {
    return '$count बस';
  }

  @override
  String get routeNoBus => 'बस छैन';

  @override
  String get routeChangeOnce => 'एक पटक बस फेर्ने';

  @override
  String routeChanges(String count) {
    return '$count पटक बस फेर्ने';
  }

  @override
  String routeWalk(String minutes) {
    return '$minutes मिनेट हिँडाइ';
  }

  @override
  String routeSteps(String count) {
    return '$count चरण';
  }

  @override
  String get routeIncomplete => 'अझै पूरा छैन';

  @override
  String noRoutes(String place) {
    return '$placeका लागि अहिलेसम्म कुनै बाटो तयार छैन। आफ्नो हेरचाहकर्तासँग सहयोग माग्नुहोस्।';
  }

  @override
  String routeOverviewTitle(String place) {
    return '$placeसम्मको तपाईंको यात्रा';
  }

  @override
  String routeStepLine(String number, String step) {
    return '$number. $step';
  }

  @override
  String get startTripAction => 'यात्रा सुरु गर्नुहोस्';

  @override
  String get changeRouteAction => 'बाटो फेर्नुहोस्';

  @override
  String get routeIncompleteNotice =>
      'यो बाटो पूरा छैन, त्यसैले सुरु गर्न मिल्दैन। अर्को बाटो छान्नुहोस् वा हेरचाहकर्तालाई सोध्नुहोस्।';

  @override
  String get routeNotFound => 'यो बाटो अब उपलब्ध छैन।';

  @override
  String get practiceRouteNotice => 'अभ्यास बाटो: यी वास्तविक निर्देशन होइनन्।';

  @override
  String get routeOneStep => '१ चरण';

  @override
  String get stepTitleWalkToStop => 'बस स्टपसम्म हिँड्नुहोस्';

  @override
  String get stepTitleBoard => 'बस चढ्नुहोस्';

  @override
  String get stepTitleRide => 'बसमा जानुहोस्';

  @override
  String get stepTitleTransfer => 'बस फेर्नुहोस्';

  @override
  String get stepTitleGetOff => 'बसबाट ओर्लनुहोस्';

  @override
  String stepTitleWalkToPlace(String place) {
    return '$placeसम्म हिँड्नुहोस्';
  }

  @override
  String get stepDoneAtStop => 'म बस स्टपमा छु';

  @override
  String get stepDoneOnBus => 'म बसमा छु';

  @override
  String get stepDoneRide => 'अर्को चरण';

  @override
  String get stepDoneTransfer => 'म अर्को बसमा छु';

  @override
  String get stepDoneGotOff => 'म सुरक्षित ओर्लेँ';

  @override
  String stepDoneAtPlace(String place) {
    return 'म $placeमा छु';
  }

  @override
  String get arrivedTitle => 'तपाईं पुग्नुभयो!';

  @override
  String arrivedMessage(String name, String place) {
    return 'स्याबास, $name। तपाईंले $placeमा पुगेको बताउनुभयो।';
  }

  @override
  String arrivedMessageNoName(String place) {
    return 'स्याबास। तपाईंले $placeमा पुगेको बताउनुभयो।';
  }

  @override
  String get finishTripAction => 'यात्रा सक्नुहोस्';

  @override
  String get noTripInProgress => 'अहिले कुनै यात्रा चलिरहेको छैन।';

  @override
  String get practiceAction => 'यात्रा अभ्यास गर्नुहोस्';

  @override
  String get practiceIntro =>
      'यो अभ्यास मात्र हो। चरणहरू काल्पनिक हुन्। वास्तविक सडक वा बसमा यिनलाई नपछ्याउनुहोस्।';

  @override
  String get practiceNoRecord =>
      'अभ्यास यात्रा सेभ हुँदैन र हेरचाहकर्तालाई पठाइँदैन।';

  @override
  String get startPracticeAction => 'अभ्यास सुरु गर्नुहोस्';

  @override
  String get practiceBanner => 'अभ्यास मोड — वास्तविक निर्देशन होइन';

  @override
  String get practicePlace => 'अभ्यास ठाउँ';

  @override
  String get practiceStepWalk => 'अभ्यास बस स्टपसम्म हिँड्नुहोस्।';

  @override
  String get practiceStepBoard =>
      'बस चढेको अभिनय गर्नुहोस्। बस कहाँ जान्छ सोध्नुहोस्।';

  @override
  String get practiceStepRide =>
      'बसमा गएको अभिनय गर्नुहोस्। तीन स्टप गन्नुहोस्।';

  @override
  String get practiceStepGetOff =>
      'बस रोकिएको मान्नुहोस्। होसियारीसाथ ओर्लनुहोस्।';

  @override
  String get practiceStepWalkToPlace => 'अभ्यास ठाउँसम्म हिँड्नुहोस्।';

  @override
  String get pauseTripAction => 'केही बेर रोक्नुहोस्';

  @override
  String get busLateAction => 'बस ढिलो छ';

  @override
  String get pausedTitle => 'केही बेर आराम गर्नुहोस्';

  @override
  String pausedMessage(String step) {
    return 'तयार हुँदा अगाडि बढ्नुहोस्। तपाईं चरण $step बाट फेरि सुरु गर्नुहुनेछ।';
  }

  @override
  String get continueTripAction => 'यात्रा जारी राख्नुहोस्';

  @override
  String get journeySharingAction => 'यात्रा साझेदारी';

  @override
  String get endTripAction => 'यात्रा अन्त्य गर्नुहोस्';

  @override
  String get endTripTitle => 'यो यात्रा अन्त्य गर्ने?';

  @override
  String get endTripMessageShared =>
      'तपाईंले यात्रा अन्त्य गर्नुभएको हेरचाहकर्ताले सार्थीमा देख्नुहुनेछ। यात्राका जानकारी रोकिनेछन्।';

  @override
  String get endTripMessage => 'तपाईंको यात्रा यहीँ रोकिनेछ।';

  @override
  String get endTripSignOutMessage =>
      'तपाईं यात्रामा हुनुहुन्छ। साइन आउट गर्दा यात्रा अन्त्य हुन्छ।';

  @override
  String get keepTravellingAction => 'यात्रा गरिरहनुहोस्';

  @override
  String get yesEndTripAction => 'हो, यात्रा अन्त्य गर्नुहोस्';

  @override
  String get endAndSignOutAction => 'यात्रा अन्त्य गरी साइन आउट गर्नुहोस्';

  @override
  String get tripEndedMessage =>
      'तपाईंले यो यात्रा अन्त्य गर्नुभयो। यो हालका यात्राहरूमा सेभ भएको छ।';

  @override
  String get practiceEndedMessage =>
      'तपाईंले यो अभ्यास यात्रा अन्त्य गर्नुभयो। यो सेभ भएन।';

  @override
  String get busLateTitle => 'बस ढिलो छ';

  @override
  String get busLateMessage =>
      'बस स्टपमै बस्नुहोस्। तपाईं पर्खन वा अर्को बाटो छान्न सक्नुहुन्छ।';

  @override
  String get busLateShared =>
      'तपाईंको हेरचाहकर्ताले यो सार्थीमा देख्न सक्नुहुन्छ।';

  @override
  String get keepWaitingAction => 'पर्खिरहनुहोस्';

  @override
  String get chooseAnotherRouteAction => 'अर्को बाटो छान्नुहोस्';

  @override
  String get waitingTitle => 'बस स्टपमा पर्खनुहोस्';

  @override
  String get waitingMessage => 'समय लिनुहोस्। बस आएपछि थिच्नुहोस्।';

  @override
  String get busIsHereAction => 'बस आयो';

  @override
  String get sharingTitle => 'आफ्नो यात्रा साझा गर्नुहोस्';

  @override
  String get sharingExplain =>
      'साझेदारी खुला हुँदा, जोडिएका हेरचाहकर्ताले तपाईंको प्रत्यक्ष GPS स्थान, पुष्टि गरेको चरण, रोकिएको, ढिलो भएको, अन्त्य वा पुगेको जानकारी देख्न सक्छन्। स्थान रोक्न कुनै पनि बेला साझेदारी बन्द गर्नुहोस्।';

  @override
  String get sharingOnStatus =>
      'साझेदारी खुला छ। हेरचाहकर्ताले यात्राका चरण र प्रत्यक्ष GPS स्थान देख्न सक्छन्।';

  @override
  String get sharingOffStatus =>
      'साझेदारी बन्द छ। हेरचाहकर्ताले यो यात्राबारे जानकारी पाउनुहुन्न।';

  @override
  String get turnSharingOnAction => 'साझेदारी खोल्नुहोस्';

  @override
  String get turnSharingOffAction => 'साझेदारी बन्द गर्नुहोस्';

  @override
  String get sharingNoCaretaker =>
      'कुनै हेरचाहकर्ता जोडिएको छैन, त्यसैले केही साझा हुँदैन।';

  @override
  String get sharingPractice => 'अभ्यास यात्रा कहिल्यै साझा हुँदैन।';

  @override
  String get backToTripAction => 'मेरो यात्रामा फर्कनुहोस्';

  @override
  String get arrivedShared =>
      'तपाईं पुगेको हेरचाहकर्ताले सार्थीमा देख्न सक्नुहुन्छ।';

  @override
  String get tripInProgressNotice => 'तपाईंको एउटा यात्रा पहिले नै चलिरहेको छ।';

  @override
  String get goToMyTripAction => 'मेरो यात्रामा जानुहोस्';

  @override
  String journeyPausedStatus(String name) {
    return '$nameले यात्रा रोक्नुभयो';
  }

  @override
  String journeyDelayedStatus(String name) {
    return '$nameले बस ढिलो भएको बताउनुभयो';
  }

  @override
  String journeyEndedStatus(String name) {
    return '$nameले यात्रा बीचमै अन्त्य गर्नुभयो';
  }

  @override
  String journeyArrivedStatus(String name, String place) {
    return '$nameले $placeमा पुगेको बताउनुभयो';
  }

  @override
  String journeyConfirmedNote(String name) {
    return '$nameले थिचेपछि मात्र चरण चिन्ह लगाइन्छ। GPS स्थानले चरण अगाडि बढाउँदैन।';
  }

  @override
  String get sharingBeforeStartOn =>
      'यात्रा साझेदारी खुला हुनेछ: हेरचाहकर्ताले यात्राका चरण र प्रत्यक्ष GPS स्थान देख्नुहुनेछ।';

  @override
  String get helpTitle => 'सहयोग यहाँ छ';

  @override
  String helpOneCaretaker(String name) {
    return '$name तपाईंको भरपर्दो सम्पर्क हुनुहुन्छ।';
  }

  @override
  String get helpManyCaretakers =>
      'तपाईंका जोडिएका हेरचाहकर्ताले सहयोग गर्न सक्नुहुन्छ।';

  @override
  String get helpNoCaretaker =>
      'कुनै हेरचाहकर्ता जोडिएको छैन, त्यसैले सहयोग अनुरोध पठाउन सकिँदैन। नजिकै रहेका, आफूले विश्वास गर्ने वयस्कलाई सोध्नुहोस्।';

  @override
  String get emergencyNote =>
      'सार्थी आपतकालीन सेवा होइन। अहिले खतरामा हुनुहुन्छ भने नजिकैका वयस्क वा प्रहरीलाई सहयोग माग्नुहोस्।';

  @override
  String get sendHelpAction => 'सहयोग अनुरोध पठाउनुहोस्';

  @override
  String get feelLostAction => 'म हराएँ जस्तो लाग्छ';

  @override
  String get missedStopAction => 'मेरो स्टप छुट्यो';

  @override
  String get cannotFindAction => 'मैले भेटिनँ';

  @override
  String get assistLostTitle => 'सुरक्षित ठाउँमा बस्नुहोस्';

  @override
  String get assistLostMessage =>
      'सवारीबाट टाढा जानुहोस्। जहाँ हुनुहुन्छ त्यहीँ बस्नुहोस्।';

  @override
  String get assistMissedTitle => 'तपाईंको स्टप छुट्यो';

  @override
  String get assistMissedMessage =>
      'शान्त रहनुहोस् र अहिलेलाई बसमै बस्नुहोस्। चालक वा सहचालकलाई सहयोग माग्नुहोस्। नचिनेको ठाउँमा ओर्लनुअघि आफ्नो हेरचाहकर्तालाई सम्पर्क गर्नुहोस्।';

  @override
  String get assistCannotFindTitle => 'तपाईंले भेट्नुभएन';

  @override
  String get assistCannotFindMessage =>
      'सुरक्षित ठाउँमा, जहाँ हुनुहुन्छ त्यहीँ बस्नुहोस्। खोज्दै यताउता नहिँड्नुहोस्।';

  @override
  String get assistHelpTitle => 'सहयोग माग्नुहोस्';

  @override
  String get assistHelpMessage =>
      'सहयोग अनुरोध पठाउनुहोस्। तपाईंको हेरचाहकर्ताले यो सार्थीमा देख्नुहुनेछ।';

  @override
  String get includeStepLabel => 'मेरो अहिलेको चरण पनि पठाउनुहोस्';

  @override
  String get includeStepHint =>
      'यात्रा साझेदारी बन्द छ। यो छान्नुभयो भने मात्र तपाईंको चरण पठाइन्छ।';

  @override
  String get stepIncludedNote => 'तपाईंको अहिलेको चरण पनि समावेश हुनेछ।';

  @override
  String get alertContactConsentNote =>
      'यो अनुरोध पठाउँदा जोडिएका हेरचाहकर्ताले यसबारे तपाईंलाई फोन गर्न २४ घण्टासम्म तपाईंको सुरक्षित मोबाइल नम्बर प्रयोग गर्न सक्छन्। मोबाइल नम्बर सुरक्षित छैन भने उनीहरूले फोन गर्न सक्दैनन्।';

  @override
  String get helpSendFailed =>
      'सहयोग अनुरोध पठाउन सकिएन। कृपया फेरि प्रयास गर्नुहोस्।';

  @override
  String get helpSentTitle => 'सहयोग अनुरोध पठाइयो';

  @override
  String get helpSentMessage =>
      'तपाईंको हेरचाहकर्ताले सार्थीमा तपाईंको अनुरोध देख्न सक्नुहुन्छ। सुरक्षित ठाउँमा बस्नुहोस्।';

  @override
  String get practiceHelpNote => 'अभ्यास: कुनै सहयोग अनुरोध पठाइँदैन।';

  @override
  String get practiceHelpSentMessage =>
      'अभ्यास: वास्तविकमा यस्तो देखिन्छ। कुनै अनुरोध पठाइएको छैन।';

  @override
  String get backToStepAction => 'मेरो चरणमा फर्कनुहोस्';

  @override
  String alertLostTitle(String name) {
    return '$nameलाई हराएँ जस्तो लागेको छ';
  }

  @override
  String alertMissedStopTitle(String name) {
    return '$nameले स्टप छुटेको बताउनुभयो';
  }

  @override
  String alertCannotFindTitle(String name) {
    return '$nameले ठाउँ भेट्नुभएन';
  }

  @override
  String get stopListenAction => 'रोक्नुहोस्';

  @override
  String speechUnavailable(String language) {
    return 'यो फोनमा $language आवाज छैन, त्यसैले सार्थीले यो पढेर सुनाउन सक्दैन। फोनको टेक्स्ट-टु-स्पिच सेटिङमा आवाज थप्न सकिन्छ।';
  }

  @override
  String get speechFailed => 'सार्थीले यो फोनमा पढेर सुनाउन सकेन।';

  @override
  String get languageNameEnglish => 'अङ्ग्रेजी';

  @override
  String get languageNameNepali => 'नेपाली';

  @override
  String get okAction => 'ठिक छ';

  @override
  String get callCaretakerChoose => 'हेरचाहकर्तालाई फोन गर्नुहोस्';

  @override
  String get chooseCaretakerToCall => 'कसलाई फोन गर्ने छान्नुहोस्।';

  @override
  String callExplain(String name) {
    return '$nameको नम्बरसहित फोन एप खुल्नेछ। फोन तपाईं आफैँ थिच्नुहुन्छ। फोन उठ्यो कि उठेन सार्थीलाई थाहा हुँदैन।';
  }

  @override
  String callNumber(String number) {
    return 'नम्बर: $number';
  }

  @override
  String get openPhoneAppAction => 'फोनबाट कल गर्नुहोस्';

  @override
  String get callOpened =>
      'फोन एप खुल्यो। कसैले फोन उठाएन भने सुरक्षित ठाउँमा बस्नुहोस् र फेरि प्रयास गर्नुहोस् वा सहयोग अनुरोध पठाउनुहोस्।';

  @override
  String get callOpenedCaretaker => 'फोन एप खुल्यो।';

  @override
  String get callFailed => 'यो फोनमा फोन एप खुल्न सकेन।';

  @override
  String callNoNumber(String name) {
    return '$nameको फोन नम्बर सार्थीमा छैन, त्यसैले यहाँबाट फोन गर्न सकिँदैन।';
  }

  @override
  String get callContactUnavailable =>
      'सम्पर्क जानकारी जाँच गर्न सकिएन। कृपया फेरि प्रयास गर्नुहोस्।';

  @override
  String get practiceCallNote => 'अभ्यास: फोन गरिँदैन र फोन एप खुल्दैन।';

  @override
  String get practiceCallAction => 'फोन गर्ने अभ्यास गर्नुहोस्';

  @override
  String get practiceCallDone =>
      'अभ्यास: वास्तविक यात्रामा अहिले फोन एप खुल्थ्यो।';

  @override
  String get settingsTitle => 'तपाईंका सेटिङ';

  @override
  String get caretakerSettingsTitle => 'हेरचाहकर्ता सेटिङ';

  @override
  String get languageAction => 'भाषा';

  @override
  String get textSizeAction => 'अक्षरको आकार';

  @override
  String get trustedCaretakersAction => 'भरपर्दा हेरचाहकर्ता';

  @override
  String get smsUpdatesAction => 'SMS अपडेट';

  @override
  String get chooseLanguageTitle => 'आफ्नो भाषा छान्नुहोस्';

  @override
  String get languageOptionEnglish => 'English';

  @override
  String get languageOptionNepali => 'नेपाली';

  @override
  String get languageSavedNote =>
      'अर्को पटक सार्थी यही भाषामा खुल्नेछ। माथिको EN / नेपाली बटनले पनि यो बदल्छ।';

  @override
  String get textSizeTitle => 'अक्षरको आकार';

  @override
  String get textStandardOption => 'सामान्य अक्षर';

  @override
  String get textLargeOption => 'ठूलो अक्षर';

  @override
  String get largeTextOnStatus => 'ठूलो अक्षर खुला छ।';

  @override
  String get standardTextStatus => 'सामान्य अक्षर खुला छ।';

  @override
  String get textSizePhoneNote =>
      'तपाईंको फोनको आफ्नै अक्षर आकार सधैँ प्रयोग हुन्छ। ठूलो अक्षरले यसलाई अझ ठूलो बनाउँछ।';

  @override
  String get settingSaveFailed =>
      'यो सेटिङ सेभ हुन सकेन। कृपया फेरि प्रयास गर्नुहोस्।';

  @override
  String get sharingDefaultExplain =>
      'जोड्नाले कसैलाई तपाईंको हेरचाहकर्ता बनाउँछ। यो सेटिङले नयाँ यात्राका पुष्टि चरण, यात्रा अवस्था र प्रत्यक्ष GPS स्थान साझा गर्ने कि नगर्ने तय गर्छ। यात्राका बेला कुनै पनि समय साझेदारी रोक्न सक्नुहुन्छ। अभ्यास यात्रा कहिल्यै साझा हुँदैन।';

  @override
  String get sharingDefaultOn =>
      'नयाँ यात्रा जोडिएका हेरचाहकर्तासँग साझा हुनेछन्। यात्राका बेला साझेदारी बन्द गर्न सक्नुहुन्छ।';

  @override
  String get sharingDefaultOff =>
      'नयाँ यात्रा साझा हुने छैनन्। हेरचाहकर्ताले यात्राका जानकारी पाउनुहुने छैन।';

  @override
  String get shareTripsAction => 'मेरा यात्रा साझा गर्नुहोस्';

  @override
  String get dontShareTripsAction => 'मेरा यात्रा साझा नगर्नुहोस्';

  @override
  String get sharingBeforeStartOff =>
      'यो यात्राका लागि यात्रा साझेदारी बन्द हुनेछ। सेटिङमा यो बदल्न सक्नुहुन्छ।';

  @override
  String get sharingSettingsAction => 'साझेदारी सेटिङ';

  @override
  String get trustedCaretakersTitle => 'तपाईंका हेरचाहकर्ता';

  @override
  String get smsExplain =>
      'SMS मार्फत यात्राका सन्देश चाहनुहुन्छ कि छान्नुहोस्। यो संस्करणमा SMS पठाउने सुविधा छैन, त्यसैले अहिले कुनै SMS पठाइँदैन। सार्थीभित्रका सूचना सधैँ खुला रहन्छन्।';

  @override
  String get smsOnStatus =>
      'प्राथमिकता सेभ भयो: SMS अपडेट खुला। अहिले SMS पठाउन सकिँदैन; सूचना सार्थीमा देख्नुहुनेछ।';

  @override
  String get smsOffStatus =>
      'SMS अपडेट बन्द। सार्थीभित्रका सूचना खुला रहन्छन्।';

  @override
  String get turnSmsOnAction => 'SMS अपडेट खोल्नुहोस्';

  @override
  String get turnSmsOffAction => 'SMS अपडेट बन्द गर्नुहोस्';

  @override
  String get signOutTitle => 'साइन आउट गर्ने?';

  @override
  String get signOutMessage =>
      'तपाईं पछि फेरि साइन इन गर्न सक्नुहुन्छ। तपाईंको भाषा र अक्षर आकार उस्तै रहन्छन्।';

  @override
  String get staySignedInAction => 'साइन इन नै रहनुहोस्';

  @override
  String get sharingDetailOn => 'खुला: नयाँ यात्रा साझा हुन्छन्';

  @override
  String get sharingDetailOff => 'बन्द: नयाँ यात्रा साझा हुँदैनन्';

  @override
  String get smsDetailOn => 'खुला भनी सेभ भयो। अहिले SMS पठाइँदैन।';

  @override
  String get smsDetailOff => 'बन्द';

  @override
  String get askCaretakerHelpAction => 'हेरचाहकर्तासँग सहयोग माग्नुहोस्';

  @override
  String get generalHelpTitle => 'सहयोग पाउने तरिका';

  @override
  String get generalHelpMessage =>
      'साइन इन नगरेसम्म सार्थीले कसैलाई सम्पर्क गर्न सक्दैन। आफूले भरोसा गर्ने व्यक्तिलाई सहयोग माग्नुहोस्: तपाईंको हेरचाहकर्ता, परिवारको कोही, वा शिक्षक। उहाँलाई यो स्क्रिन देखाउनुहोस्।';

  @override
  String get generalHelpPasswordNote =>
      'पासवर्ड बिर्सनुभयो भने, पासवर्ड बिर्सनुभयो? बाट नयाँ बनाउन उहाँले सहयोग गर्न सक्नुहुन्छ।';

  @override
  String get backToSignInAction => 'साइन इनमा फर्कनुहोस्';

  @override
  String get caretakerHelpTitle => 'हेरचाहकर्ताका लागि सहयोग';

  @override
  String get caretakerHelpMessage =>
      'तपाईंका यात्रीका सहयोग अनुरोध र जानकारी सार्थीमा, सूचनाहरू र यात्रा स्क्रिनमा देखिन्छन्।';

  @override
  String get caretakerHelpSafety =>
      'सार्थी आपतकालीन सेवा होइन। यात्री खतरामा हुन सक्छन् भने, आफैँ उहाँलाई फोन गर्नुहोस् वा स्थानीय आपतकालीन सेवामा सम्पर्क गर्नुहोस्।';

  @override
  String get openAlertsAction => 'सूचनाहरू खोल्नुहोस्';

  @override
  String get apiErrorTimeout =>
      'जडानमा धेरै समय लाग्यो। फेरि प्रयास गर्नुहोस्।';

  @override
  String get apiErrorNoConnection =>
      'जडान हुन सकेन। इन्टरनेट जाँच गरेर फेरि प्रयास गर्नुहोस्।';

  @override
  String get apiErrorServiceFailed =>
      'सेवाले यो काम पूरा गर्न सकेन। पछि फेरि प्रयास गर्नुहोस्।';

  @override
  String get apiErrorCancelled => 'अनुरोध रोकियो।';

  @override
  String get apiErrorUnknown => 'केही गडबड भयो। फेरि प्रयास गर्नुहोस्।';

  @override
  String get apiErrorSignInAgain => 'कृपया फेरि साइन इन गर्नुहोस्।';

  @override
  String get apiErrorNotAllowed => 'यो खाताबाट यो काम गर्न मिल्दैन।';

  @override
  String get apiErrorNotFound => 'यो अब उपलब्ध छैन।';

  @override
  String get apiErrorConflict =>
      'यो पहिले नै बदलिइसकेको छ। जाँच गरेर फेरि प्रयास गर्नुहोस्।';

  @override
  String get apiErrorInvalidInput =>
      'तपाईंले लेखेको कुरा जाँच गरेर फेरि प्रयास गर्नुहोस्।';

  @override
  String get apiErrorTooManyTries =>
      'धेरै पटक प्रयास भयो। केही समय पर्खेर फेरि प्रयास गर्नुहोस्।';

  @override
  String get apiErrorServiceUnavailable =>
      'सार्थी अहिले उपलब्ध छैन। पछि फेरि प्रयास गर्नुहोस्।';

  @override
  String get sessionRestoring =>
      'तपाईंको सुरक्षित साइन इन जाँचिँदै छ। कृपया पर्खनुहोस्।';

  @override
  String get chooseRequestCaretakerMessage =>
      'यो ठाउँ थप्न सहयोग गर्ने हेरचाहकर्ता छान्नुहोस्।';

  @override
  String get placeRequestBackendText =>
      'कृपया मलाई नयाँ परिचित ठाउँ थप्न सहयोग गर्नुहोस्।';

  @override
  String get editDisplayNameAction => 'नाम सच्याउनुहोस्';

  @override
  String get editDisplayNameTitle => 'आफ्नो नाम परिवर्तन गर्नुहोस्';

  @override
  String get cancelLinkRequestTitle => 'यो जोड्ने अनुरोध रद्द गर्ने?';

  @override
  String get cancelLinkRequestMessage =>
      'यात्रीले अब यो अनुरोध देख्नुहुने छैन। नयाँ कोड लिएर फेरि अनुरोध गर्न सक्नुहुन्छ।';

  @override
  String get liveLocationTitle => 'प्रत्यक्ष स्थान';

  @override
  String get trackingActive => 'प्रत्यक्ष ट्र्याकिङ जोडिएको छ';

  @override
  String get trackingStarting => 'प्रत्यक्ष ट्र्याकिङ जोडिँदै छ';

  @override
  String get trackingDisconnected => 'जडान टुट्यो। फेरि प्रयास हुँदै छ।';

  @override
  String get trackingUnavailable => 'GPS स्थान उपलब्ध छैन';

  @override
  String get trackingOff => 'प्रत्यक्ष स्थान साझेदारी बन्द छ';

  @override
  String get travellerGpsConnecting =>
      'प्रत्यक्ष GPS साझेदारी जोडिँदै छ। अहिलेसम्म कुनै स्थान पठाइएको छैन।';

  @override
  String get travellerGpsSharingActive =>
      'प्रत्यक्ष GPS स्थान साझेदारी सक्रिय छ।';

  @override
  String get travellerGpsPermissionDenied =>
      'स्थान अनुमति नदिएकाले प्रत्यक्ष GPS सुरु हुन सकेन। फोनको सेटिङमा स्थान अनुमति दिनुहोस्।';

  @override
  String get travellerGpsServiceUnavailable =>
      'फोनको स्थान सेवा उपलब्ध नभएकाले प्रत्यक्ष GPS सुरु हुन सकेन।';

  @override
  String get travellerGpsConnectionLost =>
      'जडान टुटेकाले प्रत्यक्ष GPS हेरचाहकर्तासम्म पुगेको छैन। फेरि जोडिँदै छ।';

  @override
  String get travellerGpsUpdateRejected =>
      'पछिल्लो GPS स्थान सर्भरले स्वीकार गरेन। प्रत्यक्ष स्थान पठाइएको छैन।';

  @override
  String get noLiveLocation => 'अहिलेसम्म GPS स्थान प्राप्त भएको छैन।';

  @override
  String get liveLocationStale =>
      'यो स्थान पुरानो हो। यात्री अफलाइन हुन सक्नुहुन्छ।';

  @override
  String liveLocationUpdated(String time) {
    return 'अन्तिम स्थान अपडेट: $time';
  }

  @override
  String mapMarkerLabel(String name) {
    return '$nameको पछिल्लो GPS स्थान';
  }

  @override
  String get openStreetMapAttribution => 'OpenStreetMap योगदानकर्ता';

  @override
  String get trackingNotificationTitle => 'सार्थी यात्रा साझेदारी';

  @override
  String get trackingNotificationText =>
      'तपाईंको प्रत्यक्ष स्थान जोडिएका हेरचाहकर्तासँग साझा हुँदै छ।';

  @override
  String get trackingNotificationChannel => 'यात्रा स्थान साझेदारी';

  @override
  String get journeySyncOnline => 'अनलाइन। तपाईंको यात्राको प्रगति सुरक्षित छ।';

  @override
  String get journeySyncOffline =>
      'तपाईं अफलाइन हुनुहुन्छ। सुरक्षित चरणहरू हेर्दै यात्रा जारी राख्न सक्नुहुन्छ। प्रगति पछि पठाइनेछ, तर अहिले सहयोग अनुरोध र प्रत्यक्ष स्थान हेरचाहकर्तासम्म पुग्दैन।';

  @override
  String get journeySyncing =>
      'फेरि अनलाइन। सुरक्षित यात्राको प्रगति क्रमसँग पठाइँदै छ।';

  @override
  String get journeySyncFailed =>
      'तपाईंको प्रगति यस फोनमा सुरक्षित छ, तर पठाउन सकिएन। जडान तयार भएपछि फेरि प्रयास गर्नुहोस्।';

  @override
  String get journeySyncConflict =>
      'तपाईंको प्रगति यस फोनमा सुरक्षित छ, तर सर्भरको यात्रासँग मिलेन। अर्को यात्रा सुरु नगर्नुहोस्; फेरि प्रयास गर्नुहोस् वा भरोसायोग्य व्यक्तिसँग सहयोग माग्नुहोस्।';

  @override
  String get journeySyncSessionExpired =>
      'तपाईंको प्रगति यस फोनमा सुरक्षित छ, तर सत्र सकियो। पठाउनुअघि फेरि साइन इन गर्नुहोस्।';

  @override
  String get retrySyncAction => 'प्रगति फेरि पठाउने प्रयास गर्नुहोस्';

  @override
  String get offlineHelpUnavailable =>
      'तपाईं अफलाइन हुनुहुन्छ। सहयोग अनुरोध र प्रत्यक्ष स्थान हेरचाहकर्तासम्म पुग्दैन। नम्बर उपलब्ध भए फोन एपबाट कल गर्न सक्नुहुन्छ।';

  @override
  String get placeWork => 'काम';

  @override
  String get routeKindWalking => 'हिँडेर';

  @override
  String get routeKindWalkingBus => 'हिँडेर + बस';

  @override
  String get destinationLocationTitle => 'नक्सामा गन्तव्य';

  @override
  String get moveMapPinHint => 'नक्सा सारेर ठीक ठाउँमा पिन राख्नुहोस्।';

  @override
  String get placePinAction => 'यहाँ पिन राख्नुहोस्';

  @override
  String get startingPointTitle => 'सुरु गर्ने ठाउँ';

  @override
  String get savedStartingPoint => 'सुरक्षित ठाउँ';

  @override
  String get mapStartingPoint => 'नक्सामा सुरु गर्ने ठाउँ छान्नुहोस्';

  @override
  String get travellerCurrentLocation => 'यात्रीको हालको स्थान';

  @override
  String get currentLocationExplain =>
      'नेभिगेसन सुरु गर्दा अनुमति पाएपछि यात्रीको GPS स्थान लिइन्छ।';

  @override
  String get routeTypeTitle => 'मार्गको प्रकार';

  @override
  String get boardingPointTitle => 'बस चढ्ने ठाउँ';

  @override
  String get exitPointTitle => 'बस ओर्लने ठाउँ';

  @override
  String get routePreviewTitle => 'निर्देशन हेर्नुहोस्';

  @override
  String get routePreviewFailed =>
      'हिँड्ने निर्देशन बनाउन सकिएन। ठाउँ जाँचेर फेरि प्रयास गर्नुहोस्।';

  @override
  String get realGpsMode => 'वास्तविक GPS नेभिगेसन';

  @override
  String get simulationMode => 'नेभिगेसन अभ्यास';

  @override
  String get chooseNavigationMode => 'नेभिगेसन प्रकार छान्नुहोस्';

  @override
  String get simulationNotice =>
      'अभ्यासले तोकिएका बिन्दु प्रयोग गर्छ। यो यात्रीको वास्तविक स्थान होइन।';

  @override
  String get liveGpsLabel => 'प्रत्यक्ष GPS';

  @override
  String get simulationLabel => 'अभ्यास';

  @override
  String get routeProgressLegend =>
      'हल्का मार्ग: पूरा भयो। गाढा मार्ग: बाँकी छ।';

  @override
  String get confirmedProgressMarker => 'पछिल्लो पुष्टि गरिएको यात्राको बिन्दु';

  @override
  String get currentLocationNeedsRealGps =>
      'यात्रीको हालको स्थानका लागि वास्तविक GPS नेभिगेसन चाहिन्छ।';
}
