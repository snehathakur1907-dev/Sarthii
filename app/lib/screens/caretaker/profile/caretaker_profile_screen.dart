import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../models/account_link.dart';
import '../../../models/linked_traveller.dart';
import '../../../models/user_role.dart';
import '../../../providers/session_state.dart';
import '../../../routes/app_route_names.dart';
import '../../../services/account_link_service.dart';
import '../../../services/linked_traveller_service.dart';
import '../../../services/traveller_selection.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_typography.dart';
import '../../../utils/link_labels.dart';
import '../../../widgets/account_card.dart';
import '../../../widgets/edit_display_name_button.dart';
import '../../../widgets/inline_notice.dart';
import '../../../widgets/linked_person_row.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_screen_layout.dart';
import '../../common/sign_out/sign_out_screen.dart';

/// L02 "My profile" for the signed-in caretaker (Figma `76:2655`): name,
/// role and email or masked mobile (never a password), then the linked
/// travellers. Tapping a traveller opens L08 (support them or unlink). Link a
/// traveller opens L04; requests waiting for a traveller (or declined) are
/// listed and give no access; Settings is not ready yet (3H). The standard layout
/// keeps Listen and HELP, as on L01 (FD32).
class CaretakerProfileScreen extends StatefulWidget {
  const CaretakerProfileScreen({super.key});

  @override
  State<CaretakerProfileScreen> createState() => _CaretakerProfileScreenState();
}

class _CaretakerProfileScreenState extends State<CaretakerProfileScreen> {
  Future<List<LinkedTraveller>>? _travellers;
  Future<List<AccountLink>>? _sent;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _travellers ??= _load();
    _sent ??= _loadSent();
  }

  Future<List<AccountLink>> _loadSent() {
    final id = context.read<SessionState>().account?.id ?? '';
    return context.read<AccountLinkService>().requestsFromCaretaker(id);
  }

  Future<void> _linkTraveller() async {
    await context.push(AppRoutePaths.caretakerLink);
    if (!mounted) return;
    final sent = _loadSent()..ignore();
    setState(() {
      _sent = sent;
    });
  }

  Future<void> _cancelLinkRequest(AccountLink link) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.cancelLinkRequestTitle),
        content: Text(l10n.cancelLinkRequestMessage),
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.pop(dialogContext, false),
            icon: const Icon(Icons.undo),
            label: Text(l10n.keepRequestAction),
          ),
          TextButton.icon(
            key: const Key('confirm-cancel-link-request'),
            onPressed: () => Navigator.pop(dialogContext, true),
            icon: const Icon(Icons.close),
            label: Text(l10n.cancelAction),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final account = context.read<SessionState>().account;
    if (account == null) return;
    await context.read<AccountLinkService>().cancelRequest(
      caretaker: account,
      requestId: link.id,
    );
    if (!mounted) return;
    setState(() => _sent = _loadSent()..ignore());
  }

  Future<List<LinkedTraveller>> _load() => loadLinkedTravellers(
    context.read<SessionState>(),
    context.read<LinkedTravellerService>(),
  );

  void _retry() {
    final travellers = _load()..ignore();
    setState(() {
      _travellers = travellers;
    });
  }

  void _backToJourney() => context.canPop()
      ? context.pop()
      : context.go(AppRoutePaths.home(UserRole.caretaker));

  /// Back from L08 (perhaps after unlinking): show the links as they are.
  Future<void> _openTraveller(String travellerId) async {
    await context.push(AppRoutePaths.caretakerTraveller(travellerId));
    if (!mounted) return;
    final travellers = _load()..ignore();
    final sent = _loadSent()..ignore();
    setState(() {
      _travellers = travellers;
      _sent = sent;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final session = context.watch<SessionState>();
    final chosenId = session.selectedTraveller?.id;

    return SarthiScreenLayout(
      title: l10n.profileTitle,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AccountCard(
            key: const Key('profile-account'),
            account: session.account,
            roleLabel: l10n.roleCaretakerLabel,
          ),
          const SizedBox(height: AppSpacing.section),
          Semantics(
            header: true,
            child: Text(
              l10n.linkedTravellersTitle,
              style: AppTypography.sectionHeading,
            ),
          ),
          const SizedBox(height: AppSpacing.medium),
          FutureBuilder<List<LinkedTraveller>>(
            future: _travellers,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return Semantics(
                  liveRegion: true,
                  child: Text(l10n.loadingMessage, style: AppTypography.body),
                );
              }
              if (snapshot.hasError) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    InlineNotice(
                      key: const Key('travellers-load-failed'),
                      message: l10n.loadFailed,
                    ),
                    const SizedBox(height: AppSpacing.medium),
                    SarthiButton(
                      key: const Key('travellers-retry'),
                      label: l10n.tryAgainAction,
                      icon: Icons.replay,
                      variant: SarthiButtonVariant.secondary,
                      onPressed: _retry,
                    ),
                  ],
                );
              }
              final travellers = snapshot.data ?? const <LinkedTraveller>[];
              if (travellers.isEmpty) {
                return Text(
                  l10n.noLinkedTravellers,
                  key: const Key('no-linked-travellers'),
                  style: AppTypography.body,
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.chooseTravellerMessage,
                    style: AppTypography.fieldValue,
                  ),
                  for (final traveller in travellers) ...[
                    const SizedBox(height: AppSpacing.medium),
                    LinkedPersonRow(
                      key: ValueKey('linked-${traveller.id}'),
                      name: traveller.name,
                      status: traveller.id == chosenId
                          ? l10n.supportingNowStatus
                          : l10n.linkedStatus,
                      // L08: support this traveller or unlink (3F.2).
                      onTap: () => _openTraveller(traveller.id),
                    ),
                  ],
                ],
              );
            },
          ),
          // Requests waiting for the traveller, or declined; they give no
          // access (3F).
          FutureBuilder<List<AccountLink>>(
            future: _sent,
            builder: (context, snapshot) {
              final sent = snapshot.data ?? const <AccountLink>[];
              if (sent.isEmpty) return const SizedBox.shrink();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: AppSpacing.section),
                  Semantics(
                    header: true,
                    child: Text(
                      l10n.linkRequestsSentTitle,
                      style: AppTypography.sectionHeading,
                    ),
                  ),
                  for (final link in sent) ...[
                    const SizedBox(height: AppSpacing.medium),
                    LinkedPersonRow(
                      key: ValueKey('sent-${link.id}'),
                      name: linkTravellerName(l10n, link),
                      status: link.status == LinkStatus.declined
                          ? l10n.linkDeclinedStatus
                          : l10n.linkWaitingStatus,
                      onTap: link.status == LinkStatus.pending
                          ? () => _cancelLinkRequest(link)
                          : null,
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
      actions: [
        const EditDisplayNameButton(),
        SarthiButton(
          key: const Key('link-traveller'),
          label: l10n.linkTravellerAction,
          icon: Icons.person_add_alt,
          onPressed: _linkTraveller,
        ),
        SarthiButton(
          key: const Key('profile-settings'),
          label: l10n.settingsAction,
          icon: Icons.settings_outlined,
          variant: SarthiButtonVariant.secondary,
          onPressed: () =>
              context.push(AppRoutePaths.settings(UserRole.caretaker)),
        ),
        SarthiButton(
          key: const Key('sign-out'),
          label: l10n.signOutAction,
          icon: Icons.logout,
          variant: SarthiButtonVariant.secondary,
          onPressed: () => SignOutScreen.open(context, UserRole.caretaker),
        ),
        SarthiButton(
          key: const Key('profile-back'),
          label: l10n.backToJourneyAction,
          icon: Icons.arrow_back,
          variant: SarthiButtonVariant.secondary,
          onPressed: _backToJourney,
        ),
      ],
    );
  }
}
