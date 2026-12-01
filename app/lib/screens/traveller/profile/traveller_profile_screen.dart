import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../models/account_link.dart';
import '../../../models/linked_caretaker.dart';
import '../../../models/user_role.dart';
import '../../../providers/session_state.dart';
import '../../../routes/app_route_names.dart';
import '../../../services/account_link_service.dart';
import '../../../services/caretaker_link_service.dart';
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

/// L01 "My profile" (Figma `76:2636`) for the signed-in traveller: name,
/// role and the email or masked mobile they signed in with (never a
/// password), caretakers waiting for an answer (tap to answer, L06),
/// linked caretakers from the shared link store, then Link a caretaker
/// (L03), Settings (3H), Sign out and Back to home. It uses the
/// standard layout so HELP stays visible (FD32).
class TravellerProfileScreen extends StatefulWidget {
  const TravellerProfileScreen({super.key});

  @override
  State<TravellerProfileScreen> createState() => _TravellerProfileScreenState();
}

class _TravellerProfileScreenState extends State<TravellerProfileScreen> {
  Future<List<LinkedCaretaker>>? _links;
  Future<List<AccountLink>>? _requests;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _links ??= _load();
    _requests ??= _loadRequests();
  }

  Future<List<AccountLink>> _loadRequests() {
    final id = context.read<SessionState>().account?.id ?? '';
    return context.read<AccountLinkService>().pendingForTraveller(id);
  }

  /// After linking screens, show the links and requests as they are now.
  Future<void> _open(String location) async {
    await context.push(location);
    if (!mounted) return;
    final links = _load()..ignore();
    final requests = _loadRequests()..ignore();
    setState(() {
      _links = links;
      _requests = requests;
    });
  }

  Future<List<LinkedCaretaker>> _load() {
    final id = context.read<SessionState>().account?.id ?? '';
    return context.read<CaretakerLinkService>().linkedCaretakers(id);
  }

  void _retry() {
    final links = _load()..ignore();
    setState(() {
      _links = links;
    });
  }

  void _home() => context.canPop()
      ? context.pop()
      : context.go(AppRoutePaths.home(UserRole.traveller));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final account = context.watch<SessionState>().account;

    return SarthiScreenLayout(
      title: l10n.profileTitle,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AccountCard(
            key: const Key('profile-account'),
            account: account,
            roleLabel: l10n.roleTravellerLabel,
          ),
          // Caretakers waiting for an answer (3F); none is approved here.
          FutureBuilder<List<AccountLink>>(
            future: _requests,
            builder: (context, snapshot) {
              final requests = snapshot.data ?? const <AccountLink>[];
              if (requests.isEmpty) return const SizedBox.shrink();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: AppSpacing.section),
                  Semantics(
                    header: true,
                    child: Text(
                      l10n.linkRequestsTitle,
                      style: AppTypography.sectionHeading,
                    ),
                  ),
                  for (final link in requests) ...[
                    const SizedBox(height: AppSpacing.medium),
                    LinkedPersonRow(
                      key: ValueKey('link-request-${link.id}'),
                      name: linkCaretakerName(l10n, link),
                      status: l10n.linkRequestRowStatus,
                      onTap: () =>
                          _open(AppRoutePaths.travellerLinkRequest(link.id)),
                    ),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: AppSpacing.section),
          Semantics(
            header: true,
            child: Text(
              l10n.linkedCaretakersTitle,
              style: AppTypography.sectionHeading,
            ),
          ),
          const SizedBox(height: AppSpacing.medium),
          FutureBuilder<List<LinkedCaretaker>>(
            future: _links,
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
                      key: const Key('links-load-failed'),
                      message: l10n.loadFailed,
                    ),
                    const SizedBox(height: AppSpacing.medium),
                    SarthiButton(
                      key: const Key('links-retry'),
                      label: l10n.tryAgainAction,
                      icon: Icons.replay,
                      variant: SarthiButtonVariant.secondary,
                      onPressed: _retry,
                    ),
                  ],
                );
              }
              final links = snapshot.data ?? const <LinkedCaretaker>[];
              if (links.isEmpty) {
                return Text(
                  l10n.noLinkedCaretakers,
                  key: const Key('no-linked-caretakers'),
                  style: AppTypography.body,
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final link in links) ...[
                    LinkedPersonRow(
                      key: ValueKey('linked-${link.id}'),
                      name: link.name,
                      status: l10n.linkedStatus,
                      // L08: see what they can see, or unlink (3F.2).
                      onTap: () =>
                          _open(AppRoutePaths.travellerCaretaker(link.id)),
                    ),
                    const SizedBox(height: AppSpacing.medium),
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
          key: const Key('link-caretaker'),
          label: l10n.linkCaretakerAction,
          icon: Icons.person_add_alt,
          onPressed: () => _open(AppRoutePaths.travellerLink),
        ),
        SarthiButton(
          key: const Key('profile-settings'),
          label: l10n.settingsAction,
          icon: Icons.settings_outlined,
          variant: SarthiButtonVariant.secondary,
          onPressed: () =>
              context.push(AppRoutePaths.settings(UserRole.traveller)),
        ),
        // E07 confirmation; during a trip, the end-trip one (3G.3).
        SarthiButton(
          key: const Key('sign-out'),
          label: l10n.signOutAction,
          icon: Icons.logout,
          variant: SarthiButtonVariant.secondary,
          onPressed: () => SignOutScreen.open(context, UserRole.traveller),
        ),
        SarthiButton(
          key: const Key('profile-home'),
          label: l10n.backToHomeAction,
          icon: Icons.home_outlined,
          variant: SarthiButtonVariant.secondary,
          onPressed: _home,
        ),
      ],
    );
  }
}
