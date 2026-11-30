import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../models/account_link.dart';
import '../../../providers/session_state.dart';
import '../../../routes/app_route_names.dart';
import '../../../services/account_link_service.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_typography.dart';
import '../../../utils/link_labels.dart';
import '../../../utils/trip_format.dart';
import '../../../widgets/code_display.dart';
import '../../../widgets/inline_notice.dart';
import '../../../widgets/linked_person_row.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_screen_layout.dart';

typedef _LinkState = ({LinkCode? code, List<AccountLink> requests});

/// L03 "Link a caretaker" (Figma `76:2674`): the traveller's temporary,
/// single-use code with when it stops working, and any caretakers waiting
/// for an answer (tap to answer, L06). A code is made on first visit;
/// "Make a new code" replaces it. Figma's "Share code" and "Demo code" are
/// not used: the code is read out or shown, and nothing is sent (FD36).
class LinkCodeScreen extends StatefulWidget {
  const LinkCodeScreen({super.key});

  @override
  State<LinkCodeScreen> createState() => _LinkCodeScreenState();
}

class _LinkCodeScreenState extends State<LinkCodeScreen> {
  Future<_LinkState>? _state;
  var _making = false;

  /// The last request for a new code was refused for too many tries.
  var _limited = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _state ??= _load(makeIfMissing: true);
  }

  Future<_LinkState> _load({bool makeIfMissing = false}) async {
    final account = context.read<SessionState>().account;
    final links = context.read<AccountLinkService>();
    if (account == null) return (code: null, requests: const <AccountLink>[]);
    var code = await links.currentCode(account.id);
    if (code == null && makeIfMissing) {
      final made = await links.createCode(account);
      if (made is LinkCodeCreated) code = made.code;
      _limited = made is LinkCodeRateLimited;
    }
    final requests = await links.pendingForTraveller(account.id);
    return (code: code, requests: requests);
  }

  Future<void> _newCode() async {
    if (_making) return;
    final account = context.read<SessionState>().account;
    if (account == null) return;
    setState(() {
      _making = true;
    });
    final made = await context.read<AccountLinkService>().createCode(account);
    if (!mounted) return;
    final state = _load()..ignore();
    setState(() {
      _making = false;
      _limited = made is LinkCodeRateLimited;
      _state = state;
    });
  }

  Future<void> _answer(AccountLink link) async {
    await context.push(AppRoutePaths.travellerLinkRequest(link.id));
    if (!mounted) return;
    final state = _load()..ignore();
    setState(() {
      _state = state;
    });
  }

  void _back() => context.canPop()
      ? context.pop()
      : context.go(AppRoutePaths.travellerProfile);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final localOnly = context.read<AccountLinkService>().isLocalOnly;

    return FutureBuilder<_LinkState>(
      future: _state,
      builder: (context, snapshot) {
        final Widget body;
        var codeExpired = false;
        if (snapshot.connectionState != ConnectionState.done) {
          body = Semantics(
            liveRegion: true,
            child: Text(l10n.loadingMessage, style: AppTypography.body),
          );
        } else if (snapshot.hasError) {
          body = InlineNotice(
            key: const Key('link-code-failed'),
            message: l10n.loadFailed,
          );
        } else {
          final (:code, :requests) = snapshot.data!;
          final expired = code == null || code.isExpired(DateTime.now());
          codeExpired = expired;
          body = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.linkCodeIntro, style: AppTypography.body),
              const SizedBox(height: AppSpacing.medium),
              if (expired)
                InlineNotice(
                  key: const Key('link-code-expired'),
                  message: l10n.linkCodeExpired,
                )
              else
                CodeDisplay(
                  key: const Key('link-code'),
                  label: l10n.linkCodeLabel,
                  code: code.code,
                  note: l10n.linkCodeWorksUntil(
                    tripTime(locale, code.expiresAt),
                  ),
                ),
              if (_limited) ...[
                const SizedBox(height: AppSpacing.medium),
                InlineNotice(
                  key: const Key('link-code-limited'),
                  message: l10n.apiErrorTooManyTries,
                ),
              ],
              const SizedBox(height: AppSpacing.medium),
              Text(l10n.linkCodeExplain, style: AppTypography.fieldValue),
              if (localOnly) ...[
                const SizedBox(height: AppSpacing.medium),
                InlineNotice(
                  key: const Key('link-local-only'),
                  message: l10n.linkLocalOnly,
                ),
              ],
              if (requests.isNotEmpty) ...[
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
                    onTap: () => _answer(link),
                  ),
                ],
              ],
            ],
          );
        }

        return SarthiScreenLayout(
          title: l10n.linkCaretakerAction,
          content: body,
          actions: [
            SarthiButton(
              key: const Key('new-code'),
              label: l10n.newCodeAction,
              icon: Icons.refresh,
              // The main action only when the old code no longer works.
              variant: codeExpired
                  ? SarthiButtonVariant.primary
                  : SarthiButtonVariant.secondary,
              onPressed: _making ? null : _newCode,
            ),
            SarthiButton(
              key: const Key('link-code-back'),
              label: l10n.backToProfileAction,
              icon: Icons.arrow_back,
              variant: SarthiButtonVariant.secondary,
              onPressed: _back,
            ),
          ],
        );
      },
    );
  }
}
