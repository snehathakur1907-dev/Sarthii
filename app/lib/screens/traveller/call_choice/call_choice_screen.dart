import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../models/linked_caretaker.dart';
import '../../../models/signed_in_account.dart';
import '../../../models/user_role.dart';
import '../../../providers/session_state.dart';
import '../../../routes/app_route_names.dart';
import '../../../services/account_link_service.dart';
import '../../../services/caretaker_link_service.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_typography.dart';
import '../../../widgets/menu_row.dart';
import '../../../widgets/call_caretaker_button.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_screen_layout.dart';

/// "Call a caretaker" when several are linked: one row per caretaker.
class CallChoiceScreen extends StatelessWidget {
  const CallChoiceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final account = context.select<SessionState, SignedInAccount?>(
      (s) => s.account,
    );
    return FutureBuilder<List<LinkedCaretaker>>(
      future: account == null
          ? Future.value(const <LinkedCaretaker>[])
          : loadCallableCaretakers(
              account: account,
              caretakerLinks: context.read<CaretakerLinkService>(),
              accountLinks: context.read<AccountLinkService>(),
            ),
      builder: (context, snapshot) {
        final caretakers = snapshot.data ?? const <LinkedCaretaker>[];
        return SarthiScreenLayout(
          title: l10n.callCaretakerChoose,
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                caretakers.isEmpty && snapshot.hasData
                    ? l10n.helpNoCaretaker
                    : l10n.chooseCaretakerToCall,
                style: AppTypography.body,
              ),
              for (final caretaker in caretakers) ...[
                const SizedBox(height: AppSpacing.medium),
                MenuRow(
                  key: ValueKey('call-${caretaker.id}'),
                  icon: Icons.phone_outlined,
                  label: l10n.callTravellerAction(caretaker.name),
                  onTap: () => context.push(
                    AppRoutePaths.travellerCallCaretaker(caretaker.id),
                  ),
                ),
              ],
            ],
          ),
          actions: [
            SarthiButton(
              key: const Key('call-choice-back'),
              label: l10n.backAction,
              icon: Icons.arrow_back,
              variant: SarthiButtonVariant.secondary,
              onPressed: () => context.canPop()
                  ? context.pop()
                  : context.go(AppRoutePaths.home(UserRole.traveller)),
            ),
          ],
        );
      },
    );
  }
}
