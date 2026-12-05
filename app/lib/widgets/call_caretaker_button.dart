import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/linked_caretaker.dart';
import '../models/signed_in_account.dart';
import '../providers/session_state.dart';
import '../routes/app_route_names.dart';
import '../services/account_link_service.dart';
import '../services/caretaker_link_service.dart';
import 'sarthi_button.dart';

Future<List<LinkedCaretaker>> loadCallableCaretakers({
  required SignedInAccount account,
  required CaretakerLinkService caretakerLinks,
  required AccountLinkService accountLinks,
}) async {
  final caretakers = await caretakerLinks.linkedCaretakers(account.id);
  final contacts = await Future.wait(
    caretakers.map(
      (caretaker) =>
          accountLinks.contactFor(account: account, otherId: caretaker.id),
    ),
  );
  return [
    for (var index = 0; index < caretakers.length; index += 1)
      if (contacts[index] is ContactNumber) caretakers[index],
  ];
}

/// "Call `name`" (or "Call a caretaker" when several are callable) for the
/// signed-in traveller; nothing when no linked caretaker has a saved number.
class CallCaretakerButton extends StatelessWidget {
  const CallCaretakerButton({
    super.key,
    this.variant = SarthiButtonVariant.secondary,
  });

  final SarthiButtonVariant variant;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final account = context.select<SessionState, SignedInAccount?>(
      (s) => s.account,
    );
    if (account == null) return const SizedBox.shrink();
    return FutureBuilder<List<LinkedCaretaker>>(
      future: loadCallableCaretakers(
        account: account,
        caretakerLinks: context.read<CaretakerLinkService>(),
        accountLinks: context.read<AccountLinkService>(),
      ),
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
