import 'dart:async';

import 'package:socket_io_client/socket_io_client.dart' as io;

import '../config/app_config.dart';
import 'api_client.dart';

abstract interface class RealtimeSyncService {
  Stream<String> get destinationChanges;
  Stream<JourneyRealtimeUpdate> get journeyChanges;
  Stream<bool> get connectionChanges;
  bool get connected;

  Future<void> watchDestinations(String travellerId);
  Future<void> stopWatchingDestinations(String travellerId);
  Future<void> watchJourney(String travellerId);
  Future<void> stopWatchingJourney(String travellerId);
  Future<void> reset();
}

class JourneyRealtimeUpdate {
  const JourneyRealtimeUpdate({required this.travellerId, this.journeyId});

  final String travellerId;
  final String? journeyId;
}

class LocalRealtimeSyncService implements RealtimeSyncService {
  const LocalRealtimeSyncService();

  @override
  Stream<String> get destinationChanges => const Stream.empty();
  @override
  Stream<JourneyRealtimeUpdate> get journeyChanges => const Stream.empty();
  @override
  Stream<bool> get connectionChanges => const Stream.empty();
  @override
  bool get connected => true;
  @override
  Future<void> watchDestinations(String travellerId) async {}
  @override
  Future<void> stopWatchingDestinations(String travellerId) async {}
  @override
  Future<void> watchJourney(String travellerId) async {}
  @override
  Future<void> stopWatchingJourney(String travellerId) async {}
  @override
  Future<void> reset() async {}
}

class ApiRealtimeSyncService implements RealtimeSyncService {
  ApiRealtimeSyncService(this._client, this._config);

  final ApiClient _client;
  final AppConfig _config;
  final _destinationChanges = StreamController<String>.broadcast();
  final _journeyChanges = StreamController<JourneyRealtimeUpdate>.broadcast();
  final _connectionChanges = StreamController<bool>.broadcast();
  final _destinationTravellers = <String>{};
  final _journeyTravellers = <String>{};
  io.Socket? _socket;
  Timer? _reconnectTimer;
  bool _connected = false;

  @override
  Stream<String> get destinationChanges => _destinationChanges.stream;
  @override
  Stream<JourneyRealtimeUpdate> get journeyChanges => _journeyChanges.stream;
  @override
  Stream<bool> get connectionChanges => _connectionChanges.stream;
  @override
  bool get connected => _connected;

  void _setConnected(bool value) {
    if (_connected == value) return;
    _connected = value;
    _connectionChanges.add(value);
  }

  Future<io.Socket> _connectedSocket() async {
    final existing = _socket;
    if (existing != null) {
      if (!existing.connected) existing.connect();
      return existing;
    }
    final token = await _client.session?.accessTokenForRequest();
    if (token == null) throw StateError('No authenticated session');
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
      _reconnectTimer?.cancel();
      _reconnectTimer = null;
      _setConnected(true);
      for (final travellerId in _destinationTravellers) {
        _subscribe(
          socket,
          'destinations',
          travellerId,
          _destinationChanges,
          (id) => id,
        );
      }
      for (final travellerId in _journeyTravellers) {
        _subscribe(
          socket,
          'journey',
          travellerId,
          _journeyChanges,
          (id) => JourneyRealtimeUpdate(travellerId: id),
        );
      }
    });
    socket.on('destinations:changed', (value) {
      final travellerId = _travellerId(value);
      if (travellerId != null) _destinationChanges.add(travellerId);
    });
    socket.on('journey:changed', (value) {
      final travellerId = _travellerId(value);
      if (travellerId != null) {
        _journeyChanges.add(
          JourneyRealtimeUpdate(
            travellerId: travellerId,
            journeyId: value is Map && value['journeyId'] is String
                ? value['journeyId'] as String
                : null,
          ),
        );
      }
    });
    socket.on('destinations:revoked', (value) {
      final travellerId = _travellerId(value);
      if (travellerId != null) _destinationTravellers.remove(travellerId);
    });
    socket.on('journey:revoked', (value) {
      final travellerId = _travellerId(value);
      if (travellerId != null) _journeyTravellers.remove(travellerId);
    });
    socket.on('session:expired', (_) => unawaited(_refreshSocket(socket)));
    socket.onDisconnect((_) => _setConnected(false));
    socket.onConnectError((_) => _setConnected(false));
    socket.onReconnectFailed((_) {
      _setConnected(false);
      if (identical(_socket, socket)) {
        socket.dispose();
        _socket = null;
        _scheduleReconnect();
      }
    });
    _socket = socket..connect();
    return socket;
  }

  String? _travellerId(Object? value) =>
      value is Map && value['travellerId'] is String
      ? value['travellerId'] as String
      : null;

  void _scheduleReconnect() {
    if (_reconnectTimer != null ||
        (_destinationTravellers.isEmpty && _journeyTravellers.isEmpty)) {
      return;
    }
    _reconnectTimer = Timer(const Duration(seconds: 5), () async {
      _reconnectTimer = null;
      try {
        await _connectedSocket();
      } catch (_) {
        _scheduleReconnect();
      }
    });
  }

  void _subscribe<T>(
    io.Socket socket,
    String channel,
    String travellerId,
    StreamController<T> refreshes,
    T Function(String travellerId) refreshValue,
  ) {
    socket.emitWithAck(
      '$channel:subscribe',
      {'travellerId': travellerId},
      ack: (value) {
        if (value is Map && value['success'] == true) {
          // REST remains authoritative. Refresh after every initial or
          // reconnected subscription so missed changes are reconciled.
          refreshes.add(refreshValue(travellerId));
        }
      },
    );
  }

  Future<void> _refreshSocket(io.Socket expired) async {
    if (!identical(_socket, expired)) return;
    expired.dispose();
    _socket = null;
    _setConnected(false);
    try {
      await _connectedSocket();
    } catch (_) {}
  }

  @override
  Future<void> watchDestinations(String travellerId) async {
    _destinationTravellers.add(travellerId);
    try {
      final socket = await _connectedSocket();
      if (socket.connected) {
        _subscribe(
          socket,
          'destinations',
          travellerId,
          _destinationChanges,
          (id) => id,
        );
      }
    } catch (_) {}
  }

  @override
  Future<void> stopWatchingDestinations(String travellerId) async {
    _destinationTravellers.remove(travellerId);
  }

  @override
  Future<void> watchJourney(String travellerId) async {
    _journeyTravellers.add(travellerId);
    try {
      final socket = await _connectedSocket();
      if (socket.connected) {
        _subscribe(
          socket,
          'journey',
          travellerId,
          _journeyChanges,
          (id) => JourneyRealtimeUpdate(travellerId: id),
        );
      }
    } catch (_) {}
  }

  @override
  Future<void> stopWatchingJourney(String travellerId) async {
    _journeyTravellers.remove(travellerId);
  }

  @override
  Future<void> reset() async {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _destinationTravellers.clear();
    _journeyTravellers.clear();
    _socket?.dispose();
    _socket = null;
    _setConnected(false);
  }

  void dispose() {
    reset();
    _destinationChanges.close();
    _journeyChanges.close();
    _connectionChanges.close();
  }
}
