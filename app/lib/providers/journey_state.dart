import 'package:flutter/foundation.dart';

import '../models/journey_snapshot.dart';
import '../models/travel_route.dart';
import '../models/trip_record.dart';
import '../services/journey_reporter.dart';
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

/// The journey in progress on this phone, in memory only.
///
/// Every change comes from a tap: the traveller confirms the step shown
/// ([advance] ignores a second tap on the same step), pauses, resumes, says
/// the bus is late, ends or arrives. Nothing moves on a timer or by
/// location. For a real journey each change is reported through
/// [JourneyReporter]: journey updates and delay alerts only while [sharing]
/// is on, and one trip record when the journey ends or arrives. Practice
/// journeys report nothing.
class JourneyState extends ChangeNotifier {
  JourneyState(
    this._session, {
    this.reporter,
    DateTime Function()? clock,
    this.sharingDefault,
  }) : _clock = clock ?? DateTime.now {
    _session.authChanges.addListener(_onAccountChange);
  }

  final SessionState _session;

  /// Where real journey events go; none in some tests.
  final JourneyReporter? reporter;
  final DateTime Function() _clock;

  /// The traveller's saved choice for new journeys (3H.3); on when unset.
  final bool Function(String travellerId)? sharingDefault;

  JourneyPlan? _plan;
  String? _travellerId;
  String? _journeyId;
  DateTime? _startedAt;
  int _step = 0;
  JourneyPhase _phase = JourneyPhase.active;
  bool _sharing = true;
  bool _sharingWasOff = false;
  bool _recorded = false;
  bool _arrivalShared = false;
  int _count = 0;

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

  bool get _reports => _plan != null && !_plan!.isPractice;

  void _onAccountChange() {
    // Screens confirm before signing out; this only clears what is left.
    if (inProgress) endJourney();
    finish();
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
    if (account == null || !plan.route.isComplete || inProgress) return false;
    _plan = plan;
    _travellerId = account.id;
    _startedAt = _clock();
    _journeyId = 'journey-${_startedAt!.microsecondsSinceEpoch}-${_count++}';
    _step = 0;
    _phase = JourneyPhase.active;
    // Start as the traveller chose in Settings; never turned on against it.
    _sharing = sharingDefault?.call(account.id) ?? true;
    _sharingWasOff = !_sharing;
    _recorded = false;
    _arrivalShared = false;
    _publish(JourneyStatus.active);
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
      final journeyId = _journeyId;
      _publish(JourneyStatus.arrived)?.then((ok) {
        if (ok && _journeyId == journeyId && _phase == JourneyPhase.arrived) {
          _arrivalShared = true;
          notifyListeners();
        }
      });
      _record(TripOutcome.arrived);
    } else {
      _step++;
      _publish(JourneyStatus.active);
    }
    notifyListeners();
    return true;
  }

  /// Goes back one step (system Back); the shared step follows.
  bool back() {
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
    _publish(JourneyStatus.paused);
    notifyListeners();
    return true;
  }

  /// Continues from the same step.
  bool resume() {
    if (_phase != JourneyPhase.paused || _plan == null) return false;
    _phase = JourneyPhase.active;
    _publish(JourneyStatus.active);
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
    _publish(JourneyStatus.delayed);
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
    _publish(JourneyStatus.active);
    notifyListeners();
    return true;
  }

  /// Ends the journey early, after the traveller confirmed. Records it once.
  bool endJourney() {
    if (!inProgress) return false;
    _phase = JourneyPhase.ended;
    _publish(JourneyStatus.ended);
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
      if (_reports) reporter?.withdraw(_travellerId!);
    } else if (!_phase.isOver) {
      _publish(switch (_phase) {
        JourneyPhase.paused => JourneyStatus.paused,
        JourneyPhase.delayed || JourneyPhase.waiting => JourneyStatus.delayed,
        _ => JourneyStatus.active,
      });
    }
    notifyListeners();
  }

  /// Leaves the ended or arrived journey (Finish trip, Back home).
  void finish() {
    if (_plan == null) return;
    _plan = null;
    _travellerId = null;
    _journeyId = null;
    _startedAt = null;
    _step = 0;
    _phase = JourneyPhase.active;
    notifyListeners();
  }

  /// Older name kept for the 3G.2 screens: leaves without recording.
  void end() => finish();

  @override
  void dispose() {
    _session.authChanges.removeListener(_onAccountChange);
    super.dispose();
  }
}
