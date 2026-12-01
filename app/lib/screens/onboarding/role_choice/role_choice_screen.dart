import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../routes/app_route_names.dart';
import '../../../widgets/role_selection_cards.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_screen_layout.dart';

/// S02 — "Who are you?" (Figma `1:208`). The cards and the two buttons lead
/// to the same places, as in the design.
class RoleChoiceScreen extends StatelessWidget {
  const RoleChoiceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    void traveller() => context.push(AppRoutePaths.travellerSignIn);
    void caretaker() => context.push(AppRoutePaths.caretakerSignIn);

    return SarthiScreenLayout(
      title: l10n.roleChoiceTitle,
      // Listen (TTS) and HELP arrive in 3H; until then they are disabled.
      content: RoleSelectionCards(
        onTraveller: traveller,
        onCaretaker: caretaker,
      ),
      actions: [
        SarthiButton(
          key: const Key('role-travelling-action'),
          label: l10n.iAmTravellingAction,
          icon: Icons.directions_walk,
          onPressed: traveller,
        ),
        SarthiButton(
          key: const Key('role-caretaker-action'),
          label: l10n.iAmCaretakerAction,
          icon: Icons.family_restroom,
          variant: SarthiButtonVariant.secondary,
          onPressed: caretaker,
        ),
        SarthiButton(
          key: const Key('role-back'),
          label: l10n.backAction,
          icon: Icons.arrow_back,
          variant: SarthiButtonVariant.secondary,
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(AppRoutePaths.welcome),
        ),
      ],
    );
  }
}
