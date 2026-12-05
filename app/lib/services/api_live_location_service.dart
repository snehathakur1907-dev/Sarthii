import 'dart:async';
import 'dart:io';

import 'package:geolocator/geolocator.dart';
import 'package:flutter/widgets.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import '../config/app_config.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/live_location.dart';
import '../models/saved_place.dart';
import 'api_client.dart';
import 'live_location_service.dart';

class ApiLiveLocationService extends LiveLocationService {
  ApiLiveLocationService(this._client, this._config, this._languageCode);
  final ApiClient _client;
  final AppConfig _config;
  final String Function() _languageCode;
  final _locations = StreamController<LiveLocation?>.broadcast();
  io.Socket? _socket;
  Future<io.Socket>? _connectingSocket;
  StreamSubscription<Position>? _positions;
  Future<void>? _trackingStart;
  String? _journeyId;
  String? _watchedTraveller;
  TrackingStatus _status = TrackingStatus.off;

  @override
  TrackingStatus get status => _status;
  @override
  Stream<LiveLocation?> get locations => _locations.stream;

  void _set(TrackingStatus value) {
    if (_status == value) return;
    _status = value;
    notifyListeners();
  }

  Future<io.Socket> _connectedSocket() async {
    final existing = _socket;
    if (existing != null && existing.connected) return existing;
    final connecting = _connectingSocket;
    if (connecting != null) return connecting;
    final connection = _createConnectedSocket();
    _connectingSocket = connection;
    try {
      return await connection;
    } finally {
      if (identical(_connectingSocket, connection)) {
        _connectingSocket = null;
      }
    }
  }

  Future<io.Socket> _createConnectedSocket() async {
    final existing = _socket;
    existing?.dispose();
    final token = await _client.session?.accessTokenForRequest();
    if (token == null) throw StateError('No authenticated session');
    final connected = Completer<void>();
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
      if (!connected.isCompleted) connected.complete();
      final traveller = _watchedTraveller;
      if (traveller != null) _subscribe(socket, traveller);
    });
    socket.onDisconnect((_) => _set(TrackingStatus.disconnected));
    socket.onConnectError((_) {
      if (!connected.isCompleted) {
        connected.completeError(StateError('Realtime connection failed'));
      }
      _set(TrackingStatus.disconnected);
    });
    socket.on('location:update', (value) {
      final location = _parse(value);
      if (location != null) _locations.add(location);
    });
    socket.on('location:revoked', (_) {
      _locations.add(null);
      _set(TrackingStatus.off);
    });
    socket.on('session:expired', (_) => unawaited(_refreshSocket(socket)));
    _socket = socket..connect();
    try {
      await connected.future.timeout(const Duration(seconds: 5));
      return socket;
    } catch (_) {
      if (identical(_socket, socket)) {
        socket.dispose();
        _socket = null;
      }
      rethrow;
    }
  }

  Future<void> _refreshSocket(io.Socket expired) async {
    if (!identical(_socket, expired)) return;
    expired.dispose();
    _socket = null;
    _set(TrackingStatus.disconnected);
    try {
      await _connectedSocket();
    } catch (_) {
      _set(TrackingStatus.disconnected);
    }
  }

  @override
  Future<void> startTracking(String journeyId) {
    if (_journeyId == journeyId) {
      if (_positions != null) return Future.value();
      final pending = _trackingStart;
      if (pending != null) return pending;
    }
    _journeyId = journeyId;
    late final Future<void> pending;
    pending = _beginTracking(journeyId).whenComplete(() {
      if (identical(_trackingStart, pending)) _trackingStart = null;
    });
    _trackingStart = pending;
    return pending;
  }

  Future<void> _beginTracking(String journeyId) async {
    await _positions?.cancel();
    _positions = null;
    if (_journeyId != journeyId) return;
    _set(TrackingStatus.starting);
    if (!await Geolocator.isLocationServiceEnabled()) {
      if (_journeyId == journeyId) _set(TrackingStatus.gpsUnavailable);
      return;
    }
    if (_journeyId != journeyId) return;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (_journeyId != journeyId) return;
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      _set(TrackingStatus.permissionDenied);
      return;
    }
    try {
      await _connectedSocket();
      if (_journeyId != journeyId) return;
      final l10n = lookupAppLocalizations(Locale(_languageCode()));
      final settings = Platform.isAndroid
          ? AndroidSettings(
              accuracy: LocationAccuracy.high,
              distanceFilter: 10,
              intervalDuration: const Duration(seconds: 7),
              foregroundNotificationConfig: ForegroundNotificationConfig(
                notificationTitle: l10n.trackingNotificationTitle,
                notificationText: l10n.trackingNotificationText,
                notificationChannelName: l10n.trackingNotificationChannel,
                enableWakeLock: true,
                setOngoing: true,
              ),
            )
          : const LocationSettings(
              accuracy: LocationAccuracy.high,
              distanceFilter: 10,
            );
      _positions = Geolocator.getPositionStream(locationSettings: settings)
          .listen(
            (position) => _submitPosition(journeyId, position),
            onError: (_) {
              if (_journeyId == journeyId) {
                _set(TrackingStatus.gpsUnavailable);
              }
            },
          );
    } catch (_) {
      if (_journeyId == journeyId) _set(TrackingStatus.disconnected);
    }
  }

  void _submitPosition(String journeyId, Position position) {
    final socket = _socket;
    if (socket == null || !socket.connected) {
      _set(TrackingStatus.disconnected);
      return;
    }
    socket.emitWithAck(
      'location:update',
      {
        'journeyId': journeyId,
        'latitude': position.latitude,
        'longitude': position.longitude,
        'accuracyMetres': position.accuracy,
        'observedAt': position.timestamp.toUtc().toIso8601String(),
      },
      ack: (value) {
        final accepted = value is Map && value['success'] == true;
        if (accepted) {
          final location = _parse(value['location']);
          if (location != null) _locations.add(location);
        }
        _set(accepted ? TrackingStatus.active : TrackingStatus.unavailable);
      },
    );
  }

  @override
  Future<GeoPoint?> currentPosition() async {
    if (!await Geolocator.isLocationServiceEnabled()) return null;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return null;
    }
    try {
      final value = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      return GeoPoint(value.latitude, value.longitude);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> stopTracking() async {
    _journeyId = null;
    _trackingStart = null;
    await _positions?.cancel();
    _positions = null;
    if (_watchedTraveller == null) {
      _socket?.dispose();
      _socket = null;
    }
    _set(TrackingStatus.off);
  }

  @override
  Future<void> watchTraveller(String travellerId) async {
    _watchedTraveller = travellerId;
    _set(TrackingStatus.starting);
    try {
      _subscribe(await _connectedSocket(), travellerId);
    } catch (_) {
      _set(TrackingStatus.disconnected);
    }
  }

  void _subscribe(io.Socket socket, String travellerId) {
    socket.emitWithAck(
      'location:subscribe',
      {'travellerId': travellerId},
      ack: (value) {
        if (value is Map && value['success'] == true) {
          final location = _parse(value['location']);
          _locations.add(location);
          _set(TrackingStatus.active);
        } else {
          _locations.add(null);
          _set(TrackingStatus.off);
        }
      },
    );
  }

  @override
  Future<void> stopWatching() async {
    _watchedTraveller = null;
    _locations.add(null);
    if (_journeyId == null) {
      _socket?.dispose();
      _socket = null;
    }
    _set(TrackingStatus.off);
  }

  @override
  Future<void> updateSimulation(String journeyId, int stepIndex) async {
    try {
      final socket = await _connectedSocket();
      final acknowledged = Completer<bool>();
      socket.emitWithAck(
        'simulation:update',
        {'journeyId': journeyId, 'stepIndex': stepIndex},
        ack: (value) {
          if (!acknowledged.isCompleted) {
            final accepted = value is Map && value['success'] == true;
            if (accepted) {
              final location = _parse(value['location']);
              if (location != null) _locations.add(location);
            }
            acknowledged.complete(accepted);
          }
        },
      );
      final accepted = await acknowledged.future.timeout(
        const Duration(seconds: 3),
        onTimeout: () => false,
      );
      _set(accepted ? TrackingStatus.active : TrackingStatus.unavailable);
    } catch (_) {
      _set(TrackingStatus.disconnected);
    }
  }

  LiveLocation? _parse(Object? value) {
    if (value is! Map || value['journeyId'] is! String) return null;
    final latitude = value['latitude'];
    final longitude = value['longitude'];
    final accuracy = value['accuracyMetres'];
    if (latitude is! num ||
        longitude is! num ||
        accuracy is! num ||
        value['observedAt'] is! String ||
        value['receivedAt'] is! String) {
      return null;
    }
    return LiveLocation(
      journeyId: value['journeyId'] as String,
      latitude: latitude.toDouble(),
      longitude: longitude.toDouble(),
      accuracyMetres: accuracy.toDouble(),
      observedAt: DateTime.parse(value['observedAt'] as String),
      receivedAt: DateTime.parse(value['receivedAt'] as String),
      source: value['source'] == 'simulation'
          ? LocationSource.simulation
          : LocationSource.liveGps,
    );
  }

  @override
  void dispose() {
    _positions?.cancel();
    _socket?.dispose();
    _locations.close();
    super.dispose();
  }
}
