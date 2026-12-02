import 'dart:async';
import 'dart:math';

import 'package:socket_io_client/socket_io_client.dart' as io;

import '../config/app_config.dart';
import '../models/caretaker_alert.dart';
import 'account_link_service.dart';
import 'alert_service.dart';
import 'alert_updates.dart';
import 'api_client.dart';

class ApiAlertService implements AlertService {
  ApiAlertService(this._client, this._config, this._languageCode, this.updates);

  final ApiClient _client;
  final AppConfig _config;
  final String Function() _languageCode;
  final AlertUpdates updates;
  final Random _random = Random.secure();
  final Set<String> _subscriptions = {};
  io.Socket? _socket;

  String _key() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    String hex(int value) => value.toRadixString(16).padLeft(2, '0');
    final value = bytes.map(hex).join();
    return '${value.substring(0, 8)}-${value.substring(8, 12)}-'
        '${value.substring(12, 16)}-${value.substring(16, 20)}-'
        '${value.substring(20)}';
  }

  Future<io.Socket> _connectedSocket() async {
    final existing = _socket;
    if (existing != null && existing.connected) return existing;
    existing?.dispose();
    final token = await _client.session?.accessTokenForRequest();
    if (token == null) throw const AlertsUnavailableException();
    final socket = io.io(
      _config.apiBaseUrl,
      io.OptionBuilder()
          .setTransports(['websocket'])
          .setAuth({'token': token})
          .enableForceNew()
          .disableAutoConnect()
          .enableReconnection()
          .setReconnectionAttempts(20)
          .setReconnectionDelay(1000)
          .build(),
    );
    socket.onConnect((_) {
      for (final travellerId in _subscriptions) {
        _subscribe(socket, travellerId);
      }
    });
    socket.on('alert:new', (value) {
      final values = value is List ? value : [value];
      final alert = _parse(values.firstOrNull);
      if (alert == null || !_subscriptions.contains(alert.travellerId)) return;
      updates.changed(alert.travellerId);
      final acknowledgement = values.length > 1 ? values[1] : null;
      if (acknowledgement is Function) acknowledgement({'success': true});
    });
    socket.on('alerts:revoked', (value) {
      if (value is Map && value['travellerId'] is String) {
        final travellerId = value['travellerId'] as String;
        _subscriptions.remove(travellerId);
        updates.changed(travellerId);
      }
    });
    socket.on('session:expired', (_) {
      socket.dispose();
      if (identical(_socket, socket)) _socket = null;
    });
    _socket = socket..connect();
    return socket;
  }

  void _subscribe(io.Socket socket, String travellerId) {
    socket.emitWithAck('alerts:subscribe', {'travellerId': travellerId});
  }

  Future<void> _watch(String travellerId) async {
    _subscriptions.add(travellerId);
    try {
      final socket = await _connectedSocket();
      if (socket.connected) _subscribe(socket, travellerId);
    } catch (_) {
      // REST remains available; reconnect is attempted on the next alert load.
    }
  }

  @override
  Future<List<CaretakerAlert>> alerts({
    required String caretakerId,
    required String travellerId,
  }) async {
    try {
      await _watch(travellerId);
      final all = <CaretakerAlert>[];
      String? beforeId;
      do {
        final result = await _client.get(
          '/api/alerts',
          query: {
            'travellerId': travellerId,
            'limit': 50,
            'beforeId': ?beforeId,
          },
        );
        final items = result['items'];
        if (items is! List) throw const ApiFailure(ApiErrorKind.serviceFailed);
        all.addAll(
          items.map((item) {
            final alert = _parse(item);
            if (alert == null) {
              throw const ApiFailure(ApiErrorKind.serviceFailed);
            }
            return alert;
          }),
        );
        final next = result['nextBeforeId'];
        if (next != null && next is! String) {
          throw const ApiFailure(ApiErrorKind.serviceFailed);
        }
        beforeId = next as String?;
      } while (beforeId != null);
      return List.unmodifiable(all);
    } on ApiFailure catch (failure) {
      if (failure.kind == ApiErrorKind.forbidden ||
          failure.kind == ApiErrorKind.notFound) {
        throw const AlertsAccessDeniedException();
      }
      throw const AlertsUnavailableException();
    }
  }

  @override
  Future<AlertAckResult> acknowledge({
    required String caretakerId,
    required String alertId,
  }) async {
    try {
      final result = await _client.post(
        '/api/alerts/$alertId/acknowledge',
        body: const {},
      );
      if (result['duplicate'] == true) return const AlertAlreadyAcknowledged();
      final alert = _parse(result['alert']);
      return alert == null
          ? const AlertAckUnavailable()
          : AlertAcknowledged(alert);
    } on ApiFailure catch (failure) {
      if (failure.code == 'ALERT_NOT_FOUND') return const AlertNotFound();
      if (failure.kind == ApiErrorKind.forbidden) return const AlertAckDenied();
      return const AlertAckUnavailable();
    }
  }

  @override
  Future<ContactResult> contactForAlert({required String alertId}) async {
    try {
      final result = await _client.get('/api/alerts/$alertId/contact');
      final contact = result['contact'];
      if (contact is! Map || contact['phoneNumber'] is! String) {
        return const ContactNoNumber();
      }
      return ContactNumber(contact['phoneNumber'] as String);
    } on ApiFailure catch (failure) {
      if (failure.code != 'ALERT_CONTACT_NOT_AVAILABLE' &&
          failure.kind != ApiErrorKind.notFound &&
          failure.kind != ApiErrorKind.forbidden) {
        return const ContactUnavailable();
      }
      return const ContactNoNumber();
    }
  }

  @override
  Future<CaretakerAlert> raise({
    required String travellerId,
    required AlertKind kind,
    String? lastStep,
    bool shareContact = false,
  }) async {
    try {
      final result = await _client.post(
        '/api/alerts',
        body: {
          'alertType': _apiKind(kind),
          'includeCurrentStep': lastStep != null,
          'shareContact': shareContact,
          'idempotencyKey': _key(),
        },
      );
      final alert = _parse(result['alert']);
      if (alert == null) throw const ApiFailure(ApiErrorKind.serviceFailed);
      return alert;
    } on ApiFailure {
      throw const AlertsUnavailableException();
    }
  }

  String _apiKind(AlertKind kind) => switch (kind) {
    AlertKind.helpRequested => 'help_request',
    AlertKind.runningLate => 'delay',
    AlertKind.lost => 'lost',
    AlertKind.missedStop => 'missed_stop',
    AlertKind.cannotFind => 'cannot_find_destination',
  };

  CaretakerAlert? _parse(Object? value) {
    if (value is! Map ||
        value['id'] is! String ||
        value['travellerId'] is! String ||
        value['alertType'] is! String ||
        value['raisedAt'] is! String) {
      return null;
    }
    final kind = switch (value['alertType']) {
      'help_request' => AlertKind.helpRequested,
      'delay' => AlertKind.runningLate,
      'lost' => AlertKind.lost,
      'missed_stop' => AlertKind.missedStop,
      'cannot_find_destination' => AlertKind.cannotFind,
      _ => null,
    };
    final raisedAt = DateTime.tryParse(value['raisedAt'] as String);
    if (kind == null || raisedAt == null) return null;
    final rawStep = value['lastStep'];
    String? lastStep;
    if (rawStep != null) {
      if (rawStep is! Map) return null;
      final field = _languageCode() == 'ne' ? 'ne' : 'en';
      if (rawStep[field] is! String) return null;
      lastStep = rawStep[field] as String;
    }
    final rawAcknowledged = value['acknowledgedAt'];
    final acknowledgedAt = rawAcknowledged is String
        ? DateTime.tryParse(rawAcknowledged)
        : null;
    return CaretakerAlert(
      id: value['id'] as String,
      travellerId: value['travellerId'] as String,
      kind: kind,
      raisedAt: raisedAt,
      lastStep: lastStep,
      acknowledgedAt: acknowledgedAt,
    );
  }

  void dispose() {
    _socket?.dispose();
    _socket = null;
  }
}
