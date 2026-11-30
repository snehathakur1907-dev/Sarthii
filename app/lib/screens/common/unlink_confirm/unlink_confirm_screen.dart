import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../models/user_role.dart';
import '../../../providers/session_state.dart';
import '../../../routes/app_route_names.dart';
import '../../../services/account_link_service.dart';
import '../../../services/connected_accounts.dart';
import '../../../theme/app_typography.dart';
import '../../../widgets/inline_notice.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_screen_layout.dart';
import '../../../widgets/status_message_layout.dart';

/// "Unlink `name`?" — explicit confirmation in the X02 layout, safe choice
/// first (Keep link). It says in plain words what stops and what is kept.
/// The result screen opens only after the service ended the link; a
/// caretaker's choice of that traveller is dropped at once (FD37).
class UnlinkConfirmScreen extends StatefulWidget {
  const UnlinkConfirmScreen({
    super.key,
    required this.role,
    required this.otherId,
  });

  final UserRole role;
  final String otherId;

  @override
  State<UnlinkConfirmScreen> createState() => _UnlinkConfirmScreenState();
}

class _UnlinkConfirmScreenState extends State<UnlinkConfirmScreen> {
  Future<ConnectedAccount?>? _other;
  var _unlinking = false;
  String? _notice;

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

  Future<void> _unlink(String name) async {
    if (_unlinking) return;
    final l10n = AppLocalizations.of(context);
    final session = context.read<SessionState>();
    final account = session.account;
    if (account == null) return;
    setState(() {
      _unlinking = true;
      _notice = null;
    });
    final result = await context.read<AccountLinkService>().unlink(
      account: account,
      otherId: widget.otherId,
    );
    if (!mounted) return;
    if (result is Unlinked) {
      if (widget.role == UserRole.caretaker) {
        session.travellerAccessLost(travellerId: widget.otherId);
      }
      context.go(AppRoutePaths.unlinked(widget.role), extra: name);
      return;
    }
    setState(() {
      _unlinking = false;
      _notice = result is UnlinkNotLinked
          ? l10n.accountNoLongerLinked
          : l10n.changeFailed;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final keep = SarthiButton(
      key: const Key('keep-link'),
      label: l10n.keepLinkAction,
      icon: Icons.undo,
      onPressed: _unlinking
          ? null
          : () => context.canPop()
                ? context.pop()
                : context.go(AppRoutePaths.profile(widget.role)),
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
            content: Text(
              loading
                  ? l10n.loadingMessage
                  : snapshot.hasError
                  ? l10n.loadFailed
                  : l10n.accountNoLongerLinked,
              key: const Key('unlink-missing'),
              style: AppTypography.body,
            ),
            actions: [keep],
          );
        }
        final isCaretaker = widget.role == UserRole.caretaker;
        final name = other.name.trim().isEmpty
            ? (isCaretaker ? l10n.roleTravellerLabel : l10n.roleCaretakerLabel)
            : other.name.trim();
        return StatusMessageLayout(
          title: l10n.unlinkTitle(name),
          message: isCaretaker
              ? l10n.unlinkCaretakerMessage(name)
              : l10n.unlinkTravellerMessage(name),
          footer: _notice == null
              ? null
              : InlineNotice(
                  key: const Key('unlink-notice'),
                  message: _notice!,
                ),
          actions: [
            keep,
            SarthiButton(
              key: const Key('confirm-unlink'),
              label: l10n.unlinkConfirmAction,
              icon: Icons.link_off,
              variant: SarthiButtonVariant.secondary,
              onPressed: _unlinking ? null : () => _unlink(name),
            ),
          ],
        );
      },
    );
  }
}
