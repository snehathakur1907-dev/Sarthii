import '../l10n/generated/app_localizations.dart';
import '../models/journey_snapshot.dart';

/// C06/C08 headline for a shared journey, in words the traveller's own
/// reports support ("said they arrived", never "arrived").
String journeyHeadline(
  AppLocalizations l10n,
  JourneySnapshot journey,
  String name,
) => switch (journey.status) {
  JourneyStatus.active => l10n.onJourneyTo(journey.toName),
  JourneyStatus.paused => l10n.journeyPausedStatus(name),
  JourneyStatus.delayed => l10n.journeyDelayedStatus(name),
  JourneyStatus.ended => l10n.journeyEndedStatus(name),
  JourneyStatus.arrived => l10n.journeyArrivedStatus(name, journey.toName),
};

/// "A → B", or just the destination when the start is not known.
String journeyRoute(AppLocalizations l10n, String from, String to) =>
    from.trim().isEmpty ? to : l10n.tripRoute(from, to);
