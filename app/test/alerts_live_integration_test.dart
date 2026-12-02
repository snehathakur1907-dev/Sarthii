import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sarthi/config/app_config.dart';
import 'package:sarthi/models/caretaker_alert.dart';
import 'package:sarthi/models/user_role.dart';
import 'package:sarthi/services/account_link_service.dart';
import 'package:sarthi/services/alert_service.dart';
import 'package:sarthi/services/alert_updates.dart';
import 'package:sarthi/services/api_account_link_service.dart';
import 'package:sarthi/services/api_alert_service.dart';
import 'package:sarthi/services/api_auth_service.dart';
import 'package:sarthi/services/api_client.dart';
import 'package:sarthi/services/auth_service.dart';
import 'package:sarthi/services/secure_token_store.dart';

import 'application_foundation_test.dart' show FakeSecureStorage;

/// Actual Flutter REST and Socket.IO adapters -> Express -> MySQL acceptance
/// gate. It creates isolated accounts and does not depend on journey fixtures.
void main() {
  final enabled = Platform.environment['SARTHI_RUN_LIVE_ALERT_TESTS'] == 'true';

  test('standalone assistance reaches an authorized caretaker and can be acknowledged', () async {
    final baseUrl =
        Platform.environment['SARTHI_ALERT_TEST_BASE_URL'] ??
        'http://localhost:3000';
    final config = AppConfig(
      apiBaseUrl: baseUrl,
      isProduction: false,
      mode: AppMode.development,
    );
    final travellerClient = ApiClient(config);
    final caretakerClient = ApiClient(config);
    final travellerAuth = ApiAuthService(
      travellerClient,
      SecureTokenStore(backend: FakeSecureStorage()),
    );
    final caretakerAuth = ApiAuthService(
      caretakerClient,
      SecureTokenStore(backend: FakeSecureStorage()),
    );
    final updates = AlertUpdates();
    final travellerAlerts = ApiAlertService(
      travellerClient,
      config,
      () => 'en',
      AlertUpdates(),
    );
    final caretakerAlerts = ApiAlertService(
      caretakerClient,
      config,
      () => 'en',
      updates,
    );
    addTearDown(travellerClient.dispose);
    addTearDown(caretakerClient.dispose);
    addTearDown(travellerAlerts.dispose);
    addTearDown(caretakerAlerts.dispose);

    final stamp = DateTime.now().microsecondsSinceEpoch;
    final suffix = '$stamp'.substring('$stamp'.length - 8);
    final travellerEmail = 'alerts-traveller-$stamp@example.com';
    final caretakerEmail = 'alerts-caretaker-$stamp@example.com';
    const password = 'calm river bus journey 2026';
    expect(
      await travellerAuth.register(
        role: UserRole.traveller,
        name: 'Live Alert Traveller',
        email: travellerEmail,
        mobile: '98$suffix',
        password: password,
      ),
      isA<RegisterSuccess>(),
    );
    expect(
      await caretakerAuth.register(
        role: UserRole.caretaker,
        name: 'Live Alert Caretaker',
        email: caretakerEmail,
        mobile: '97$suffix',
        password: password,
      ),
      isA<RegisterSuccess>(),
    );
    final travellerSignIn = await travellerAuth.signIn(
      role: UserRole.traveller,
      identifier: travellerEmail,
      password: password,
    );
    final caretakerSignIn = await caretakerAuth.signIn(
      role: UserRole.caretaker,
      identifier: caretakerEmail,
      password: password,
    );
    expect(travellerSignIn, isA<SignInSuccess>());
    expect(caretakerSignIn, isA<SignInSuccess>());
    final traveller = (travellerSignIn as SignInSuccess).account;
    final caretaker = (caretakerSignIn as SignInSuccess).account;

    final travellerLinks = ApiAccountLinkService(travellerClient);
    final caretakerLinks = ApiAccountLinkService(caretakerClient);
    final code = await travellerLinks.createCode(traveller);
    expect(code, isA<LinkCodeCreated>());
    final requested = await caretakerLinks.requestLink(
      caretaker: caretaker,
      code: (code as LinkCodeCreated).code.code,
    );
    expect(requested, isA<LinkRequestSent>());
    final pending = await travellerLinks.pendingForTraveller(traveller.id);
    expect(
      await travellerLinks.approve(
        traveller: traveller,
        linkId: pending.single.id,
      ),
      isA<LinkApproved>(),
    );

    expect(
      await caretakerAlerts.alerts(
        caretakerId: caretaker.id,
        travellerId: traveller.id,
      ),
      isEmpty,
    );
    final realtime = Completer<void>();
    void onUpdate() {
      if (!realtime.isCompleted && updates.revisionFor(traveller.id) > 0) {
        realtime.complete();
      }
    }

    updates.addListener(onUpdate);
    addTearDown(() => updates.removeListener(onUpdate));
    await Future<void>.delayed(const Duration(milliseconds: 500));
    final raised = await travellerAlerts.raise(
      travellerId: traveller.id,
      kind: AlertKind.helpRequested,
      shareContact: true,
    );
    expect(raised.travellerId, traveller.id);
    expect(raised.kind, AlertKind.helpRequested);
    await realtime.future.timeout(const Duration(seconds: 5));

    final visible = await caretakerAlerts.alerts(
      caretakerId: caretaker.id,
      travellerId: traveller.id,
    );
    expect(visible.map((alert) => alert.id), contains(raised.id));
    expect(
      await caretakerAlerts.contactForAlert(alertId: raised.id),
      isA<ContactNumber>(),
    );
    expect(
      await caretakerAlerts.acknowledge(
        caretakerId: caretaker.id,
        alertId: raised.id,
      ),
      isA<AlertAcknowledged>(),
    );
    final acknowledged = await caretakerAlerts.alerts(
      caretakerId: caretaker.id,
      travellerId: traveller.id,
    );
    expect(
      acknowledged.singleWhere((alert) => alert.id == raised.id).isOpen,
      isFalse,
    );
  }, skip: enabled ? false : 'Set SARTHI_RUN_LIVE_ALERT_TESTS=true.');
}
