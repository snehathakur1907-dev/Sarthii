import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../models/linked_caretaker.dart';
import '../../../models/user_role.dart';
import '../../../providers/session_state.dart';
import '../../../routes/app_route_names.dart';
import '../../../services/caretaker_link_service.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_typography.dart';
import '../../../widgets/call_caretaker_button.dart';
import '../../../widgets/inline_notice.dart';
import '../../../widgets/linked_person_row.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_screen_layout.dart';

/// E03 "Your caretaker" (Figma `1:1680`): the caretakers really linked in
/// the shared link store (tap one for L08), a Call button using the number
/// they signed up with, and the sharing setting. Nothing here edits a
/// phone number or account; no sample contact is ever shown.
class TrustedCaretakersScreen extends StatefulWidget {
  const TrustedCaretakersScreen({super.key});

  @override
  State<TrustedCaretakersScreen> createState() =>
      _TrustedCaretakersScreenState();
}

class _TrustedCaretakersScreenState extends State<TrustedCaretakersScreen> {
  Future<List<LinkedCaretaker>>? _links;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _links ??= _load();
  }

  Future<List<LinkedCaretaker>> _load() {
    final id = context.read<SessionState>().account?.id ?? '';
    return context.read<CaretakerLinkService>().linkedCaretakers(id);
  }

  Future<void> _open(String location) async {
    await context.push(location);
    if (!mounted) return;
    final links = _load()..ignore();
    setState(() {
      _links = links;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SarthiScreenLayout(
      title: l10n.trustedCaretakersTitle,
      content: FutureBuilder<List<LinkedCaretaker>>(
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
                  key: const Key('caretakers-load-failed'),
                  message: l10n.loadFailed,
                ),
                const SizedBox(height: AppSpacing.medium),
                SarthiButton(
                  key: const Key('caretakers-retry'),
                  label: l10n.tryAgainAction,
                  icon: Icons.replay,
                  variant: SarthiButtonVariant.secondary,
                  onPressed: () => setState(() {
                    _links = _load()..ignore();
                  }),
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
                  key: ValueKey('trusted-${link.id}'),
                  name: link.name,
                  status: l10n.linkedStatus,
                  onTap: () => _open(AppRoutePaths.travellerCaretaker(link.id)),
                ),
                const SizedBox(height: AppSpacing.medium),
              ],
            ],
          );
        },
      ),
      actions: [
        const CallCaretakerButton(variant: SarthiButtonVariant.primary),
        SarthiButton(
          key: const Key('trusted-sharing'),
          label: l10n.sharingSettingsAction,
          icon: Icons.visibility_outlined,
          variant: SarthiButtonVariant.secondary,
          onPressed: () => context.push(AppRoutePaths.travellerSharingSettings),
        ),
        SarthiButton(
          key: const Key('trusted-back'),
          label: l10n.backAction,
          icon: Icons.arrow_back,
          variant: SarthiButtonVariant.secondary,
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(AppRoutePaths.settings(UserRole.traveller)),
        ),
      ],
    );
  }
}
