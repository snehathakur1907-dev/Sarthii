import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../constants/app_artwork.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../models/travel_route.dart';
import '../../../models/user_role.dart';
import '../../../providers/journey_state.dart';
import '../../../providers/session_state.dart';
import '../../../routes/app_route_names.dart';
import '../../../services/caretaker_link_service.dart';
import '../../../services/live_location_service.dart';
import '../../../services/offline_journey_service.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_typography.dart';
import '../../../utils/route_format.dart';
import '../../../widgets/call_caretaker_button.dart';
import '../../../widgets/illustration_panel.dart';
import '../../../widgets/inline_notice.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_screen_layout.dart';
import '../../../widgets/status_message_layout.dart';
import '../../../widgets/step_indicator.dart';
import '../../../widgets/traveller_journey_map.dart';

/// The journey on this phone, drawn from its phase (FD39, FD40):
/// - active: one step in the J03–J06 layout (Figma `1:873`, `1:924`,
///   `1:964`, `1:1004`; R04 `1:3941`) with its confirm button, Pause trip,
///   and Bus is late while boarding or changing buses;
/// - paused: "Take a break" (`1:1459`), from the same step;
/// - delayed / waiting: "The bus is late" (`1:1151`) and "Wait at the bus
///   stop" (`1:1190`);
/// - arrived: J07 (`1:1077`); ended: "Trip ended".
/// Nothing moves on by itself; arrival is what the traveller confirmed.
/// Leaving an unfinished trip always asks first ("End this trip?").
class JourneyStepScreen extends StatelessWidget {
  const JourneyStepScreen({super.key});

  void _finish(BuildContext context, JourneyState journey) {
    journey.finish();
    context.go(AppRoutePaths.home(UserRole.traveller));
  }

  void _confirmEnd(
    BuildContext context, [
    EndTripNext next = EndTripNext.ended,
  ]) => context.push(AppRoutePaths.travellerJourneyEnd, extra: next);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final journey = context.watch<JourneyState>();
    final plan = journey.plan;
    if (plan == null) {
      return StatusMessageLayout(
        key: const Key('no-trip'),
        title: l10n.noTripInProgress,
        message: l10n.noTripInProgress,
        actions: [
          SarthiButton(
            key: const Key('no-trip-home'),
            label: l10n.backHomeAction,
            icon: Icons.home_outlined,
            onPressed: () => context.go(AppRoutePaths.home(UserRole.traveller)),
          ),
        ],
      );
    }

    final syncBanner = plan.isPractice
        ? InlineNotice(
            key: const Key('practice-banner'),
            message: l10n.practiceBanner,
          )
        : _JourneySyncNotice(
            status: journey.syncStatus,
            onRetry: journey.retrySynchronization,
          );
    final banner = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        syncBanner,
        if (!plan.isPractice &&
            plan.navigationMode == JourneyNavigationMode.realGps) ...[
          const SizedBox(height: AppSpacing.small),
          _TravellerGpsNotice(
            status: context.watch<LiveLocationService>().status,
          ),
        ],
      ],
    );
    final shared =
        !plan.isPractice &&
        journey.sharing &&
        journey.syncStatus == JourneySyncStatus.online;
    final place = plan.destinationName;

    final Widget page = switch (journey.phase) {
      JourneyPhase.active => _Step(
        plan: plan,
        journeyId: journey.backendJourneyId,
        index: journey.step,
        place: place,
        banner: banner,
        // The step shown is passed along, so a second tap on the same step
        // is ignored (no double progression).
        onDone: journey.advance,
        onPause: journey.pause,
        onBusLate: journey.reportDelay,
      ),
      JourneyPhase.paused => _Message(
        key: const Key('journey-paused'),
        title: l10n.pausedTitle,
        artwork: AppArtwork.traveller,
        message: l10n.pausedMessage(
          routeNumber(
            Localizations.localeOf(context).toString(),
            journey.step + 1,
          ),
        ),
        banner: banner,
        actions: [
          SarthiButton(
            key: const Key('continue-trip'),
            label: l10n.continueTripAction,
            icon: Icons.play_arrow,
            onPressed: journey.resume,
          ),
          SarthiButton(
            key: const Key('journey-sharing'),
            label: l10n.journeySharingAction,
            icon: Icons.share_outlined,
            variant: SarthiButtonVariant.secondary,
            onPressed: () =>
                context.push(AppRoutePaths.travellerJourneySharing),
          ),
          SarthiButton(
            key: const Key('end-trip'),
            label: l10n.endTripAction,
            icon: Icons.stop_circle_outlined,
            variant: SarthiButtonVariant.secondary,
            onPressed: () => _confirmEnd(context),
          ),
        ],
      ),
      JourneyPhase.delayed => _Message(
        key: const Key('journey-delayed'),
        title: l10n.busLateTitle,
        artwork: AppArtwork.bus,
        message: shared
            ? '${l10n.busLateMessage}\n${l10n.busLateShared}'
            : l10n.busLateMessage,
        banner: banner,
        actions: [
          SarthiButton(
            key: const Key('keep-waiting'),
            label: l10n.keepWaitingAction,
            icon: Icons.hourglass_empty,
            onPressed: journey.keepWaiting,
          ),
          const CallCaretakerButton(),
          SarthiButton(
            key: const Key('choose-another-route'),
            label: l10n.chooseAnotherRouteAction,
            icon: Icons.alt_route,
            variant: SarthiButtonVariant.secondary,
            onPressed: () => _confirmEnd(context, EndTripNext.chooseRoute),
          ),
        ],
      ),
      JourneyPhase.waiting => _Message(
        key: const Key('journey-waiting'),
        title: l10n.waitingTitle,
        artwork: AppArtwork.bus,
        message: l10n.waitingMessage,
        banner: banner,
        actions: [
          SarthiButton(
            key: const Key('bus-is-here'),
            label: l10n.busIsHereAction,
            icon: Icons.directions_bus,
            onPressed: journey.busArrived,
          ),
          SarthiButton(
            key: const Key('waiting-pause'),
            label: l10n.pauseTripAction,
            icon: Icons.pause,
            variant: SarthiButtonVariant.secondary,
            onPressed: journey.pause,
          ),
        ],
      ),
      JourneyPhase.arrived => _Arrival(
        place: place,
        banner: banner,
        // Sharing on and the service confirmed the arrival update.
        shared: shared && journey.arrivalShared,
        onFinish: () => _finish(context, journey),
      ),
      JourneyPhase.ended => _Message(
        key: const Key('journey-ended'),
        title: l10n.tripEndedTitle,
        artwork: AppArtwork.traveller,
        message: plan.isPractice
            ? l10n.practiceEndedMessage
            : l10n.tripEndedMessage,
        banner: banner,
        actions: [
          SarthiButton(
            key: const Key('ended-home'),
            label: l10n.backHomeAction,
            icon: Icons.home_outlined,
            onPressed: () => _finish(context, journey),
          ),
        ],
      ),
    };

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (journey.phase.isOver) {
          _finish(context, journey);
        } else if (!journey.back()) {
          // From the first step, a break or a delay, leaving asks first.
          _confirmEnd(context);
        }
      },
      child: page,
    );
  }
}

class _TravellerGpsNotice extends StatelessWidget {
  const _TravellerGpsNotice({required this.status});

  final TrackingStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final message = switch (status) {
      TrackingStatus.active => l10n.travellerGpsSharingActive,
      TrackingStatus.permissionDenied => l10n.travellerGpsPermissionDenied,
      TrackingStatus.gpsUnavailable => l10n.travellerGpsServiceUnavailable,
      TrackingStatus.disconnected => l10n.travellerGpsConnectionLost,
      TrackingStatus.unavailable => l10n.travellerGpsUpdateRejected,
      TrackingStatus.off ||
      TrackingStatus.starting => l10n.travellerGpsConnecting,
    };
    return InlineNotice(
      key: Key('traveller-gps-${status.name}'),
      message: message,
    );
  }
}

class _JourneySyncNotice extends StatelessWidget {
  const _JourneySyncNotice({required this.status, required this.onRetry});

  final JourneySyncStatus status;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final message = switch (status) {
      JourneySyncStatus.online => l10n.journeySyncOnline,
      JourneySyncStatus.offline => l10n.journeySyncOffline,
      JourneySyncStatus.syncing => l10n.journeySyncing,
      JourneySyncStatus.failed => l10n.journeySyncFailed,
      JourneySyncStatus.conflict => l10n.journeySyncConflict,
      JourneySyncStatus.sessionExpired => l10n.journeySyncSessionExpired,
    };
    final retry =
        status == JourneySyncStatus.failed ||
        status == JourneySyncStatus.conflict;
    return Semantics(
      liveRegion: true,
      container: true,
      label: message,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InlineNotice(
            key: Key('journey-sync-${status.name}'),
            message: message,
          ),
          if (retry) ...[
            const SizedBox(height: AppSpacing.small),
            SarthiButton(
              key: const Key('retry-journey-sync'),
              label: l10n.retrySyncAction,
              icon: Icons.sync,
              variant: SarthiButtonVariant.secondary,
              onPressed: () => onRetry(),
            ),
          ],
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.plan,
    required this.journeyId,
    required this.index,
    required this.place,
    required this.banner,
    required this.onDone,
    required this.onPause,
    required this.onBusLate,
  });

  final JourneyPlan plan;
  final String? journeyId;
  final int index;
  final String place;
  final Widget? banner;
  final bool Function(int index) onDone;
  final bool Function() onPause;
  final bool Function() onBusLate;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final steps = plan.route.steps;
    final step = steps[index];
    final (title, done, artwork) = switch (step.kind) {
      StepKind.walkToStop => (
        l10n.stepTitleWalkToStop,
        l10n.stepDoneAtStop,
        AppArtwork.walk,
      ),
      StepKind.board => (
        l10n.stepTitleBoard,
        l10n.stepDoneOnBus,
        AppArtwork.bus,
      ),
      StepKind.ride => (l10n.stepTitleRide, l10n.stepDoneRide, AppArtwork.bus),
      StepKind.transfer => (
        l10n.stepTitleTransfer,
        l10n.stepDoneTransfer,
        AppArtwork.bus,
      ),
      StepKind.getOff => (
        l10n.stepTitleGetOff,
        l10n.stepDoneGotOff,
        AppArtwork.bus,
      ),
      StepKind.walkToDestination => (
        l10n.stepTitleWalkToPlace(place),
        l10n.stepDoneAtPlace(place),
        plan.place.kind.artwork,
      ),
    };
    final waitingForBus =
        step.kind == StepKind.board || step.kind == StepKind.transfer;

    final locale = Localizations.localeOf(context).toString();
    return SarthiScreenLayout(
      // A new key per step so screen readers start at the new step.
      key: ValueKey('journey-step-$index'),
      title: title,
      // Listen reads the practice label, step count and instruction.
      listenText: [
        if (plan.isPractice) l10n.practiceBanner,
        title,
        l10n.stepIndicatorSemantics(
          routeNumber(locale, index + 1),
          routeNumber(locale, steps.length),
        ),
        step.instruction,
      ].join('. '),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (banner case final banner?) ...[
            banner,
            const SizedBox(height: AppSpacing.medium),
          ],
          if (plan.route.geometry.isNotEmpty)
            TravellerJourneyMap(
              plan: plan,
              currentStep: index,
              journeyId: journeyId,
            )
          else
            IllustrationPanel(artwork: artwork, decorative: true),
          const SizedBox(height: AppSpacing.section),
          StepIndicator(current: index + 1, total: steps.length),
          const SizedBox(height: AppSpacing.small),
          Semantics(
            liveRegion: true,
            child: Text(
              step.instruction,
              key: const Key('step-instruction'),
              style: AppTypography.body,
            ),
          ),
        ],
      ),
      actions: [
        SarthiButton(
          key: const Key('step-done'),
          label: done,
          icon: Icons.check,
          onPressed: () => onDone(index),
        ),
        // Figma J04: "Bus is late" while waiting to board (or change).
        if (waitingForBus)
          SarthiButton(
            key: const Key('bus-late'),
            label: l10n.busLateAction,
            icon: Icons.schedule,
            variant: SarthiButtonVariant.secondary,
            onPressed: onBusLate,
          ),
        // Figma J05 "I missed my stop" and J06 "I cannot find it" (3H.1).
        if (step.kind == StepKind.getOff)
          SarthiButton(
            key: const Key('missed-stop'),
            label: l10n.missedStopAction,
            icon: Icons.directions_bus_outlined,
            variant: SarthiButtonVariant.secondary,
            onPressed: () => context.push(
              AppRoutePaths.travellerAssist(AssistKind.missedStop),
            ),
          ),
        if (step.kind == StepKind.walkToDestination)
          SarthiButton(
            key: const Key('cannot-find'),
            label: l10n.cannotFindAction,
            icon: Icons.search_off,
            variant: SarthiButtonVariant.secondary,
            onPressed: () => context.push(
              AppRoutePaths.travellerAssist(AssistKind.cannotFind),
            ),
          ),
        SarthiButton(
          key: const Key('pause-trip'),
          label: l10n.pauseTripAction,
          icon: Icons.pause,
          variant: SarthiButtonVariant.secondary,
          onPressed: onPause,
        ),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    super.key,
    required this.title,
    required this.artwork,
    required this.message,
    required this.banner,
    required this.actions,
  });

  final String title;
  final AppArtwork artwork;
  final String message;
  final Widget? banner;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => StatusMessageLayout(
    title: title,
    artwork: artwork,
    message: message,
    footer: banner,
    actions: actions,
  );
}

class _Arrival extends StatelessWidget {
  const _Arrival({
    required this.place,
    required this.banner,
    required this.shared,
    required this.onFinish,
  });

  final String place;
  final Widget? banner;
  final bool shared;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final name = context.select<SessionState, String>(
      (s) => s.account?.name.trim() ?? '',
    );
    final travellerId = context.select<SessionState, String>(
      (s) => s.account?.id ?? '',
    );
    final message = name.isEmpty
        ? l10n.arrivedMessageNoName(place)
        : l10n.arrivedMessage(name, place);
    return FutureBuilder(
      // Mention caretakers only when sharing is on, the update was confirmed
      // and a caretaker is actually linked (checked again here).
      future: shared
          ? context.read<CaretakerLinkService>().linkedCaretakers(travellerId)
          : null,
      builder: (context, snapshot) {
        final seen = shared && (snapshot.data?.isNotEmpty ?? false);
        return StatusMessageLayout(
          key: const Key('journey-arrived'),
          title: l10n.arrivedTitle,
          artwork: AppArtwork.done,
          message: seen ? '$message\n${l10n.arrivedShared}' : message,
          footer: banner,
          actions: [
            SarthiButton(
              key: const Key('finish-trip'),
              label: l10n.finishTripAction,
              icon: Icons.home_outlined,
              onPressed: onFinish,
            ),
          ],
        );
      },
    );
  }
}
