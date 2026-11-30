import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../models/user_role.dart';
import '../../../providers/session_state.dart';
import '../../../routes/app_route_names.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_typography.dart';
import '../../../widgets/menu_row.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_screen_layout.dart';

/// C07 "Caretaker tools" (Figma `1:2184`, titled "Caregiver tools" there;
/// FD22) for the chosen traveller, as menu rows: Call (opens the phone
/// app, 3H.2), Journey history (C17), Place requests and Settings (not
/// ready until 3H). The router only opens this screen while a linked traveller is
/// chosen.
class CaretakerToolsScreen extends StatelessWidget {
  const CaretakerToolsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final traveller = context.select<SessionState, String>(
      (session) => session.selectedTraveller?.name ?? '',
    );

    final rows = [
      MenuRow(
        key: const Key('tool-call'),
        icon: Icons.phone_outlined,
        label: l10n.callTravellerAction(traveller),
        onTap: () => context.push(AppRoutePaths.caretakerCall),
      ),
      MenuRow(
        key: const Key('tool-history'),
        icon: Icons.history,
        label: l10n.journeyHistoryAction,
        onTap: () => context.push(AppRoutePaths.caretakerHistory),
      ),
      MenuRow(
        key: const Key('tool-requests'),
        icon: Icons.add_location_alt_outlined,
        label: l10n.placeRequestsAction,
        onTap: () => context.push(AppRoutePaths.caretakerRequests),
      ),
      MenuRow(
        key: const Key('tool-settings'),
        icon: Icons.settings_outlined,
        label: l10n.settingsAction,
        onTap: () => context.push(AppRoutePaths.settings(UserRole.caretaker)),
      ),
    ];

    return SarthiScreenLayout(
      title: l10n.caretakerToolsTitle,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.toolsForTraveller(traveller),
            key: const Key('tools-for'),
            style: AppTypography.body,
          ),
          for (final row in rows) ...[
            const SizedBox(height: AppSpacing.medium),
            row,
          ],
        ],
      ),
      actions: [
        SarthiButton(
          key: const Key('tools-back'),
          label: l10n.backAction,
          icon: Icons.arrow_back,
          variant: SarthiButtonVariant.secondary,
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(AppRoutePaths.home(UserRole.caretaker)),
        ),
      ],
    );
  }
}
