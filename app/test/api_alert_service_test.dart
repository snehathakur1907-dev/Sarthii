import 'package:flutter_test/flutter_test.dart';
import 'package:sarthi/config/app_config.dart';
import 'package:sarthi/models/caretaker_alert.dart';
import 'package:sarthi/services/account_link_service.dart';
import 'package:sarthi/services/alert_service.dart';
import 'package:sarthi/services/alert_updates.dart';
import 'package:sarthi/services/api_alert_service.dart';
import 'package:sarthi/services/api_client.dart';

typedef _Request = ({String method, String path, Object? value});

class _AlertClient extends ApiClient {
  _AlertClient()
    : super(
        AppConfig(
          apiBaseUrl: 'http://localhost:3000',
          isProduction: false,
          mode: AppMode.development,
        ),
      );

  final requests = <_Request>[];
  final getReplies = <String, Map<String, dynamic>>{};
  final postReplies = <String, Map<String, dynamic>>{};
  ApiFailure? failure;

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, Object>? query,
    bool authenticated = true,
  }) async {
    requests.add((method: 'GET', path: path, value: query));
    if (failure case final error?) throw error;
    return getReplies[path] ?? (throw StateError('Unexpected GET $path'));
  }

  @override
  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, Object?>? body,
    bool authenticated = true,
    String? bearer,
  }) async {
    requests.add((method: 'POST', path: path, value: body));
    if (failure case final error?) throw error;
    return postReplies[path] ?? (throw StateError('Unexpected POST $path'));
  }
}

Map<String, Object?> alert({
  required String id,
  required String type,
  Object? lastStep,
  String? acknowledgedAt,
}) => {
  'id': id,
  'travellerId': '5',
  'journeyId': null,
  'alertType': type,
  'status': 'open',
  'raisedAt': '2026-11-29T10:00:00.000Z',
  'acknowledgedAt': acknowledgedAt,
  'lastStep': lastStep,
};

ApiAlertService _service(_AlertClient client, {String language = 'en'}) =>
    ApiAlertService(
      client,
      AppConfig(
        apiBaseUrl: 'http://localhost:3000',
        isProduction: false,
        mode: AppMode.development,
      ),
      () => language,
      AlertUpdates(),
    );

void main() {
  test(
    'loads and maps all alert types without treating an empty list as an error',
    () async {
      final client = _AlertClient();
      client.getReplies['/api/alerts'] = {
        'items': [
          alert(id: '1', type: 'help_request'),
          alert(id: '2', type: 'lost'),
          alert(id: '3', type: 'delay'),
          alert(id: '4', type: 'missed_stop'),
          alert(id: '5', type: 'cannot_find_destination'),
        ],
        'nextBeforeId': null,
      };

      final alerts = await _service(client)
          .alerts(caretakerId: '9', travellerId: '5');
      expect(alerts.map((item) => item.kind), [
        AlertKind.helpRequested,
        AlertKind.lost,
        AlertKind.runningLate,
        AlertKind.missedStop,
        AlertKind.cannotFind,
      ]);
      expect(client.requests.single.value, {'travellerId': '5', 'limit': 50});

      client.requests.clear();
      client.getReplies['/api/alerts'] = {
        'items': <Object>[],
        'nextBeforeId': null,
      };
      expect(
        await _service(client).alerts(caretakerId: '9', travellerId: '5'),
        isEmpty,
      );
    },
  );

  test('uses the active language for a bilingual journey step', () async {
    final client = _AlertClient();
    client.getReplies['/api/alerts'] = {
      'items': [
        alert(
          id: '6',
          type: 'lost',
          lastStep: {'en': 'Get off here', 'ne': 'यहाँ ओर्लनुहोस्'},
        ),
      ],
      'nextBeforeId': null,
    };
    final alerts = await _service(
      client,
      language: 'ne',
    ).alerts(caretakerId: '9', travellerId: '5');
    expect(alerts.single.lastStep, 'यहाँ ओर्लनुहोस्');
  });

  test(
    'raises each assistance type with idempotency and optional step context',
    () async {
      final expected = {
        AlertKind.helpRequested: 'help_request',
        AlertKind.lost: 'lost',
        AlertKind.runningLate: 'delay',
        AlertKind.missedStop: 'missed_stop',
        AlertKind.cannotFind: 'cannot_find_destination',
      };
      for (final entry in expected.entries) {
        final client = _AlertClient();
        client.postReplies['/api/alerts'] = {
          'alert': alert(id: '7', type: entry.value),
        };
        final raised = await _service(client).raise(
          travellerId: '5',
          kind: entry.key,
          lastStep: entry.key == AlertKind.lost ? 'Current step' : null,
          shareContact: entry.key == AlertKind.helpRequested,
        );
        expect(raised.kind, entry.key);
        final body = client.requests.single.value! as Map<String, Object?>;
        expect(body['alertType'], entry.value);
        expect(body['includeCurrentStep'], entry.key == AlertKind.lost);
        expect(body['shareContact'], entry.key == AlertKind.helpRequested);
        expect(
          body['idempotencyKey'],
          matches(
            RegExp(
              r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
            ),
          ),
        );
      }
    },
  );

  test(
    'acknowledgement and alert-scoped contact preserve honest outcomes',
    () async {
      final client = _AlertClient();
      client.postReplies['/api/alerts/7/acknowledge'] = {
        'duplicate': false,
        'alert': alert(
          id: '7',
          type: 'help_request',
          acknowledgedAt: '2026-11-29T10:01:00.000Z',
        ),
      };
      client.getReplies['/api/alerts/7/contact'] = {
        'contact': {'phoneNumber': '+9779812345699'},
      };
      final alerts = _service(client);
      final acknowledged = await alerts.acknowledge(
        caretakerId: '9',
        alertId: '7',
      );
      expect(acknowledged, isA<AlertAcknowledged>());
      expect(
        await alerts.contactForAlert(alertId: '7'),
        isA<ContactNumber>().having(
          (value) => value.phoneNumber,
          'phone number',
          '+9779812345699',
        ),
      );

      client.postReplies['/api/alerts/7/acknowledge'] = {'duplicate': true};
      expect(
        await alerts.acknowledge(caretakerId: '9', alertId: '7'),
        isA<AlertAlreadyAcknowledged>(),
      );
      client.getReplies['/api/alerts/7/contact'] = {
        'contact': {'phoneNumber': null},
      };
      expect(
        await alerts.contactForAlert(alertId: '7'),
        isA<ContactNoNumber>(),
      );
    },
  );

  test(
    'authorization and network failures are not presented as empty alerts',
    () async {
      final client = _AlertClient()
        ..failure = const ApiFailure(ApiErrorKind.notFound);
      await expectLater(
        _service(client).alerts(caretakerId: '9', travellerId: '5'),
        throwsA(isA<AlertsAccessDeniedException>()),
      );
      client.failure = const ApiFailure(ApiErrorKind.noConnection);
      expect(
        await _service(client).contactForAlert(alertId: '7'),
        isA<ContactUnavailable>(),
      );
      await expectLater(
        _service(client).alerts(caretakerId: '9', travellerId: '5'),
        throwsA(isA<AlertsUnavailableException>()),
      );
      await expectLater(
        _service(client).raise(travellerId: '5', kind: AlertKind.helpRequested),
        throwsA(isA<AlertsUnavailableException>()),
      );
    },
  );
}
