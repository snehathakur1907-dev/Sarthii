import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../models/trip_record.dart';
import '../../../providers/session_state.dart';
import '../../../routes/app_route_names.dart';
import '../../../services/trip_history_service.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_typography.dart';
import '../../../utils/caretaker_navigation.dart';
import '../../../utils/journey_labels.dart';
import '../../../utils/trip_format.dart';
import '../../../widgets/inline_notice.dart';
import '../../../widgets/linked_person_row.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_screen_layout.dart';

/// C17 "Journey history" (Figma `1:2591`): the chosen traveller's finished
/// trips, newest first, from the same trip records as their Y01, read with
/// the link checked. View last trip (Figma "View Centre trip") opens C18.
class JourneyHistoryScreen extends StatefulWidget {
  const JourneyHistoryScreen({super.key});

  @override
  State<JourneyHistoryScreen> createState() => _JourneyHistoryScreenState();
}

class _JourneyHistoryScreenState extends State<JourneyHistoryScreen> {
  Future<List<TripRecord>>? _trips;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _trips ??= _load();
  }

  Future<List<TripRecord>> _load() {
    final scope = context.read<SessionState>().caretakerScope;
    if (scope == null) return Future.value(const []);
    return context.read<TripHistoryService>().tripsForCaretaker(
      caretakerId: scope.caretakerId,
      travellerId: scope.traveller.id,
    );
  }

  void _retry() {
    final trips = _load()..ignore();
    setState(() {
      _trips = trips;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final now = DateTime.now();
    final name = context.select<SessionState, String>(
      (s) => s.selectedTraveller?.name ?? '',
    );
    final back = SarthiButton(
      key: const Key('history-back'),
      label: l10n.backAction,
      icon: Icons.arrow_back,
      variant: SarthiButtonVariant.secondary,
      onPressed: () => context.canPop()
          ? context.pop()
          : context.go(AppRoutePaths.caretakerTools),
    );

    return FutureBuilder<List<TripRecord>>(
      future: _trips,
      builder: (context, snapshot) {
        final Widget content;
        var actions = <Widget>[back];
        if (snapshot.connectionState != ConnectionState.done) {
          content = Semantics(
            liveRegion: true,
            child: Text(l10n.loadingMessage, style: AppTypography.body),
          );
        } else if (snapshot.error is TripsAccessDeniedException) {
          content = InlineNotice(
            key: const Key('history-denied'),
            message: l10n.notLinkedCannotShow(name),
          );
          actions = [
            SarthiButton(
              key: const Key('history-dashboard'),
              label: l10n.backToDashboardAction,
              icon: Icons.home_outlined,
              onPressed: () => backToDashboardAfterLinkLost(context),
            ),
          ];
        } else if (snapshot.hasError) {
          content = InlineNotice(
            key: const Key('history-load-failed'),
            message: l10n.loadFailed,
          );
          actions = [
            SarthiButton(
              key: const Key('history-retry'),
              label: l10n.tryAgainAction,
              icon: Icons.replay,
              onPressed: _retry,
            ),
            back,
          ];
        } else {
          final trips = snapshot.data ?? const <TripRecord>[];
          content = trips.isEmpty
              ? Text(
                  l10n.noTripsForTraveller(name),
                  key: const Key('history-empty'),
                  style: AppTypography.body,
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final trip in trips) ...[
                      LinkedPersonRow(
                        key: ValueKey('history-${trip.id}'),
                        name: journeyRoute(l10n, trip.fromName, trip.toName),
                        status: l10n.tripSummary(
                          tripDay(l10n, locale, trip.startedAt, now),
                          tripOutcome(l10n, trip.outcome),
                        ),
                        onTap: () =>
                            context.push(AppRoutePaths.caretakerTrip(trip.id)),
                      ),
                      const SizedBox(height: AppSpacing.medium),
                    ],
                  ],
                );
          if (trips.isNotEmpty) {
            actions = [
              SarthiButton(
                key: const Key('history-view-last'),
                label: l10n.viewLastTripAction,
                icon: Icons.receipt_long_outlined,
                onPressed: () =>
                    context.push(AppRoutePaths.caretakerTrip(trips.first.id)),
              ),
              back,
            ];
          }
        }
        return SarthiScreenLayout(
          title: l10n.journeyHistoryAction,
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.toolsForTraveller(name), style: AppTypography.body),
              const SizedBox(height: AppSpacing.section),
              content,
            ],
          ),
          actions: actions,
        );
      },
    );
  }
}
