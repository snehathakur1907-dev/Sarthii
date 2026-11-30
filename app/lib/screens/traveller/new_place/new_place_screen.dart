import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../constants/app_artwork.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../models/user_role.dart';
import '../../../routes/app_route_names.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/status_message_layout.dart';

/// N01 "Choose a new place" (Figma `1:686`). Figma's "Library" is a sample
/// place (FD23); "Ask your caretaker to add a place" opens N02.
class NewPlaceScreen extends StatelessWidget {
  const NewPlaceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return StatusMessageLayout(
      title: l10n.newPlaceTitle,
      artwork: AppArtwork.place,
      message: l10n.newPlaceMessage,
      actions: [
        SarthiButton(
          key: const Key('ask-caretaker-place'),
          label: l10n.askCaretakerPlaceAction,
          icon: Icons.add_location_alt_outlined,
          onPressed: () => context.push(AppRoutePaths.travellerPlaceRequest),
        ),
        SarthiButton(
          key: const Key('new-place-back'),
          label: l10n.backAction,
          icon: Icons.arrow_back,
          variant: SarthiButtonVariant.secondary,
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(AppRoutePaths.home(UserRole.traveller)),
        ),
      ],
    );
  }
}
