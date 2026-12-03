import 'package:flutter_test/flutter_test.dart';
import 'package:sarthi/l10n/generated/app_localizations_en.dart';
import 'package:sarthi/l10n/generated/app_localizations_ne.dart';
import 'package:sarthi/mock/mock_auth_service.dart';
import 'package:sarthi/mock/mock_places_service.dart';
import 'package:sarthi/models/saved_place.dart';
import 'package:sarthi/models/user_role.dart';
import 'package:sarthi/services/auth_service.dart';
import 'package:sarthi/utils/place_labels.dart';

void main() {
  test('sample places are separate for each traveller', () async {
    final places = MockPlacesService();
    final a = await places.savedPlaces('a');
    final b = await places.savedPlaces('b');
    expect(a.map((p) => p.kind), samplePlaceKinds);
    expect(a.map((p) => p.id), everyElement(startsWith('a-')));
    expect(b.map((p) => p.id), everyElement(startsWith('b-')));
    expect(a.every((p) => p.name == null), true);
  });

  test('without seeding a new traveller has no places', () async {
    expect(
      await MockPlacesService(seedSamplePlaces: false).savedPlaces('x'),
      isEmpty,
    );
  });

  test('labels use the saved name or the localized kind', () {
    final en = AppLocalizationsEn();
    final ne = AppLocalizationsNe();
    const home = SavedPlace(id: '1', kind: PlaceKind.home);
    const named = SavedPlace(id: '2', kind: PlaceKind.other, name: ' Library ');
    expect(placeLabel(en, home), 'Home');
    expect(placeLabel(ne, home), 'घर');
    expect(placeLabel(en, named), 'Library');
    expect(
      placeLabel(en, const SavedPlace(id: '3', kind: PlaceKind.other)),
      'Saved place',
    );
  });

  test('mock sign-in returns a role-scoped account with its name', () async {
    final auth = MockAuthService();
    await auth.register(
      role: UserRole.traveller,
      name: ' Test Person ',
      email: 'Me@Example.com',
      mobile: '9800001234',
      password: 'long enough',
    );
    final result = await auth.signIn(
      role: UserRole.traveller,
      identifier: 'me@example.com',
      password: 'long enough',
    );
    final account = (result as SignInSuccess).account;
    expect(account.role, UserRole.traveller);
    expect(account.name, 'Test Person');
    expect(account.id, 'traveller:me@example.com');
  });
}
