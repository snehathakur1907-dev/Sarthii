import 'package:flutter_test/flutter_test.dart';
import 'package:sarthi/mock/mock_account_link_service.dart';
import 'package:sarthi/mock/mock_alert_service.dart';
import 'package:sarthi/models/caretaker_alert.dart';
import 'package:sarthi/models/linked_caretaker.dart';
import 'package:sarthi/services/assistance.dart';

class _CountingAlerts extends MockAlertService {
  _CountingAlerts({super.links});

  int raises = 0;
  bool? sharedContact;

  @override
  Future<CaretakerAlert> raise({
    required String travellerId,
    required AlertKind kind,
    String? lastStep,
    bool shareContact = false,
  }) {
    raises++;
    sharedContact = shareContact;
    return super.raise(
      travellerId: travellerId,
      kind: kind,
      lastStep: lastStep,
      shareContact: shareContact,
    );
  }
}

class _BrokenAlerts extends MockAlertService {
  @override
  Future<CaretakerAlert> raise({
    required String travellerId,
    required AlertKind kind,
    String? lastStep,
    bool shareContact = false,
  }) => Future.error(Exception('offline'));
}

void main() {
  MockAccountLinkService linked() => MockAccountLinkService.byTraveller(const {
    't1': [LinkedCaretaker(id: 'c1', name: 'Carer')],
  });

  test('sent only to linked caretakers, with the step when given', () async {
    final links = linked();
    final alerts = _CountingAlerts(links: links);
    expect(
      await requestHelp(
        links: links,
        alerts: alerts,
        travellerId: 't1',
        kind: AlertKind.missedStop,
        lastStep: 'Get off at your stop',
      ),
      isA<HelpRequestSent>(),
    );
    final alert = (await alerts.alerts(
      caretakerId: 'c1',
      travellerId: 't1',
    )).single;
    expect(
      (alert.kind, alert.lastStep),
      (AlertKind.missedStop, 'Get off at your stop'),
    );
    expect(alerts.sharedContact, isTrue);
  });

  test('no caretaker (or a removed link) sends nothing', () async {
    final links = linked();
    final alerts = _CountingAlerts(links: links);
    expect(
      await requestHelp(
        links: MockAccountLinkService(),
        alerts: alerts,
        travellerId: 't1',
        kind: AlertKind.lost,
      ),
      isA<HelpRequestNoCaretaker>(),
    );
    links.removeLink('c1', 't1');
    expect(
      await requestHelp(
        links: links,
        alerts: alerts,
        travellerId: 't1',
        kind: AlertKind.lost,
      ),
      isA<HelpRequestNoCaretaker>(),
    );
    // Nothing was stored for anyone to read later.
    expect(alerts.raises, 0);
  });

  test('a failed send is reported as failed', () async {
    expect(
      await requestHelp(
        links: linked(),
        alerts: _BrokenAlerts(),
        travellerId: 't1',
        kind: AlertKind.helpRequested,
      ),
      isA<HelpRequestFailed>(),
    );
  });
}
