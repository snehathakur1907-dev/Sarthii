import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sarthi/models/user_role.dart';
import 'package:sarthi/routes/app_route_names.dart';
import 'package:sarthi/screens/caretaker/dashboard/caretaker_dashboard_screen.dart';
import 'package:sarthi/screens/traveller/home/traveller_home_screen.dart';

import '../helpers/pump_app.dart';

// The app's own services only (no fixtures or fakes): accounts are
// registered through the screens and everything happens in one running app,
// as on a phone where two people sign in one after the other.

const travellerEmail = 'asha.test@example.com';
const caretakerEmail = 'carer.test@example.com';
const password = 'pass word twelve secure';

Finder field(String key) =>
    find.descendant(of: find.byKey(Key(key)), matching: find.byType(TextField));

String path(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(Scaffold).last))
        .routerDelegate
        .currentConfiguration
        .uri
        .path;

void go(WidgetTester tester, String location) =>
    GoRouter.of(tester.element(find.byType(Scaffold).last)).go(location);

Future<void> tap(WidgetTester tester, String key) =>
    tapVisible(tester, find.byKey(Key(key)));

Future<void> open(WidgetTester tester, String location) async {
  go(tester, location);
  await tester.pumpAndSettle();
}

var _mobiles = 0;

Future<void> register(
  WidgetTester tester,
  UserRole role,
  String name,
  String email,
) async {
  await open(tester, AppRoutePaths.auth(role, AuthStep.register));
  await tester.enterText(field('register-name'), name);
  await tester.enterText(field('register-email'), email);
  // Each account needs its own mobile number.
  await tester.enterText(
    field('register-mobile'),
    '980000${1000 + _mobiles++}',
  );
  await tester.enterText(field('register-password'), password);
  await tester.enterText(field('register-confirm-password'), password);
  await tap(tester, 'register-continue');
  await tap(tester, 'register-create');
  await tap(tester, 'registered-sign-in');
}

Future<void> signIn(WidgetTester tester, UserRole role, String email) async {
  await open(tester, AppRoutePaths.auth(role, AuthStep.signIn));
  await tester.enterText(field('sign-in-identifier'), email);
  await tester.enterText(field('sign-in-password'), password);
  await tap(tester, 'sign-in-submit');
}

Future<void> signOut(WidgetTester tester, UserRole role) async {
  await open(tester, AppRoutePaths.profile(role));
  await tap(tester, 'sign-out');
  await tap(tester, 'confirm-sign-out');
}

void main() {
  testWidgets('link, place request, saved place, edit, remove, unlink', (
    tester,
  ) async {
    await pumpApp(tester, AppRoutePaths.welcome);

    // 1–2. Register both accounts.
    await register(tester, UserRole.traveller, 'Asha', travellerEmail);
    await register(tester, UserRole.caretaker, 'Carer', caretakerEmail);

    // 3. The traveller makes a code.
    await signIn(tester, UserRole.traveller, travellerEmail);
    expect(find.byType(TravellerHomeScreen), findsOneWidget);
    await tap(tester, 'open-profile');
    await tap(tester, 'link-caretaker');
    final code = tester
        .widget<Text>(find.byKey(const Key('code-display-code')))
        .data!;
    await signOut(tester, UserRole.traveller);

    // 4. The caretaker sends a request with it; nothing is shared yet.
    await signIn(tester, UserRole.caretaker, caretakerEmail);
    expect(find.byKey(const Key('no-linked-travellers')), findsOneWidget);
    await tap(tester, 'link-traveller');
    await tester.enterText(field('link-code-field'), code);
    await tap(tester, 'send-link-request');
    expect(find.textContaining('Waiting for Asha'), findsOneWidget);
    await signOut(tester, UserRole.caretaker);

    // 5. The traveller approves after seeing what is shared.
    await signIn(tester, UserRole.traveller, travellerEmail);
    await tap(tester, 'open-profile');
    await tapVisible(tester, find.textContaining('Wants to link'));
    await tap(tester, 'approve-yes');
    await tap(tester, 'share-yes');
    expect(find.text('Asha ↔ Carer'), findsOneWidget);

    // 6. Both profiles show the link.
    await tap(tester, 'link-result-profile');
    expect(find.text('Carer'), findsOneWidget);

    // 7. The traveller asks for a new place.
    await open(tester, AppRoutePaths.travellerNewPlace);
    await tap(tester, 'ask-caretaker-place');
    await tap(tester, 'place-request-send');
    expect(find.text('Request sent'), findsOneWidget);
    await signOut(tester, UserRole.traveller);

    await signIn(tester, UserRole.caretaker, caretakerEmail);
    expect(find.text('Asha’s journey'), findsOneWidget);
    await tap(tester, 'open-profile');
    expect(find.text('Asha'), findsOneWidget);

    // 8. The caretaker receives it and 9. adds the place.
    await open(tester, AppRoutePaths.caretakerRequests);
    await tapVisible(tester, find.text('Asha'));
    await tap(tester, 'request-add-place');
    await tap(tester, 'kind-other');
    await tester.enterText(field('place-name'), 'Library');
    await tap(tester, 'add-place-continue');
    await tap(tester, 'save-place');
    expect(find.text('Library saved'), findsOneWidget);
    expect(find.text('Asha’s request is answered.'), findsOneWidget);
    await signOut(tester, UserRole.caretaker);

    // 10. It is on the traveller's D01.
    await signIn(tester, UserRole.traveller, travellerEmail);
    expect(find.text('Library'), findsOneWidget);
    await signOut(tester, UserRole.traveller);

    // 11. The caretaker edits it, then removes it.
    await signIn(tester, UserRole.caretaker, caretakerEmail);
    await open(tester, AppRoutePaths.caretakerPlaces);
    await tapVisible(tester, find.text('Library'));
    await tester.enterText(field('place-name'), 'City Library');
    await tap(tester, 'save-changes');
    await tap(tester, 'confirm-route-preview');
    expect(find.text('Place updated'), findsOneWidget);
    await signOut(tester, UserRole.caretaker);
    await signIn(tester, UserRole.traveller, travellerEmail);
    expect(find.text('City Library'), findsOneWidget);
    await signOut(tester, UserRole.traveller);

    await signIn(tester, UserRole.caretaker, caretakerEmail);
    await open(tester, AppRoutePaths.caretakerPlaces);
    await tapVisible(tester, find.text('City Library'));
    await tap(tester, 'remove-place');
    await tap(tester, 'confirm-remove');
    expect(find.text('Place removed'), findsOneWidget);

    // 12. The caretaker unlinks.
    await open(tester, AppRoutePaths.caretakerProfile);
    await tapVisible(tester, find.text('Asha'));
    expect(find.text('Asha’s account'), findsOneWidget);
    await tap(tester, 'connected-unlink');
    expect(find.text('Unlink Asha?'), findsOneWidget);
    await tap(tester, 'confirm-unlink');
    expect(find.text('Accounts unlinked'), findsOneWidget);

    // 13. Access ends at once, including through old links.
    await tap(tester, 'unlinked-profile');
    expect(find.byKey(const Key('no-linked-travellers')), findsOneWidget);
    for (final location in [
      AppRoutePaths.caretakerPlaces,
      AppRoutePaths.caretakerJourney,
      AppRoutePaths.caretakerHistory,
      AppRoutePaths.caretakerTraveller(
        'traveller:${travellerEmail.toLowerCase()}',
      ),
    ]) {
      await open(tester, location);
      expect(find.text('Asha’s journey'), findsNothing, reason: location);
      expect(find.text('Home'), findsNothing, reason: location);
    }
    await open(tester, AppRoutePaths.home(UserRole.caretaker));
    expect(find.byType(CaretakerDashboardScreen), findsOneWidget);
    expect(find.byKey(const Key('no-linked-travellers')), findsOneWidget);
    await signOut(tester, UserRole.caretaker);

    // The traveller keeps their own places; no caretaker is linked.
    await signIn(tester, UserRole.traveller, travellerEmail);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('City Library'), findsNothing);
    await tap(tester, 'open-profile');
    expect(find.text('No caretakers are linked yet.'), findsOneWidget);
    await open(tester, AppRoutePaths.travellerPlaceRequest);
    expect(find.text('No caretaker linked'), findsOneWidget);
    expect(path(tester), AppRoutePaths.travellerPlaceRequest);
    expect(tester.takeException(), isNull);
  });
}
