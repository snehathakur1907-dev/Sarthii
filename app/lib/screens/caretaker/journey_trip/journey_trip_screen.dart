import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../constants/app_artwork.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../models/trip_record.dart';
import '../../../providers/session_state.dart';
import '../../../routes/app_route_names.dart';
import '../../../services/trip_history_service.dart';
import '../../../theme/app_typography.dart';
import '../../../utils/caretaker_navigation.dart';
import '../../../utils/journey_labels.dart';
import '../../../utils/trip_format.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_screen_layout.dart';
import '../../../widgets/status_message_layout.dart';

/// C18 one finished trip (Figma `1:2625`, "Centre trip complete") of the
/// chosen traveller, laid out like Y02. A trip of another traveller, or one
/// read after the link was removed, is not shown.
class JourneyTripScreen extends StatefulWidget {
  const JourneyTripScreen({super.key, required this.tripId});

  final String tripId;

  @override
  State<JourneyTripScreen> createState() => _JourneyTripScreenState();
}

class _JourneyTripScreenState extends State<JourneyTripScreen> {
  Future<TripRecord?>? _trip;

  // The router reuses this screen when only the id in the link changes.
  @override
  void didUpdateWidget(covariant JourneyTripScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tripId != widget.tripId) _trip = _find()..ignore();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _trip ??= _find();
  }

  Future<TripRecord?> _find() async {
    final scope = context.read<SessionState>().caretakerScope;
    if (scope == null) return null;
    final trips = await context.read<TripHistoryService>().tripsForCaretaker(
      caretakerId: scope.caretakerId,
      travellerId: scope.traveller.id,
    );
    for (final trip in trips) {
      if (trip.id == widget.tripId) return trip;
    }
    return null;
  }

  void _retry() {
    final trip = _find()..ignore();
    setState(() {
      _trip = trip;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final name = context.select<SessionState, String>(
      (s) => s.selectedTraveller?.name ?? '',
    );
    // Figma shows Back as the main (gold) action, as on Y02.
    final back = SarthiButton(
      key: const Key('journey-trip-back'),
      label: l10n.backAction,
      icon: Icons.arrow_back,
      onPressed: () => context.canPop()
          ? context.pop()
          : context.go(AppRoutePaths.caretakerHistory),
    );

    return FutureBuilder<TripRecord?>(
      future: _trip,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return SarthiScreenLayout(
            title: l10n.journeyHistoryAction,
            content: Semantics(
              liveRegion: true,
              child: Text(l10n.loadingMessage, style: AppTypography.body),
            ),
            actions: [back],
          );
        }
        if (snapshot.error is TripsAccessDeniedException) {
          return StatusMessageLayout(
            key: const Key('journey-trip-denied'),
            title: l10n.journeyHistoryAction,
            message: l10n.notLinkedCannotShow(name),
            actions: [
              SarthiButton(
                key: const Key('journey-trip-dashboard'),
                label: l10n.backToDashboardAction,
                icon: Icons.home_outlined,
                onPressed: () => backToDashboardAfterLinkLost(context),
              ),
            ],
          );
        }
        if (snapshot.hasError) {
          return StatusMessageLayout(
            title: l10n.journeyHistoryAction,
            message: l10n.loadFailed,
            actions: [
              SarthiButton(
                key: const Key('journey-trip-retry'),
                label: l10n.tryAgainAction,
                icon: Icons.replay,
                onPressed: _retry,
              ),
              back,
            ],
          );
        }
        final trip = snapshot.data;
        if (trip == null) {
          return StatusMessageLayout(
            key: const Key('journey-trip-missing'),
            title: l10n.tripNotFoundTitle,
            message: l10n.tripNotInHistory,
            actions: [back],
          );
        }
        final day = tripDay(l10n, locale, trip.startedAt, DateTime.now());
        final start = tripTime(locale, trip.startedAt);
        final ended = trip.endedAt;
        final times = ended == null
            ? l10n.tripSummary(day, start)
            : l10n.tripTimes(day, start, tripTime(locale, ended));
        final arrived = trip.outcome == TripOutcome.arrived;
        return StatusMessageLayout(
          title: arrived ? l10n.tripCompletedTitle : l10n.tripEndedTitle,
          artwork: arrived ? AppArtwork.done : null,
          message: '${journeyRoute(l10n, trip.fromName, trip.toName)}\n$times',
          actions: [back],
        );
      },
    );
  }
}
