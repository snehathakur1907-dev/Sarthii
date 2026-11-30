import 'package:intl/intl.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/trip_record.dart';

/// "Today", "Yesterday" or a short date in the app's language.
String tripDay(
  AppLocalizations l10n,
  String locale,
  DateTime when,
  DateTime now,
) {
  final day = DateTime(when.year, when.month, when.day);
  final today = DateTime(now.year, now.month, now.day);
  final difference = today.difference(day).inDays;
  if (difference == 0) return l10n.today;
  if (difference == 1) return l10n.yesterday;
  return DateFormat.yMMMd(locale).format(when);
}

String tripTime(String locale, DateTime when) =>
    DateFormat.Hm(locale).format(when);

String tripOutcome(AppLocalizations l10n, TripOutcome outcome) =>
    switch (outcome) {
      TripOutcome.arrived => l10n.tripArrived,
      TripOutcome.endedEarly => l10n.tripEndedEarly,
    };
