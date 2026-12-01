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
import '../../../utils/journey_labels.dart';
import '../../../utils/trip_format.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_screen_layout.dart';
import '../../../widgets/status_message_layout.dart';

/// Y02 "Trip completed" (Figma `1:1569`): one of the signed-in traveller's
/// trips. A trip ended early is titled "Trip ended" and has no star. Another
/// traveller's trip is never shown.
class TripDetailScreen extends StatefulWidget {
  const TripDetailScreen({super.key, required this.tripId});

  final String tripId;

  @override
  State<TripDetailScreen> createState() => _TripDetailScreenState();
}

class _TripDetailScreenState extends State<TripDetailScreen> {
  Future<TripRecord?>? _trip;

  // The router reuses this screen when only the trip id in the link
  // changes; load the new trip so the previous one is never shown.
  @override
  void didUpdateWidget(covariant TripDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tripId != widget.tripId) _trip = _find();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _trip ??= _find();
  }

  Future<TripRecord?> _find() async {
    final id = context.read<SessionState>().account?.id;
    if (id == null) return null;
    try {
      final trips = await context.read<TripHistoryService>().recentTrips(id);
      for (final trip in trips) {
        if (trip.id == widget.tripId) return trip;
      }
    } on TripsUnavailableException {
      return null;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    // Figma shows Back as the main (gold) action on Y02.
    final back = SarthiButton(
      key: const Key('trip-back'),
      label: l10n.backAction,
      icon: Icons.arrow_back,
      onPressed: () => context.canPop()
          ? context.pop()
          : context.go(AppRoutePaths.travellerTrips),
    );

    return FutureBuilder<TripRecord?>(
      future: _trip,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return SarthiScreenLayout(
            title: l10n.recentTripsAction,
            content: Semantics(
              liveRegion: true,
              child: Text(l10n.loadingMessage, style: AppTypography.body),
            ),
            actions: [back],
          );
        }
        final trip = snapshot.data;
        if (trip == null) {
          return StatusMessageLayout(
            title: l10n.tripNotFoundTitle,
            message: l10n.tripNotFound,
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
