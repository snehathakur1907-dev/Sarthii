import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../models/journey_snapshot.dart';
import '../models/travel_route.dart';
import '../models/trip_record.dart';
import '../models/user_role.dart';
import '../services/journey_reporter.dart';
import '../services/journey_lifecycle_service.dart';
import '../services/offline_journey_service.dart';
import 'session_state.dart';

/// What happens after the traveller confirms ending a trip.
enum EndTripNext {
  /// Show "Trip ended" (End trip, Back from the first step).
  ended,

  /// Go to route choice for the same place (P01 "Choose another route").
  chooseRoute,

  /// Sign out (signing out during a trip).
  signOut,
}

/// Where the journey on this phone stands (3G.3).
enum JourneyPhase {
  active,
  paused,

  /// The traveller said the bus is late (P01).
  delayed,

  /// The traveller chose to keep waiting for it (P02).
  waiting,
  arrived,
  ended;

  bool get isOver => this == arrived || this == ended;
}

/// The journey in progress on this phone.
///
/// Every change comes from a tap: the traveller confirms the step shown
/// ([advance] ignores a second tap on the same step), pauses, resumes, says
/// the bus is late, ends or arrives. Nothing moves on a timer or by
/// location. For a real journey each change is reported through
/// [JourneyLifecycleService] persists backend-connected journeys and restores
/// one after sign-in. Prototype journeys use [JourneyReporter] and stay in
/// memory. Practice journeys report nothing.
class JourneyState extends ChangeNotifier {
  JourneyState(
    this._session, {
    this.reporter,
    this.lifecycle,
    DateTime Function()? clock,
    this.sharingDefault,
    this.simulationProgress,
  }) : _clock = clock ?? DateTime.now {
    _session.authChanges.addListener(_onAccountChange);
    if (lifecycle case final OfflineJourneyService service) {
      service.addListener(_offlineChanged);
    }
  }

  final SessionState _session;

  /// Where real journey events go; none in some tests.
  final JourneyReporter? reporter;
  final JourneyLifecycleService? lifecycle;
  final DateTime Function() _clock;

  /// The traveller's saved choice for new journeys (3H.3); on when unset.
  final bool Function(String travellerId)? sharingDefault;

  /// Sends the server-selected waypoint for simulation journeys. This is
  /// deliberately separate from real GPS collection.
  final Future<void> Function(String journeyId, int stepIndex)?
  simulationProgress;

  JourneyPlan? _plan;
  String? _travellerId;
  String? _journeyId;
  String? _backendJourneyId;
  DateTime? _startedAt;
  int _step = 0;
  JourneyPhase _phase = JourneyPhase.active;
  bool _sharing = true;
  bool _sharingWasOff = false;
  bool _recorded = false;
  bool _arrivalShared = false;
  int _count = 0;
  Future<void> _pending = Future<void>.value();
  Object? _syncError;
  bool _restoring = false;
  bool _disposed = false;

  JourneyPlan? get plan => _plan;
  int get step => _step;
  JourneyPhase get phase => _phase;

  /// Whether this journey's updates are shared with linked caretakers. It
  /// starts as the traveller's Settings choice (on unless turned off, FD40,
  /// FD43); the traveller can turn it off for this journey without ending
  /// it or unlinking.
  bool get sharing => _sharing;

  bool get arrived => _phase == JourneyPhase.arrived;

  /// True only after the journey service confirmed the shared arrival
  /// update; the arrival screen mentions caretakers only then.
  bool get arrivalShared => _arrivalShared;

  /// A journey is on screen (including its ended or arrived result).
  bool get isActive => _plan != null;

  /// A journey that has not ended or arrived yet; another cannot start.
  bool get inProgress => _plan != null && !_phase.isOver;
  String? get backendJourneyId => _backendJourneyId;
  JourneySyncStatus get syncStatus => lifecycle is OfflineJourneyService
      ? (lifecycle! as OfflineJourneyService).status
      : JourneySyncStatus.online;

  Future<void> retrySynchronization() async {
    if (lifecycle case final OfflineJourneyService service) {
      await service.synchronize();
      final travellerId = _session.account?.id;
      if (travellerId != null && service.status == JourneySyncStatus.online) {
        await _restore(travellerId);
      }
    }
  }

  bool get _reports => _plan != null && !_plan!.isPractice;

  void _onAccountChange() {
    final account = _session.account;
    if (account == null) {
      if (lifecycle case final OfflineJourneyService service) {
        unawaited(service.clearAccount(_travellerId));
      }
      if (lifecycle == null && inProgress) endJourney();
      finish();
      return;
    }
    if (lifecycle != null && account.role == UserRole.traveller) {
      _restore(account.id);
    }
  }

  void _offlineChanged() {
    if (lifecycle case final OfflineJourneyService service) {
      final serverId = service.serverJourneyId;
      if (serverId != null && _backendJourneyId != serverId) {
        _backendJourneyId = serverId;
        _journeyId = serverId;
      }
    }
    if (syncStatus == JourneySyncStatus.online &&
        _phase == JourneyPhase.arrived &&
        _sharing) {
      _arrivalShared = true;
    }
    if (syncStatus == JourneySyncStatus.online &&
        _plan?.navigationMode == JourneyNavigationMode.simulation &&
        _sharing &&
        _backendJourneyId != null &&
        inProgress) {
      unawaited(simulationProgress?.call(_backendJourneyId!, _step));
    }
    if (!_disposed) notifyListeners();
  }

  Future<void> _restore(String travellerId) async {
    _restoring = true;
    try {
      final restored = await lifecycle!.restoreCurrent();
      if (_disposed ||
          _session.account?.id != travellerId ||
          restored == null) {
        return;
      }
      _plan = restored.plan;
      _travellerId = travellerId;
      _journeyId = restored.id;
      _backendJourneyId = restored.id;
      _startedAt = restored.startedAt;
      _step = restored.currentStep;
      _phase = switch (restored.status) {
        JourneyLifecycleStatus.active => JourneyPhase.active,
        JourneyLifecycleStatus.paused => JourneyPhase.paused,
        JourneyLifecycleStatus.delayed => JourneyPhase.delayed,
        JourneyLifecycleStatus.completed => JourneyPhase.arrived,
        JourneyLifecycleStatus.ended => JourneyPhase.ended,
      };
      _sharing = restored.sharing;
      _sharingWasOff = !restored.sharing;
      _recorded =
          restored.status == JourneyLifecycleStatus.completed ||
          restored.status == JourneyLifecycleStatus.ended;
      notifyListeners();
    } on Exception catch (error) {
      _syncError = error;
    } finally {
      _restoring = false;
    }
  }

  bool get _usesLifecycle => lifecycle != null && _reports;

  String _idempotencyKey() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    String hex(int value) => value.toRadixString(16).padLeft(2, '0');
    final value = bytes.map(hex).join();
    return '${value.substring(0, 8)}-${value.substring(8, 12)}-'
        '${value.substring(12, 16)}-${value.substring(16, 20)}-'
        '${value.substring(20)}';
  }

  void _enqueue(Future<void> Function() operation) {
    final next = _pending.then((_) => operation());
    _pending = next.catchError((Object error) {
      _syncError = error;
    });
  }

  void _event(String type, {int? stepIndex, VoidCallback? onSuccess}) {
    if (!_usesLifecycle) return;
    final key = _idempotencyKey();
    _enqueue(() async {
      await lifecycle!.recordEvent(
        journeyId: _backendJourneyId!,
        eventType: type,
        stepIndex: stepIndex,
        idempotencyKey: key,
      );
      if (lifecycle is! OfflineJourneyService ||
          syncStatus == JourneySyncStatus.online) {
        if (type == 'step_completed' &&
            _plan?.navigationMode == JourneyNavigationMode.simulation &&
            _sharing &&
            stepIndex != null) {
          await simulationProgress?.call(_backendJourneyId!, stepIndex + 1);
        }
        onSuccess?.call();
      }
    });
  }

  /// Waits until queued backend writes finish. Primarily useful for
  /// lifecycle boundaries and integration verification.
  Future<void> synchronize() async {
    await _pending;
    final error = _syncError;
    _syncError = null;
    if (error != null) throw error;
  }

  JourneySnapshot _snapshot(JourneyStatus status) {
    final plan = _plan!;
    return JourneySnapshot(
      id: _journeyId!,
      fromName: '',
      toName: plan.destinationName,
      steps: [for (final s in plan.route.steps) s.instruction],
      currentStep: _step,
      updatedAt: _clock(),
      status: status,
    );
  }

  /// Null when nothing is sent (practice, sharing off, no reporter).
  Future<bool>? _publish(JourneyStatus status) {
    if (_reports && _sharing) {
      return reporter?.publish(_travellerId!, _snapshot(status));
    }
    return null;
  }

  void _record(TripOutcome outcome) {
    if (!_reports || _recorded) return;
    _recorded = true;
    final plan = _plan!;
    reporter?.record(
      _travellerId!,
      TripRecord(
        id: _journeyId!,
        fromName: '',
        toName: plan.destinationName,
        startedAt: _startedAt!,
        endedAt: _clock(),
        outcome: outcome,
        placeId: plan.place.id,
        shared: !_sharingWasOff,
      ),
    );
  }

  /// Starts [plan] for the signed-in traveller. Refused (false) for an
  /// incomplete route, with nobody signed in, or while another journey is
  /// still in progress.
  bool start(JourneyPlan plan) {
    final account = _session.account;
    final offlineCanStart =
        lifecycle is! OfflineJourneyService ||
        (lifecycle! as OfflineJourneyService).canStartJourney;
    if (account == null ||
        !plan.route.isComplete ||
        inProgress ||
        _restoring ||
        !offlineCanStart) {
      return false;
    }
    _plan = plan;
    _travellerId = account.id;
    _startedAt = _clock();
    _journeyId = 'journey-${_startedAt!.microsecondsSinceEpoch}-${_count++}';
    _backendJourneyId = null;
    _step = 0;
    _phase = JourneyPhase.active;
    // Start as the traveller chose in Settings; never turned on against it.
    _sharing = sharingDefault?.call(account.id) ?? true;
    _sharingWasOff = !_sharing;
    _recorded = false;
    _arrivalShared = false;
    _syncError = null;
    if (_usesLifecycle) {
      final key = _idempotencyKey();
      _enqueue(() async {
        late final RestoredJourney started;
        try {
          started = await lifecycle!.start(
            plan: plan,
            sharing: _sharing,
            idempotencyKey: key,
          );
        } on Object {
          if (lifecycle case final OfflineJourneyService service
              when service.status == JourneySyncStatus.online) {
            await _restore(account.id);
          }
          rethrow;
        }
        _journeyId = started.id;
        _backendJourneyId = started.id;
        if (plan.navigationMode == JourneyNavigationMode.simulation &&
            _sharing &&
            (lifecycle is! OfflineJourneyService ||
                syncStatus == JourneySyncStatus.online)) {
          await simulationProgress?.call(started.id, 0);
        }
        if (!_disposed) notifyListeners();
      });
    } else {
      _publish(JourneyStatus.active);
    }
    notifyListeners();
    return true;
  }

  bool _isTraveller() => _session.account?.id == _travellerId;

  /// Confirms step [fromStep] and moves on, or arrives after the last step.
  /// Ignored unless the journey is active and [fromStep] is the step shown.
  bool advance(int fromStep) {
    final plan = _plan;
    if (plan == null || _phase != JourneyPhase.active || fromStep != _step) {
      return false;
    }
    if (!_isTraveller()) return false;
    if (_step == plan.route.steps.length - 1) {
      _phase = JourneyPhase.arrived;
      if (_usesLifecycle) {
        _event(
          'arrived',
          onSuccess: () {
            if (!_disposed && _phase == JourneyPhase.arrived && _sharing) {
              _arrivalShared = true;
              notifyListeners();
            }
          },
        );
      } else {
        final journeyId = _journeyId;
        _publish(JourneyStatus.arrived)?.then((ok) {
          if (ok && _journeyId == journeyId && _phase == JourneyPhase.arrived) {
            _arrivalShared = true;
            notifyListeners();
          }
        });
      }
      _record(TripOutcome.arrived);
    } else {
      final completed = _step;
      _step++;
      if (_usesLifecycle) {
        _event('step_completed', stepIndex: completed);
      } else {
        _publish(JourneyStatus.active);
      }
    }
    notifyListeners();
    return true;
  }

  /// Goes back one step (system Back); the shared step follows.
  bool back() {
    if (_usesLifecycle) return false;
    if (_plan == null || _phase != JourneyPhase.active || _step == 0) {
      return false;
    }
    _step--;
    _publish(JourneyStatus.active);
    notifyListeners();
    return true;
  }

  /// Takes a break at the current step (from active, delayed or waiting).
  bool pause() {
    if (!inProgress || _phase == JourneyPhase.paused) return false;
    _phase = JourneyPhase.paused;
    if (_usesLifecycle) {
      _event('paused');
    } else {
      _publish(JourneyStatus.paused);
    }
    notifyListeners();
    return true;
  }

  /// Continues from the same step.
  bool resume() {
    if (_phase != JourneyPhase.paused || _plan == null) return false;
    _phase = JourneyPhase.active;
    if (_usesLifecycle) {
      _event('resumed');
    } else {
      _publish(JourneyStatus.active);
    }
    notifyListeners();
    return true;
  }

  /// The traveller says the bus is late (only while waiting to board or
  /// change). Raises one delay alert for linked caretakers when sharing.
  bool reportDelay() {
    final plan = _plan;
    if (plan == null || _phase != JourneyPhase.active) return false;
    final step = plan.route.steps[_step];
    if (step.kind != StepKind.board && step.kind != StepKind.transfer) {
      return false;
    }
    _phase = JourneyPhase.delayed;
    if (_usesLifecycle) {
      _event('delay_reported');
    } else {
      _publish(JourneyStatus.delayed);
    }
    if (_reports && _sharing) {
      reporter?.raiseDelay(_travellerId!, step.instruction);
    }
    notifyListeners();
    return true;
  }

  /// P01 "Keep waiting".
  bool keepWaiting() {
    if (_phase != JourneyPhase.delayed) return false;
    _phase = JourneyPhase.waiting;
    notifyListeners();
    return true;
  }

  /// P02 "The bus is here": back to the same step.
  bool busArrived() {
    if (_phase != JourneyPhase.delayed && _phase != JourneyPhase.waiting) {
      return false;
    }
    _phase = JourneyPhase.active;
    if (_usesLifecycle) {
      _event('resumed');
    } else {
      _publish(JourneyStatus.active);
    }
    notifyListeners();
    return true;
  }

  /// Ends the journey early, after the traveller confirmed. Records it once.
  bool endJourney() {
    if (!inProgress) return false;
    _phase = JourneyPhase.ended;
    if (_usesLifecycle) {
      _event('ended');
    } else {
      _publish(JourneyStatus.ended);
    }
    _record(TripOutcome.endedEarly);
    notifyListeners();
    return true;
  }

  /// Turns this journey's sharing on or off. Off withdraws the current
  /// journey from caretakers at once; it does not end the journey or unlink.
  void setSharing(bool value) {
    if (_plan == null || value == _sharing) return;
    _sharing = value;
    if (!value) {
      _arrivalShared = false;
      _sharingWasOff = true;
      if (_usesLifecycle) {
        _enqueue(() => lifecycle!.setSharing(_backendJourneyId!, false));
      } else if (_reports) {
        reporter?.withdraw(_travellerId!);
      }
    } else if (!_phase.isOver) {
      if (_usesLifecycle) {
        _enqueue(() async {
          await lifecycle!.setSharing(_backendJourneyId!, true);
          if (_plan?.navigationMode == JourneyNavigationMode.simulation &&
              (lifecycle is! OfflineJourneyService ||
                  syncStatus == JourneySyncStatus.online)) {
            await simulationProgress?.call(_backendJourneyId!, _step);
          }
        });
      } else {
        _publish(switch (_phase) {
          JourneyPhase.paused => JourneyStatus.paused,
          JourneyPhase.delayed || JourneyPhase.waiting => JourneyStatus.delayed,
          _ => JourneyStatus.active,
        });
      }
    }
    notifyListeners();
  }

  /// Leaves the ended or arrived journey (Finish trip, Back home).
  void finish() {
    if (_plan == null) return;
    if (_reports && lifecycle is OfflineJourneyService) {
      final service = lifecycle! as OfflineJourneyService;
      // Arrival/ending is queued just before this action becomes available.
      // Dismiss only after that terminal event has reached durable storage;
      // otherwise a quick Back home can clear the cache first and leave the
      // server journey active, making the next trip conflict with it.
      _enqueue(service.dismissCurrent);
    }
    _plan = null;
    _travellerId = null;
    _journeyId = null;
    _backendJourneyId = null;
    _startedAt = null;
    _step = 0;
    _phase = JourneyPhase.active;
    notifyListeners();
  }

  /// Older name kept for the 3G.2 screens: leaves without recording.
  void end() => finish();

  @override
  void dispose() {
    _disposed = true;
    _session.authChanges.removeListener(_onAccountChange);
    if (lifecycle case final OfflineJourneyService service) {
      service.removeListener(_offlineChanged);
    }
    super.dispose();
  }
}
