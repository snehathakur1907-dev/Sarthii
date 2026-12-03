import '../models/caretaker_alert.dart';
import 'alert_service.dart';
import 'caretaker_link_service.dart';

sealed class HelpRequestResult {
  const HelpRequestResult();
}

/// The alert service accepted the request; linked caretakers can see it in
/// Sarthi. Nothing is sent outside the app.
final class HelpRequestSent extends HelpRequestResult {
  const HelpRequestSent();
}

/// No caretaker is linked now, so nothing was sent.
final class HelpRequestNoCaretaker extends HelpRequestResult {
  const HelpRequestNoCaretaker();
}

final class HelpRequestFailed extends HelpRequestResult {
  const HelpRequestFailed();
}

/// Sends a traveller's help request (3H.1) through the existing alert
/// service, after checking the link store again. [lastStep] is included
/// only when the caller has the traveller's consent (sharing on, or the
/// traveller chose to include it).
Future<HelpRequestResult> requestHelp({
  required CaretakerLinkService links,
  required AlertService alerts,
  required String travellerId,
  required AlertKind kind,
  String? lastStep,
}) async {
  try {
    if ((await links.linkedCaretakers(travellerId)).isEmpty) {
      return const HelpRequestNoCaretaker();
    }
    await alerts.raise(
      travellerId: travellerId,
      kind: kind,
      lastStep: lastStep,
      shareContact: true,
    );
    return const HelpRequestSent();
  } on Exception {
    return const HelpRequestFailed();
  }
}
