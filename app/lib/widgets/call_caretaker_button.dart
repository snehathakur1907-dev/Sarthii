import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/linked_caretaker.dart';
import '../providers/session_state.dart';
import '../routes/app_route_names.dart';
import '../services/caretaker_link_service.dart';
import 'sarthi_button.dart';

/// "Call `name`" (or "Call a caretaker" when several are linked) for the
/// signed-in traveller; nothing when no caretaker is linked (3H.2).
class CallCaretakerButton extends StatelessWidget {
  const CallCaretakerButton({
    super.key,
    this.variant = SarthiButtonVariant.secondary,
  });

  final SarthiButtonVariant variant;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final id = context.select<SessionState, String>((s) => s.account?.id ?? '');
    return FutureBuilder<List<LinkedCaretaker>>(
      future: context.read<CaretakerLinkService>().linkedCaretakers(id),
      builder: (context, snapshot) {
        final caretakers = snapshot.data ?? const <LinkedCaretaker>[];
        if (caretakers.isEmpty) return const SizedBox.shrink();
        final one = caretakers.length == 1 ? caretakers.single : null;
        return SarthiButton(
          key: const Key('call-caretaker'),
          label: one == null
              ? l10n.callCaretakerChoose
              : l10n.callTravellerAction(one.name),
          icon: Icons.phone_outlined,
          variant: variant,
          onPressed: () => context.push(
            one == null
                ? AppRoutePaths.travellerCall
                : AppRoutePaths.travellerCallCaretaker(one.id),
          ),
        );
      },
    );
  }
}
