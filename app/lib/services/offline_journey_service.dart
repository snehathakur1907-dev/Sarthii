import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../models/saved_place.dart';
import '../models/travel_route.dart';
import 'api_failure.dart';
import 'journey_lifecycle_service.dart';

enum JourneySyncStatus {
  online,
  offline,
  syncing,
  failed,
  conflict,
  sessionExpired,
}

abstract interface class NetworkMonitor {
  bool get online;
  Stream<bool> get changes;
  Future<void> initialize();
}

class DeviceNetworkMonitor implements NetworkMonitor {
  DeviceNetworkMonitor([Connectivity? connectivity])
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;
  final _changes = StreamController<bool>.broadcast();
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  bool _online = true;

  @override
  bool get online => _online;

  @override
  Stream<bool> get changes => _changes.stream;

  @override
  Future<void> initialize() async {
    _set(await _connectivity.checkConnectivity());
    _subscription ??= _connectivity.onConnectivityChanged.listen(_set);
  }

  void _set(List<ConnectivityResult> results) {
    final value = results.any((result) => result != ConnectivityResult.none);
    if (value == _online) return;
    _online = value;
    _changes.add(value);
  }

  Future<void> dispose() async {
    await _subscription?.cancel();
    await _changes.close();
  }
}

abstract interface class OfflineJourneyStore {
  Future<Map<String, dynamic>?> read(String accountId);
  Future<void> write(String accountId, Map<String, dynamic> value);
  Future<void> clear(String accountId);
}

/// App-private SQLite storage. Each row belongs to exactly one authenticated
/// account; no token, contact number or GPS coordinate is stored here.
class SqliteOfflineJourneyStore implements OfflineJourneyStore {
  Database? _database;

  Future<Database> _open() async {
    final existing = _database;
    if (existing != null) return existing;
    final root = await getDatabasesPath();
    return _database = await openDatabase(
      '$root/sarthi_offline.db',
      version: 1,
      onCreate: (database, _) => database.execute('''
        CREATE TABLE journey_cache (
          account_id TEXT PRIMARY KEY NOT NULL,
          payload TEXT NOT NULL,
          updated_at TEXT NOT NULL
        )
      '''),
    );
  }

  @override
  Future<Map<String, dynamic>?> read(String accountId) async {
    final rows = await (await _open()).query(
      'journey_cache',
      columns: const ['payload'],
      where: 'account_id = ?',
      whereArgs: [accountId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    try {
      final decoded = jsonDecode(rows.single['payload']! as String);
      return decoded is Map<String, dynamic> ? decoded : null;
    } on FormatException {
      await clear(accountId);
      return null;
    }
  }

  @override
  Future<void> write(String accountId, Map<String, dynamic> value) async {
    await (await _open()).insert('journey_cache', {
      'account_id': accountId,
      'payload': jsonEncode(value),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> clear(String accountId) async {
    await (await _open()).delete(
      'journey_cache',
      where: 'account_id = ?',
      whereArgs: [accountId],
    );
  }
}

/// Adds durable, ordered offline writes to the existing journey API.
///
/// The API's idempotency keys remain attached to events until the server
/// accepts them, so an interrupted retry cannot advance a journey twice.
class OfflineJourneyService extends ChangeNotifier
    implements JourneyLifecycleService {
  OfflineJourneyService(
    this._remote,
    this._store,
    this._accountId, {
    NetworkMonitor? network,
  }) : _network = network ?? DeviceNetworkMonitor() {
    unawaited(_initialize());
  }

  final JourneyLifecycleService _remote;
  final OfflineJourneyStore _store;
  final String? Function() _accountId;
  final NetworkMonitor _network;
  StreamSubscription<bool>? _networkSubscription;
  JourneySyncStatus _status = JourneySyncStatus.online;
  Future<void>? _synchronizing;
  String? _lastAccountId;
  String? _serverJourneyId;
  bool _hasStoredJourney = false;
  bool _disposed = false;

  JourneySyncStatus get status => _status;
  String? get serverJourneyId => _serverJourneyId;
  bool get canStartJourney => !_hasStoredJourney;

  Future<void> _initialize() async {
    await _network.initialize();
    if (_disposed) return;
    _status = _network.online
        ? JourneySyncStatus.online
        : JourneySyncStatus.offline;
    notifyListeners();
    _networkSubscription = _network.changes.listen((online) {
      if (!online) {
        _setStatus(JourneySyncStatus.offline);
      } else {
        unawaited(synchronize());
      }
    });
  }

  void _setStatus(JourneySyncStatus value) {
    if (_status == value || _disposed) return;
    _status = value;
    notifyListeners();
  }

  String _account() {
    final id = _accountId();
    if (id == null) throw const ApiFailure(ApiErrorKind.unauthorized);
    _lastAccountId = id;
    return id;
  }

  @override
  Future<RestoredJourney> start({
    required JourneyPlan plan,
    required bool sharing,
    required String idempotencyKey,
  }) async {
    final account = _account();
    if (await _store.read(account) != null) {
      _hasStoredJourney = true;
      await synchronize();
      // A dismissed journey may still contain unsent events. Never overwrite
      // that ordered queue with a new trip; surface a conflict until it is
      // accepted or the account is deliberately cleared on sign-out.
      final previous = await _store.read(account);
      if (previous != null && _replaceableTerminal(previous)) {
        await _store.clear(account);
        _serverJourneyId = null;
        _hasStoredJourney = false;
      } else if (previous != null) {
        // A rejected local start may already have been replaced with the
        // authoritative active server journey by _synchronize. Keep the
        // online state so JourneyState can restore that journey immediately.
        if (previous['startKey'] != null || previous['serverId'] == null) {
          _setStatus(JourneySyncStatus.conflict);
        }
        throw const ApiFailure(ApiErrorKind.conflict);
      }
    }
    final localId = 'offline-$idempotencyKey';
    final journey = RestoredJourney(
      id: localId,
      plan: plan,
      currentStep: 0,
      status: JourneyLifecycleStatus.active,
      sharing: sharing,
      startedAt: DateTime.now(),
    );
    await _store.write(account, {
      'version': 1,
      'localId': localId,
      'serverId': null,
      'startKey': idempotencyKey,
      'dismissed': false,
      'journey': _encodeJourney(journey),
      'operations': <Object?>[],
    });
    _hasStoredJourney = true;
    await synchronize();
    final saved = await _store.read(account);
    if (saved != null && saved['startKey'] != idempotencyKey) {
      // The attempted start was rejected and synchronization restored the
      // pre-existing server journey. Do not represent that journey using the
      // newly selected route; JourneyState will reload the restored snapshot.
      throw const ApiFailure(ApiErrorKind.conflict);
    }
    final id = saved?['serverId'] as String? ?? localId;
    _serverJourneyId = saved?['serverId'] as String?;
    return RestoredJourney(
      id: id,
      plan: journey.plan,
      currentStep: journey.currentStep,
      status: journey.status,
      sharing: journey.sharing,
      startedAt: journey.startedAt,
    );
  }

  bool _replaceableTerminal(Map<String, dynamic> data) {
    final operations = data['operations'];
    if (operations is! List || operations.isNotEmpty) return false;
    try {
      final journey = _decodeJourney(
        data['journey'],
        data['serverId'] as String? ?? data['localId'] as String?,
      );
      return journey.status == JourneyLifecycleStatus.completed ||
          journey.status == JourneyLifecycleStatus.ended;
    } on Object {
      return false;
    }
  }

  @override
  Future<RestoredJourney?> restoreCurrent() async {
    final account = _account();
    var cached = await _store.read(account);
    _hasStoredJourney = cached != null;
    if (cached == null) {
      if (!_network.online) {
        _setStatus(JourneySyncStatus.offline);
        return null;
      }
      try {
        final remote = await _remote.restoreCurrent();
        if (remote == null) {
          _hasStoredJourney = false;
          return null;
        }
        cached = {
          'version': 1,
          'localId': remote.id,
          'serverId': remote.id,
          'startKey': null,
          'dismissed': false,
          'journey': _encodeJourney(remote),
          'operations': <Object?>[],
        };
        await _store.write(account, cached);
        _hasStoredJourney = true;
      } on ApiFailure catch (failure) {
        _handleFailure(failure);
        return null;
      }
    } else {
      await synchronize();
      cached = await _store.read(account) ?? cached;
    }
    if (cached['dismissed'] == true) return null;
    _serverJourneyId = cached['serverId'] as String?;
    return _decodeJourney(
      cached['journey'],
      _serverJourneyId ?? cached['localId'] as String?,
    );
  }

  @override
  Future<void> recordEvent({
    required String journeyId,
    required String eventType,
    int? stepIndex,
    required String idempotencyKey,
  }) async {
    final account = _account();
    final data = await _requiredCache(account, journeyId);
    final journey = _decodeJourney(data['journey'], data['localId'] as String);
    final updated = _applyEvent(journey, eventType, stepIndex);
    data['journey'] = _encodeJourney(updated);
    final operations = (data['operations'] as List).cast<Object?>();
    operations.add({
      'kind': 'event',
      'eventType': eventType,
      'stepIndex': stepIndex,
      'idempotencyKey': idempotencyKey,
    });
    data['operations'] = operations;
    await _store.write(account, data);
    await synchronize();
  }

  @override
  Future<void> setSharing(String journeyId, bool enabled) async {
    final account = _account();
    final data = await _requiredCache(account, journeyId);
    final journey = _decodeJourney(data['journey'], data['localId'] as String);
    data['journey'] = _encodeJourney(
      RestoredJourney(
        id: journey.id,
        plan: journey.plan,
        currentStep: journey.currentStep,
        status: journey.status,
        sharing: enabled,
        startedAt: journey.startedAt,
      ),
    );
    final operations = (data['operations'] as List).cast<Object?>();
    operations.add({'kind': 'sharing', 'enabled': enabled});
    data['operations'] = operations;
    await _store.write(account, data);
    await synchronize();
  }

  Future<Map<String, dynamic>> _requiredCache(
    String account,
    String journeyId,
  ) async {
    final data = await _store.read(account);
    if (data == null ||
        (data['localId'] != journeyId && data['serverId'] != journeyId)) {
      throw const ApiFailure(ApiErrorKind.conflict);
    }
    return data;
  }

  Future<void> synchronize() => _synchronizing ??= _synchronize().whenComplete(
    () => _synchronizing = null,
  );

  Future<void> _synchronize() async {
    if (!_network.online) {
      _setStatus(JourneySyncStatus.offline);
      return;
    }
    final account = _accountId();
    if (account == null) return;
    _lastAccountId = account;
    final stored = await _store.read(account);
    if (stored == null) {
      _hasStoredJourney = false;
      _setStatus(JourneySyncStatus.online);
      return;
    }
    var data = stored;
    _setStatus(JourneySyncStatus.syncing);
    try {
      var serverId = data['serverId'] as String?;
      if (serverId == null) {
        final local = _decodeJourney(
          data['journey'],
          data['localId'] as String,
        );
        final started = await _remote.start(
          plan: local.plan,
          sharing: local.sharing,
          idempotencyKey: data['startKey'] as String,
        );
        serverId = started.id;
        _serverJourneyId = serverId;
        data['serverId'] = serverId;
        await _store.write(account, data);
      }
      while ((data['operations'] as List).isNotEmpty) {
        final operations = (data['operations'] as List).cast<Object?>();
        final operation = (operations.first as Map).cast<String, dynamic>();
        if (operation['kind'] == 'event') {
          await _remote.recordEvent(
            journeyId: serverId,
            eventType: operation['eventType'] as String,
            stepIndex: operation['stepIndex'] as int?,
            idempotencyKey: operation['idempotencyKey'] as String,
          );
        } else if (operation['kind'] == 'sharing') {
          await _remote.setSharing(serverId, operation['enabled'] as bool);
        } else {
          throw const ApiFailure(ApiErrorKind.serviceFailed);
        }
        operations.removeAt(0);
        data['operations'] = operations;
        await _store.write(account, data);
        data = await _store.read(account) ?? data;
      }
      if (data['dismissed'] == true) {
        await _store.clear(account);
        _serverJourneyId = null;
        _hasStoredJourney = false;
      }
      _setStatus(JourneySyncStatus.online);
    } on ApiFailure catch (failure) {
      if (failure.kind == ApiErrorKind.conflict &&
          data['serverId'] == null &&
          (data['operations'] as List).isEmpty &&
          await _restoreAuthoritativeJourney(account)) {
        return;
      }
      _handleFailure(failure);
    } on FormatException {
      _setStatus(JourneySyncStatus.failed);
    }
  }

  Future<bool> _restoreAuthoritativeJourney(String account) async {
    try {
      final remote = await _remote.restoreCurrent();
      if (remote == null) return false;
      await _store.write(account, {
        'version': 1,
        'localId': remote.id,
        'serverId': remote.id,
        'startKey': null,
        'dismissed': false,
        'journey': _encodeJourney(remote),
        'operations': <Object?>[],
      });
      _serverJourneyId = remote.id;
      _hasStoredJourney = true;
      _setStatus(JourneySyncStatus.online);
      return true;
    } on Object {
      return false;
    }
  }

  void _handleFailure(ApiFailure failure) {
    _setStatus(switch (failure.kind) {
      ApiErrorKind.noConnection ||
      ApiErrorKind.timeout => JourneySyncStatus.offline,
      ApiErrorKind.unauthorized => JourneySyncStatus.sessionExpired,
      ApiErrorKind.conflict ||
      ApiErrorKind.invalidInput => JourneySyncStatus.conflict,
      _ => JourneySyncStatus.failed,
    });
  }

  Future<void> clearAccount([String? accountId]) async {
    final id = accountId ?? _lastAccountId;
    if (id != null) await _store.clear(id);
    _serverJourneyId = null;
    _hasStoredJourney = false;
    _setStatus(
      _network.online ? JourneySyncStatus.online : JourneySyncStatus.offline,
    );
  }

  Future<void> dismissCurrent() async {
    final account = _accountId() ?? _lastAccountId;
    if (account == null) return;
    final data = await _store.read(account);
    if (data == null) return;
    data['dismissed'] = true;
    await _store.write(account, data);
    await synchronize();
  }

  RestoredJourney _applyEvent(
    RestoredJourney journey,
    String eventType,
    int? stepIndex,
  ) {
    final status = switch (eventType) {
      'paused' => JourneyLifecycleStatus.paused,
      'delay_reported' => JourneyLifecycleStatus.delayed,
      'resumed' || 'step_completed' => JourneyLifecycleStatus.active,
      'arrived' => JourneyLifecycleStatus.completed,
      'ended' => JourneyLifecycleStatus.ended,
      _ => throw const ApiFailure(ApiErrorKind.invalidInput),
    };
    return RestoredJourney(
      id: journey.id,
      plan: journey.plan,
      currentStep: eventType == 'step_completed'
          ? (stepIndex ?? journey.currentStep) + 1
          : journey.currentStep,
      status: status,
      sharing: journey.sharing,
      startedAt: journey.startedAt,
    );
  }

  static Map<String, Object?> _encodeJourney(RestoredJourney journey) => {
    'currentStep': journey.currentStep,
    'status': journey.status.name,
    'sharing': journey.sharing,
    'startedAt': journey.startedAt.toUtc().toIso8601String(),
    'destinationName': journey.plan.destinationName,
    'place': {
      'id': journey.plan.place.id,
      'kind': journey.plan.place.kind.name,
      'name': journey.plan.place.name,
    },
    'route': {
      'id': journey.plan.route.id,
      'placeId': journey.plan.route.placeId,
      'kind': journey.plan.route.kind.name,
      'durationMinutes': journey.plan.route.durationMinutes,
      'busCount': journey.plan.route.busCount,
      'transferCount': journey.plan.route.transferCount,
      'walkMinutes': journey.plan.route.walkMinutes,
      'steps': [
        for (final step in journey.plan.route.steps)
          {'kind': step.kind.name, 'instruction': step.instruction},
      ],
    },
  };

  static RestoredJourney _decodeJourney(Object? value, String? id) {
    if (value is! Map || id == null) throw const FormatException();
    final place = value['place'];
    final route = value['route'];
    if (place is! Map || route is! Map || route['steps'] is! List) {
      throw const FormatException();
    }
    T named<T extends Enum>(List<T> values, Object? name) => values.firstWhere(
      (item) => item.name == name,
      orElse: () => throw const FormatException(),
    );
    final steps = <JourneyStep>[
      for (final raw in route['steps'] as List)
        if (raw case {
          'kind': final String kind,
          'instruction': final String text,
        })
          JourneyStep(kind: named(StepKind.values, kind), instruction: text)
        else
          throw const FormatException(),
    ];
    final startedAt = DateTime.tryParse(value['startedAt'] as String? ?? '');
    if (value['currentStep'] is! int ||
        value['sharing'] is! bool ||
        value['destinationName'] is! String ||
        place['id'] is! String ||
        route['id'] is! String ||
        route['placeId'] is! String ||
        startedAt == null) {
      throw const FormatException();
    }
    final savedPlace = SavedPlace(
      id: place['id'] as String,
      kind: named(PlaceKind.values, place['kind']),
      name: place['name'] as String?,
    );
    return RestoredJourney(
      id: id,
      plan: JourneyPlan(
        place: savedPlace,
        route: TravelRoute(
          id: route['id'] as String,
          placeId: route['placeId'] as String,
          kind: named(RouteKind.values, route['kind']),
          steps: steps,
          durationMinutes: route['durationMinutes'] as int?,
          busCount: route['busCount'] as int?,
          transferCount: route['transferCount'] as int?,
          walkMinutes: route['walkMinutes'] as int?,
        ),
        destinationName: value['destinationName'] as String,
      ),
      currentStep: value['currentStep'] as int,
      status: named(JourneyLifecycleStatus.values, value['status']),
      sharing: value['sharing'] as bool,
      startedAt: startedAt,
    );
  }

  @override
  void dispose() {
    _disposed = true;
    _networkSubscription?.cancel();
    if (_network case final DeviceNetworkMonitor device) {
      unawaited(device.dispose());
    }
    super.dispose();
  }
}
