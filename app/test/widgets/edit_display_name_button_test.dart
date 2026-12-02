import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sarthi/config/app_config.dart';
import 'package:sarthi/models/signed_in_account.dart';
import 'package:sarthi/models/user_role.dart';
import 'package:sarthi/providers/session_state.dart';
import 'package:sarthi/services/account_profile_service.dart';
import 'package:sarthi/widgets/edit_display_name_button.dart';

import '../helpers/pump_sarthi.dart';

class _RecordingProfileService implements AccountProfileService {
  _RecordingProfileService(this.account);

  SignedInAccount account;
  final updatedNames = <String>[];

  @override
  Future<SignedInAccount> updateDisplayName(String displayName) async {
    updatedNames.add(displayName);
    account = SignedInAccount(
      id: account.id,
      role: account.role,
      name: displayName,
      identifier: account.identifier,
    );
    return account;
  }

  @override
  Future<SignedInAccount> profile() async => account;

  @override
  Future<AccountPreferences> preferences() => throw UnimplementedError();

  @override
  Future<AccountPreferences> updatePreferences({
    String? locale,
    bool? largeTextEnabled,
    bool? audioGuidanceEnabled,
    bool? smsUpdatesEnabled,
  }) => throw UnimplementedError();
}

Future<({SessionState session, _RecordingProfileService profile})> pumpEditor(
  WidgetTester tester,
  UserRole role,
) async {
  final account = SignedInAccount(
    id: role == UserRole.traveller ? 't1' : 'c1',
    role: role,
    name: 'Old Name',
    identifier: 'person@example.com',
  );
  final session = SessionState()..signIn(account);
  final profile = _RecordingProfileService(account);
  addTearDown(session.dispose);

  await pumpSarthi(
    tester,
    MultiProvider(
      providers: [
        Provider<AppConfig>.value(
          value: AppConfig(
            apiBaseUrl: AppConfig.localApiBaseUrl,
            isProduction: false,
            mode: AppMode.development,
          ),
        ),
        ChangeNotifierProvider<SessionState>.value(value: session),
        Provider<AccountProfileService>.value(value: profile),
      ],
      child: const EditDisplayNameButton(),
    ),
  );
  return (session: session, profile: profile);
}

void main() {
  for (final role in UserRole.values) {
    testWidgets('${role.name} can cancel the edit-name dialog safely', (
      tester,
    ) async {
      final world = await pumpEditor(tester, role);

      await tester.tap(find.byKey(const Key('edit-display-name')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('display-name-field')), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('display-name-field')), findsNothing);
      expect(world.profile.updatedNames, isEmpty);
      expect(world.session.account?.name, 'Old Name');
      expect(tester.takeException(), isNull);
    });

    testWidgets('${role.name} can save the edited name safely', (tester) async {
      final world = await pumpEditor(tester, role);

      await tester.tap(find.byKey(const Key('edit-display-name')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('display-name-field')),
        'New Name',
      );
      await tester.tap(find.byKey(const Key('save-display-name')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('display-name-field')), findsNothing);
      expect(world.profile.updatedNames, ['New Name']);
      expect(world.session.account?.name, 'New Name');
      expect(tester.takeException(), isNull);
    });
  }
}
