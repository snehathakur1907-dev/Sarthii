import 'package:intl/intl.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/travel_route.dart';

/// A number in the app's digits (Devanagari for Nepali).
String routeNumber(String locale, int value) =>
    NumberFormat.decimalPattern(locale).format(value);

String routeKindLabel(AppLocalizations l10n, RouteKind kind) => switch (kind) {
  RouteKind.easiest => l10n.routeKindEasiest,
  RouteKind.fastest => l10n.routeKindFastest,
  RouteKind.lessWalking => l10n.routeKindLessWalking,
  RouteKind.walking => l10n.routeKindWalking,
  RouteKind.walkingBus => l10n.routeKindWalkingBus,
};

/// "Easiest · 35 min", or just "Easiest" when no duration is supplied.
String routeButtonLabel(
  AppLocalizations l10n,
  String locale,
  TravelRoute route,
) {
  final kind = routeKindLabel(l10n, route.kind);
  final minutes = route.durationMinutes;
  return minutes == null
      ? kind
      : l10n.routeKindWithTime(
          kind,
          l10n.routeMinutes(routeNumber(locale, minutes)),
        );
}

/// "1 bus · change once · 5 min walk · 4 steps": only figures the route
/// data supplies, plus the step count; "Not complete yet" when it cannot be
/// started.
String routeSummary(AppLocalizations l10n, String locale, TravelRoute route) {
  final parts = <String>[];
  if (route.busCount case final buses?) {
    parts.add(switch (buses) {
      0 => l10n.routeNoBus,
      1 => l10n.routeOneBus,
      _ => l10n.routeBuses(routeNumber(locale, buses)),
    });
  }
  if (route.transferCount case final changes? when changes > 0) {
    parts.add(
      changes == 1
          ? l10n.routeChangeOnce
          : l10n.routeChanges(routeNumber(locale, changes)),
    );
  }
  if (route.walkMinutes case final walk?) {
    parts.add(l10n.routeWalk(routeNumber(locale, walk)));
  }
  if (route.steps.isNotEmpty) {
    parts.add(
      route.steps.length == 1
          ? l10n.routeOneStep
          : l10n.routeSteps(routeNumber(locale, route.steps.length)),
    );
  }
  if (!route.isComplete) parts.add(l10n.routeIncomplete);
  return parts.join(' · ');
}
