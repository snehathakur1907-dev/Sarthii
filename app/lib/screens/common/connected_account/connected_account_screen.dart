import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../models/linked_traveller.dart';
import '../../../models/user_role.dart';
import '../../../providers/session_state.dart';
import '../../../routes/app_route_names.dart';
import '../../../services/account_link_service.dart';
import '../../../services/connected_accounts.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_radii.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_typography.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_screen_layout.dart';

/// L08 connected account (Figma `77:2691`, "Maya's account"), for both
/// roles: the linked person's name and role, that they are linked, what the
/// caretaker can see, and Unlink. A caretaker also has "Support `name`",
/// which chooses that traveller and opens C06. The link is read fresh, so a
/// removed link shows "This account is no longer linked" (FD37).
class ConnectedAccountScreen extends StatefulWidget {
  const ConnectedAccountScreen({
    super.key,
    required this.role,
    required this.otherId,
  });

  /// The signed-in account's role; the other side has the other role.
  final UserRole role;
  final String otherId;

  @override
  State<ConnectedAccountScreen> createState() => _ConnectedAccountScreenState();
}

class _ConnectedAccountScreenState extends State<ConnectedAccountScreen> {
  Future<ConnectedAccount?>? _other;

  @override
  void didUpdateWidget(covariant ConnectedAccountScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.otherId != widget.otherId) _other = _load()..ignore();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _other ??= _load();
  }

  Future<ConnectedAccount?> _load() async {
    final account = context.read<SessionState>().account;
    if (account == null) return null;
    return findConnectedAccount(
      context.read<AccountLinkService>(),
      account,
      widget.otherId,
    );
  }

  /// Back from the unlink screens: show the link as it is now.
  Future<void> _open(String location) async {
    await context.push(location);
    if (!mounted) return;
    final other = _load()..ignore();
    setState(() {
      _other = other;
    });
  }

  void _back() => context.canPop()
      ? context.pop()
      : context.go(AppRoutePaths.profile(widget.role));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isCaretaker = widget.role == UserRole.caretaker;
    final chosenId = context.select<SessionState, String?>(
      (s) => s.selectedTraveller?.id,
    );
    final back = SarthiButton(
      key: const Key('connected-back'),
      label: l10n.backToProfileAction,
      icon: Icons.arrow_back,
      variant: SarthiButtonVariant.secondary,
      onPressed: _back,
    );

    return FutureBuilder<ConnectedAccount?>(
      future: _other,
      builder: (context, snapshot) {
        final other = snapshot.data;
        if (snapshot.connectionState != ConnectionState.done ||
            snapshot.hasError ||
            other == null) {
          final loading = snapshot.connectionState != ConnectionState.done;
          return SarthiScreenLayout(
            title: l10n.profileTitle,
            content: Semantics(
              liveRegion: true,
              child: Text(
                loading
                    ? l10n.loadingMessage
                    : snapshot.hasError
                    ? l10n.loadFailed
                    : l10n.accountNoLongerLinked,
                key: const Key('connected-missing'),
                style: AppTypography.body,
              ),
            ),
            actions: [back],
          );
        }

        final name = other.name.trim().isEmpty
            ? (isCaretaker ? l10n.roleTravellerLabel : l10n.roleCaretakerLabel)
            : other.name.trim();
        final otherRole = isCaretaker
            ? l10n.roleTravellerLabel
            : l10n.roleCaretakerLabel;
        return SarthiScreenLayout(
          title: l10n.accountOfTitle(name),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MergeSemantics(
                child: Container(
                  key: const Key('connected-card'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 20,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadii.card),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.accountNameRole(name, otherRole),
                        style: AppTypography.accountName,
                      ),
                      const SizedBox(height: AppSpacing.small),
                      Text(
                        isCaretaker && chosenId == other.id
                            ? l10n.supportingNowStatus
                            : l10n.linkedToYou,
                        style: AppTypography.fieldValue,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.medium),
              Text(
                isCaretaker ? l10n.youCanSee(name) : l10n.caretakerCanSee(name),
                style: AppTypography.body,
              ),
            ],
          ),
          actions: [
            if (isCaretaker)
              SarthiButton(
                key: const Key('connected-support'),
                label: l10n.supportTravellerAction(name),
                icon: Icons.route_outlined,
                onPressed: () {
                  // From this caretaker's own active links only.
                  context.read<SessionState>().selectTraveller(
                    LinkedTraveller(id: other.id, name: other.name),
                  );
                  context.go(AppRoutePaths.home(UserRole.caretaker));
                },
              ),
            SarthiButton(
              key: const Key('connected-unlink'),
              label: l10n.unlinkAction(name),
              icon: Icons.link_off,
              variant: SarthiButtonVariant.secondary,
              onPressed: () =>
                  _open(AppRoutePaths.unlink(widget.role, other.id)),
            ),
            back,
          ],
        );
      },
    );
  }
}
