import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sarthi/constants/preference_keys.dart';
import 'package:sarthi/models/signed_in_account.dart';
import 'package:sarthi/models/user_role.dart';
import 'package:sarthi/providers/app_state.dart';
import 'package:sarthi/providers/journey_state.dart';
import 'package:sarthi/providers/session_state.dart';
import 'package:sarthi/routes/app_route_names.dart';
import 'package:sarthi/screens/authentication/sign_in/sign_in_screen.dart';
import 'package:sarthi/services/auth_service.dart';
import 'package:sarthi/theme/larger_text_scaler.dart';
import 'package:sarthi/widgets/option_button.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_speech_call.dart';
import '../helpers/pump_app.dart';
import '../helpers/pump_sarthi.dart';
import 'journey_lifecycle_test.dart'
    show World, field, go, startRoute, systemBack, tap, traveller, carer;

const otherTraveller = SignedInAccount(
  id: 't2',
  role: UserRole.traveller,
  name: 'Bina',
);

/// One app run with the shared mocks and a recording speech fake.
Future<AppState> open(
  WidgetTester tester,
  World w, {
  FakeSpeechService? speech,
  String language = 'en',
  Size size = figmaPhone,
  double textScale = 1,
}) => pumpApp(
  tester,
  AppRoutePaths.welcome,
  language: language,
  size: size,
  textScale: textScale,
  authService: w.auth,
  accountLinkService: w.links,
  journeyMonitorService: w.journeys,
  alertService: w.alerts,
  tripHistoryService: w.trips,
  routeService: w.routes,
  speechService: speech,
);

Future<void> signIn(
  WidgetTester tester,
  World w,
  SignedInAccount account,
) async {
  w.auth.signInResult = SignInSuccess(account);
  go(tester, AppRoutePaths.auth(account.role, AuthStep.signIn));
  await tester.pumpAndSettle();
  await tester.enterText(field('sign-in-identifier'), 'someone@example.com');
  await tester.enterText(field('sign-in-password'), 'secret pass 123');
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  await tap(tester, 'sign-in-submit');
}

T read<T>(WidgetTester tester) =>
    Provider.of<T>(tester.element(find.byType(Scaffold).last), listen: false);

bool selected(WidgetTester tester, String key) =>
    tester.widget<OptionButton>(find.byKey(Key(key))).selected;

TextScaler scalerAt(WidgetTester tester) =>
    MediaQuery.textScalerOf(tester.element(find.byType(Scaffold).last));

/// The last action on each settings screen; reaching it proves the page
/// scrolls to every control.
final lastKey = {
  for (final role in UserRole.values) ...{
    AppRoutePaths.settings(role): 'settings-back',
    AppRoutePaths.settingsLanguage(role): 'language-back',
    AppRoutePaths.settingsTextSize(role): 'text-size-back',
    AppRoutePaths.signOut(role): 'confirm-sign-out',
  },
  AppRoutePaths.travellerSharingSettings: 'sharing-default-back',
  AppRoutePaths.travellerCaretakers: 'trusted-back',
  AppRoutePaths.caretakerSms: 'sms-back',
};

Future<void> tapVisibleCheck(WidgetTester tester, String key) async {
  final finder = find.byKey(Key(key));
  await tester.scrollUntilVisible(
    finder,
    300,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  final box = tester.getRect(finder);
  expect(box.left, greaterThanOrEqualTo(0), reason: key);
  expect(box.right, lessThanOrEqualTo(narrowPhone.width), reason: key);
}

void main() {
  group('Traveller settings (E01)', () {
    testWidgets('opens from D01 and shows each current value', (tester) async {
      final w = World();
      await open(tester, w);
      await signIn(tester, w, traveller);
      await tap(tester, 'settings');
      expect(find.text('Your settings'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);
      expect(find.text('Standard text'), findsOneWidget);
      expect(find.text('On: new trips are shared'), findsOneWidget);
      expect(find.text('Trusted caretakers'), findsOneWidget);
      // HELP stays visible on traveller screens.
      expect(find.byKey(const Key('help-button')), findsOneWidget);
      await expectAccessibleGuidelines(tester);
    });

    testWidgets('the profile Settings button opens E01 too', (tester) async {
      final w = World();
      await open(tester, w);
      await signIn(tester, w, traveller);
      await tap(tester, 'open-profile');
      await tap(tester, 'profile-settings');
      expect(find.text('Your settings'), findsOneWidget);
      await tap(tester, 'settings-back');
      expect(find.text('My profile'), findsOneWidget);
    });
  });

  group('language (E08)', () {
    testWidgets(
      'choosing नेपाली saves it, stops speech, and matches the pill',
      (tester) async {
        final w = World();
        final speech = FakeSpeechService();
        await open(tester, w, speech: speech);
        await signIn(tester, w, traveller);
        go(tester, AppRoutePaths.settingsLanguage(UserRole.traveller));
        await tester.pumpAndSettle();
        expect(find.text('Choose your language'), findsOneWidget);
        expect(selected(tester, 'language-en'), isTrue);
        expect(selected(tester, 'language-ne'), isFalse);

        await tap(tester, 'listen-button');
        final stopsBefore = speech.stops;
        await tap(tester, 'language-ne');
        expect(speech.stops, greaterThan(stopsBefore));
        expect(find.text('आफ्नो भाषा छान्नुहोस्'), findsOneWidget);
        expect(selected(tester, 'language-ne'), isTrue);
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString(PreferenceKeys.languageCode), 'ne');

        // The header pill changes the same setting; E08 follows it.
        await tap(tester, 'language-pill');
        expect(find.text('Choose your language'), findsOneWidget);
        expect(selected(tester, 'language-en'), isTrue);
        expect(prefs.getString(PreferenceKeys.languageCode), 'en');
      },
    );

    testWidgets('both options are announced as selected or not', (
      tester,
    ) async {
      final w = World();
      await open(tester, w);
      await signIn(tester, w, traveller);
      go(tester, AppRoutePaths.settingsLanguage(UserRole.traveller));
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(find.byKey(const Key('language-en'))),
        isSemantics(
          label: 'English',
          isButton: true,
          isSelected: true,
          isInMutuallyExclusiveGroup: true,
        ),
      );
      expect(
        tester.getSemantics(find.byKey(const Key('language-ne'))),
        isSemantics(
          label: 'नेपाली',
          isButton: true,
          isSelected: false,
          isInMutuallyExclusiveGroup: true,
        ),
      );
      await expectAccessibleGuidelines(tester);
    });
  });

  group('text size (E02)', () {
    testWidgets('Large text adds to the phone setting and is saved', (
      tester,
    ) async {
      final w = World();
      await open(tester, w);
      await signIn(tester, w, traveller);
      go(tester, AppRoutePaths.settingsTextSize(UserRole.traveller));
      await tester.pumpAndSettle();
      expect(find.text('Standard text is on.'), findsOneWidget);
      expect(scalerAt(tester).scale(24), 24);

      await tap(tester, 'text-large');
      expect(find.text('Large text is on.'), findsOneWidget);
      expect(selected(tester, 'text-large'), isTrue);
      expect(scalerAt(tester), isA<LargerTextScaler>());
      expect(scalerAt(tester).scale(24), closeTo(28.8, 0.001));
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(PreferenceKeys.largeTextEnabled), isTrue);

      await tap(tester, 'text-standard');
      expect(find.text('Standard text is on.'), findsOneWidget);
      expect(scalerAt(tester).scale(24), 24);
      expect(prefs.getBool(PreferenceKeys.largeTextEnabled), isFalse);
    });

    testWidgets('never reduces a phone already at 2×', (tester) async {
      final w = World();
      await open(tester, w, size: narrowPhone, textScale: 2);
      await signIn(tester, w, traveller);
      go(tester, AppRoutePaths.settingsTextSize(UserRole.traveller));
      await tester.pumpAndSettle();
      await tap(tester, 'text-large');
      expect(scalerAt(tester).scale(24), 48);
      expect(tester.takeException(), isNull);
    });
  });

  group('journey sharing default', () {
    testWidgets('explains sharing, and Off makes new trips start unshared', (
      tester,
    ) async {
      final w = World();
      await open(tester, w);
      await signIn(tester, w, traveller);
      go(tester, AppRoutePaths.travellerSharingSettings);
      await tester.pumpAndSettle();
      expect(find.textContaining('Linking makes someone'), findsOneWidget);
      expect(find.textContaining('cannot see where you are'), findsOneWidget);
      expect(
        find.textContaining('Practice trips are never shared'),
        findsOneWidget,
      );
      expect(
        find.text(
          'New trips will be shared with your linked caretakers. '
          'You can turn sharing off during a trip.',
        ),
        findsOneWidget,
      );
      await tap(tester, 'sharing-default-toggle');
      expect(
        find.text(
          'New trips will not be shared. '
          'Your caretakers will not get trip updates.',
        ),
        findsOneWidget,
      );
      // Linking is untouched: the caretaker is still linked.
      expect(await w.links.linkedCaretakers('t1'), isNotEmpty);

      go(tester, AppRoutePaths.travellerRoute('t1-centre', 'easy'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Journey sharing will be off for this trip. '
          'You can change this in Settings.',
        ),
        findsOneWidget,
      );
      await tap(tester, 'start-trip');
      expect(read<JourneyState>(tester).sharing, isFalse);
      expect(await w.seen(), isNull);
      await tap(tester, 'step-done');
      expect(await w.seen(), isNull);
    });

    testWidgets('J02 can change the setting before starting', (tester) async {
      final w = World();
      final state = await open(tester, w);
      await signIn(tester, w, traveller);
      await state.setJourneySharingDefault('t1', false);
      go(tester, AppRoutePaths.travellerRoute('t1-centre', 'easy'));
      await tester.pumpAndSettle();
      await tap(tester, 'sharing-before-start-settings');
      await tap(tester, 'sharing-default-toggle');
      await tap(tester, 'sharing-default-back');
      expect(find.textContaining('Journey sharing will be on'), findsOneWidget);
      await tap(tester, 'start-trip');
      expect(read<JourneyState>(tester).sharing, isTrue);
      expect(await w.seen(), isNotNull);
    });

    testWidgets('sharing can still be stopped during a trip', (tester) async {
      final w = World();
      await open(tester, w);
      await signIn(tester, w, traveller);
      await startRoute(tester, 'easy');
      await tap(tester, 'pause-trip');
      await tap(tester, 'journey-sharing');
      await tap(tester, 'toggle-sharing');
      expect(read<JourneyState>(tester).sharing, isFalse);
      // The saved default is not changed by the in-trip switch.
      expect(read<AppState>(tester).journeySharingDefault('t1'), isTrue);
    });

    testWidgets('practice is never shared, whatever the default', (
      tester,
    ) async {
      final w = World();
      await open(tester, w);
      await signIn(tester, w, traveller);
      await tap(tester, 'practice');
      await tap(tester, 'start-practice');
      await tap(tester, 'step-done');
      expect(await w.seen(), isNull);
    });

    testWidgets('the default belongs to one traveller only', (tester) async {
      final w = World();
      final state = await open(tester, w);
      await signIn(tester, w, traveller);
      await state.setJourneySharingDefault('t1', false);
      await tap(tester, 'open-profile');
      await tap(tester, 'sign-out');
      await tap(tester, 'confirm-sign-out');
      await signIn(tester, w, otherTraveller);
      go(tester, AppRoutePaths.settings(UserRole.traveller));
      await tester.pumpAndSettle();
      expect(find.text('On: new trips are shared'), findsOneWidget);
    });
  });

  group('trusted caretakers (E03)', () {
    testWidgets('lists real links only and opens L08', (tester) async {
      final w = World();
      await open(tester, w);
      await signIn(tester, w, traveller);
      go(tester, AppRoutePaths.settings(UserRole.traveller));
      await tester.pumpAndSettle();
      await tap(tester, 'settings-caretakers');
      expect(find.text('Your caretakers'), findsOneWidget);
      expect(find.text('Carer'), findsOneWidget);
      await tap(tester, 'trusted-sharing');
      expect(find.text('Journey sharing'), findsWidgets);
      await systemBack(tester);
      await tap(tester, 'trusted-c1');
      expect(find.byKey(const Key('trusted-c1')), findsNothing);
    });

    testWidgets('says so when no caretaker is linked', (tester) async {
      final w = World(linked: false);
      await open(tester, w);
      await signIn(tester, w, traveller);
      go(tester, AppRoutePaths.travellerCaretakers);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('no-linked-caretakers')), findsOneWidget);
    });
  });

  group('caretaker settings (C19) and SMS (C20–C22)', () {
    testWidgets('opens from L02 and shows the SMS preference', (tester) async {
      final w = World();
      await open(tester, w);
      await signIn(tester, w, carer);
      await tap(tester, 'open-profile');
      await tap(tester, 'profile-settings');
      expect(find.text('Caretaker settings'), findsOneWidget);
      expect(find.text('SMS updates'), findsOneWidget);
      expect(find.text('Off'), findsOneWidget);
      await expectAccessibleGuidelines(tester);
    });

    testWidgets('SMS is a stored preference only; nothing claims delivery', (
      tester,
    ) async {
      final w = World();
      await open(tester, w);
      await signIn(tester, w, carer);
      go(tester, AppRoutePaths.caretakerSms);
      await tester.pumpAndSettle();
      expect(find.textContaining('no SMS is sent yet'), findsOneWidget);
      expect(
        find.text('SMS updates off. Alerts in Sarthi remain on.'),
        findsOneWidget,
      );
      await tap(tester, 'sms-toggle');
      expect(
        find.text(
          'Preference saved: SMS updates on. No SMS can be sent yet; '
          'you will see alerts in Sarthi.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('sent to'), findsNothing);
      expect(find.textContaining('delivered'), findsNothing);
      await tap(tester, 'sms-back');
      expect(find.text('Saved as on. No SMS is sent yet.'), findsOneWidget);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(PreferenceKeys.smsUpdates('c1')), isTrue);
      expect(prefs.getBool(PreferenceKeys.smsUpdates('c2')), isNull);
    });

    testWidgets('a traveller cannot open caretaker settings', (tester) async {
      final w = World();
      await open(tester, w);
      await signIn(tester, w, traveller);
      for (final location in [
        AppRoutePaths.settings(UserRole.caretaker),
        AppRoutePaths.caretakerSms,
      ]) {
        go(tester, location);
        await tester.pumpAndSettle();
        expect(find.text('Caretaker settings'), findsNothing);
        expect(find.text('SMS updates'), findsNothing);
      }
    });
  });

  group('sign out (E07)', () {
    for (final (role, account) in [
      (UserRole.traveller, traveller),
      (UserRole.caretaker, carer),
    ]) {
      testWidgets('${role.name}: Stay signed in keeps the session', (
        tester,
      ) async {
        final w = World();
        await open(tester, w);
        await signIn(tester, w, account);
        go(tester, AppRoutePaths.settings(role));
        await tester.pumpAndSettle();
        await tap(tester, 'settings-sign-out');
        expect(find.text('Sign out?'), findsOneWidget);
        await tap(tester, 'stay-signed-in');
        expect(read<SessionState>(tester).account?.id, account.id);
        expect(
          find.text(
            role == UserRole.traveller ? 'Your settings' : 'Caretaker settings',
          ),
          findsOneWidget,
        );
      });

      testWidgets('${role.name}: Sign out ends the session, keeps device '
          'settings', (tester) async {
        final w = World();
        final speech = FakeSpeechService();
        final state = await open(tester, w, speech: speech);
        await signIn(tester, w, account);
        await state.setLargeTextEnabled(true);
        await state.setLanguagePreference('ne');
        await tester.pumpAndSettle();
        go(tester, AppRoutePaths.signOut(role));
        await tester.pumpAndSettle();
        final stops = speech.stops;
        await tap(tester, 'confirm-sign-out');
        expect(find.byType(SignInScreen), findsOneWidget);
        expect(read<SessionState>(tester).account, isNull);
        expect(speech.stops, greaterThan(stops));
        expect(state.languageCode, 'ne');
        expect(state.largeTextEnabled, isTrue);
        go(tester, AppRoutePaths.settings(role));
        await tester.pumpAndSettle();
        expect(find.byType(SignInScreen), findsOneWidget);
      });
    }

    testWidgets('during a trip, Sign out asks to end the trip first', (
      tester,
    ) async {
      final w = World();
      await open(tester, w);
      await signIn(tester, w, traveller);
      await startRoute(tester, 'easy');
      go(tester, AppRoutePaths.settings(UserRole.traveller));
      await tester.pumpAndSettle();
      await tap(tester, 'settings-sign-out');
      expect(
        find.text('You are on a trip. Signing out ends it.'),
        findsOneWidget,
      );
      expect(find.text('Sign out?'), findsNothing);
    });
  });

  group('responsive and Nepali', () {
    for (final language in ['en', 'ne']) {
      for (final (role, account, locations) in [
        (
          UserRole.traveller,
          traveller,
          [
            AppRoutePaths.settings(UserRole.traveller),
            AppRoutePaths.settingsLanguage(UserRole.traveller),
            AppRoutePaths.settingsTextSize(UserRole.traveller),
            AppRoutePaths.travellerSharingSettings,
            AppRoutePaths.travellerCaretakers,
            AppRoutePaths.signOut(UserRole.traveller),
          ],
        ),
        (
          UserRole.caretaker,
          carer,
          [
            AppRoutePaths.settings(UserRole.caretaker),
            AppRoutePaths.caretakerSms,
            AppRoutePaths.settingsLanguage(UserRole.caretaker),
            AppRoutePaths.settingsTextSize(UserRole.caretaker),
            AppRoutePaths.signOut(UserRole.caretaker),
          ],
        ),
      ]) {
        testWidgets('$language ${role.name} settings fit at 320 dp and 2x', (
          tester,
        ) async {
          final w = World();
          final state = await open(
            tester,
            w,
            language: language,
            size: narrowPhone,
            textScale: 2,
          );
          await signIn(tester, w, account);
          await state.setLargeTextEnabled(true);
          for (final location in locations) {
            go(tester, location);
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull, reason: location);
            await tapVisibleCheck(tester, lastKey[location]!);
            expect(tester.takeException(), isNull, reason: location);
          }
        });
      }
    }
  });
}
