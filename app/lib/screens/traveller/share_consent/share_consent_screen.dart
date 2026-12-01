import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../constants/app_artwork.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../models/account_link.dart';
import '../../../providers/session_state.dart';
import '../../../routes/app_route_names.dart';
import '../../../services/account_link_service.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_typography.dart';
import '../../../utils/link_labels.dart';
import '../../../widgets/illustration_panel.dart';
import '../../../widgets/inline_notice.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_screen_layout.dart';
import '../link_approve/link_approve_screen.dart';

/// T10 "Share with `name`?" (Figma `1:589`): what the caretaker can and
/// cannot see, in short plain lines, before the traveller says yes. Only
/// "Yes, share" approves; "Not now" leaves the request waiting. L07 opens
/// only after the service confirms.
class ShareConsentScreen extends StatefulWidget {
  const ShareConsentScreen({super.key, required this.linkId});

  final String linkId;

  @override
  State<ShareConsentScreen> createState() => _ShareConsentScreenState();
}

class _ShareConsentScreenState extends State<ShareConsentScreen> {
  Future<AccountLink?>? _link;
  var _approving = false;
  String? _notice;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _link ??= findPendingRequest(context, widget.linkId);
  }

  Future<void> _approve() async {
    if (_approving) return;
    final l10n = AppLocalizations.of(context);
    final account = context.read<SessionState>().account;
    if (account == null) return;
    setState(() {
      _approving = true;
      _notice = null;
    });
    final result = await context.read<AccountLinkService>().approve(
      traveller: account,
      linkId: widget.linkId,
    );
    if (!mounted) return;
    if (result is LinkApproved) {
      context.go(AppRoutePaths.travellerLinked, extra: result);
      return;
    }
    setState(() {
      _approving = false;
      _notice = result is LinkDecisionNotPending
          ? l10n.linkRequestGone
          : l10n.changeFailed;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final notNow = SarthiButton(
      key: const Key('share-not-now'),
      label: l10n.notNowAction,
      icon: Icons.close,
      variant: SarthiButtonVariant.secondary,
      onPressed: () => context.canPop()
          ? context.pop()
          : context.go(AppRoutePaths.travellerProfile),
    );

    return FutureBuilder<AccountLink?>(
      future: _link,
      builder: (context, snapshot) {
        final link = snapshot.data;
        if (snapshot.connectionState != ConnectionState.done ||
            snapshot.hasError ||
            link == null) {
          final loading = snapshot.connectionState != ConnectionState.done;
          return SarthiScreenLayout(
            title: l10n.approveCaretakerTitle,
            content: Semantics(
              liveRegion: true,
              child: Text(
                loading
                    ? l10n.loadingMessage
                    : snapshot.hasError
                    ? l10n.loadFailed
                    : l10n.linkRequestGone,
                key: const Key('share-missing'),
                style: AppTypography.body,
              ),
            ),
            actions: [notNow],
          );
        }
        final name = linkCaretakerName(l10n, link);
        return SarthiScreenLayout(
          title: l10n.shareWithTitle(name),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const IllustrationPanel(
                artwork: AppArtwork.caretaker,
                decorative: true,
              ),
              const SizedBox(height: AppSpacing.section),
              Text(l10n.shareIntro(name), style: AppTypography.body),
              const SizedBox(height: AppSpacing.small),
              for (final item in [
                l10n.sharePlaces,
                l10n.shareTrips,
                l10n.shareJourney,
                l10n.shareAlerts,
              ])
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.small),
                  child: MergeSemantics(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.check_circle_outline,
                          color: AppColors.brand,
                        ),
                        const SizedBox(width: AppSpacing.small),
                        Expanded(child: Text(item, style: AppTypography.body)),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: AppSpacing.medium),
              Text(
                l10n.shareNot(name),
                key: const Key('share-not'),
                style: AppTypography.body,
              ),
              const SizedBox(height: AppSpacing.small),
              Text(l10n.shareStopLater, style: AppTypography.fieldValue),
              if (_notice case final notice?) ...[
                const SizedBox(height: AppSpacing.medium),
                InlineNotice(key: const Key('share-notice'), message: notice),
              ],
            ],
          ),
          actions: [
            SarthiButton(
              key: const Key('share-yes'),
              label: l10n.yesShareAction,
              icon: Icons.check,
              onPressed: _approving ? null : _approve,
            ),
            notNow,
          ],
        );
      },
    );
  }
}
