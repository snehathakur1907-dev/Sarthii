import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../models/trip_record.dart';
import '../../../models/user_role.dart';
import '../../../providers/session_state.dart';
import '../../../routes/app_route_names.dart';
import '../../../services/places_service.dart';
import '../../../services/trip_history_service.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_typography.dart';
import '../../../utils/journey_labels.dart';
import '../../../utils/trip_format.dart';
import '../../../widgets/inline_notice.dart';
import '../../../widgets/linked_person_row.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_screen_layout.dart';

/// Y01 "Recent trips" (Figma `1:1533`): the signed-in traveller's finished
/// trips, newest first. "Repeat (place) trip" (only while that place is
/// still saved) opens that destination again
/// and "View last trip" opens Y02. Trips are recorded from 3G on, so the
/// list is usually empty for now; nothing is invented.
class TripHistoryScreen extends StatefulWidget {
  const TripHistoryScreen({super.key});

  @override
  State<TripHistoryScreen> createState() => _TripHistoryScreenState();
}

/// Trips plus the ids of the traveller's current saved places, so Repeat is
/// offered only for a destination that is still saved (FD31).
typedef _History = ({List<TripRecord> trips, Set<String> savedPlaceIds});

class _TripHistoryScreenState extends State<TripHistoryScreen> {
  Future<_History>? _trips;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _trips ??= _load();
  }

  Future<_History> _load() async {
    final id = context.read<SessionState>().account?.id ?? '';
    final places = context.read<PlacesService>();
    final trips = await context.read<TripHistoryService>().recentTrips(id);
    Set<String> saved;
    try {
      saved = {for (final place in await places.savedPlaces(id)) place.id};
    } on PlacesUnavailableException {
      // Trips still show; Repeat is hidden when places cannot be checked.
      saved = const {};
    }
    return (trips: trips, savedPlaceIds: saved);
  }

  void _retry() {
    final trips = _load();
    setState(() {
      _trips = trips;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final now = DateTime.now();
    final back = SarthiButton(
      key: const Key('trips-back'),
      label: l10n.backAction,
      icon: Icons.arrow_back,
      variant: SarthiButtonVariant.secondary,
      onPressed: () => context.canPop()
          ? context.pop()
          : context.go(AppRoutePaths.home(UserRole.traveller)),
    );

    return FutureBuilder<_History>(
      future: _trips,
      builder: (context, snapshot) {
        final loading = snapshot.connectionState != ConnectionState.done;
        final trips = snapshot.data?.trips ?? const <TripRecord>[];
        final saved = snapshot.data?.savedPlaceIds ?? const <String>{};
        final last = trips.isEmpty ? null : trips.first;

        final Widget content;
        if (loading) {
          content = Semantics(
            liveRegion: true,
            child: Text(l10n.loadingMessage, style: AppTypography.body),
          );
        } else if (snapshot.hasError) {
          content = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InlineNotice(
                key: const Key('trips-load-failed'),
                message: l10n.loadFailed,
              ),
              const SizedBox(height: AppSpacing.medium),
              SarthiButton(
                key: const Key('trips-retry'),
                label: l10n.tryAgainAction,
                icon: Icons.replay,
                variant: SarthiButtonVariant.secondary,
                onPressed: _retry,
              ),
            ],
          );
        } else if (trips.isEmpty) {
          content = Text(
            l10n.noTripsYet,
            key: const Key('no-trips'),
            style: AppTypography.body,
          );
        } else {
          content = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final trip in trips) ...[
                LinkedPersonRow(
                  key: ValueKey('trip-${trip.id}'),
                  name: journeyRoute(l10n, trip.fromName, trip.toName),
                  status: l10n.tripSummary(
                    tripDay(l10n, locale, trip.startedAt, now),
                    tripOutcome(l10n, trip.outcome),
                  ),
                  onTap: () =>
                      context.push(AppRoutePaths.travellerTrip(trip.id)),
                ),
                const SizedBox(height: AppSpacing.medium),
              ],
            ],
          );
        }

        return SarthiScreenLayout(
          title: l10n.recentTripsAction,
          content: content,
          actions: [
            if (last?.placeId case final placeId? when saved.contains(placeId))
              SarthiButton(
                key: const Key('repeat-trip'),
                label: l10n.repeatTripAction(last!.toName),
                icon: Icons.replay,
                onPressed: () =>
                    context.push(AppRoutePaths.travellerDestination(placeId)),
              ),
            if (last != null)
              SarthiButton(
                key: const Key('view-last-trip'),
                label: l10n.viewLastTripAction,
                icon: Icons.receipt_long_outlined,
                variant: SarthiButtonVariant.secondary,
                onPressed: () =>
                    context.push(AppRoutePaths.travellerTrip(last.id)),
              ),
            back,
          ],
        );
      },
    );
  }
}
