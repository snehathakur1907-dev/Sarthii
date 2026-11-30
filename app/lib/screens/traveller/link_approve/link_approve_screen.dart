import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../models/account_link.dart';
import '../../../providers/session_state.dart';
import '../../../routes/app_route_names.dart';
import '../../../services/account_link_service.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_radii.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_typography.dart';
import '../../../utils/link_labels.dart';
import '../../../widgets/inline_notice.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_screen_layout.dart';

/// Loads one request waiting for the signed-in traveller, or null.
Future<AccountLink?> findPendingRequest(BuildContext context, String linkId) {
  final account = context.read<SessionState>().account;
  if (account == null) return Future.value();
  return context
      .read<AccountLinkService>()
      .pendingForTraveller(account.id)
      .then((links) {
        for (final link in links) {
          if (link.id == linkId) return link;
        }
        return null;
      });
}

/// L06 "Approve caretaker?" (Figma `76:2708`): who is asking (name and
/// role), "Only approve someone you know", then Yes (to the sharing details,
/// T10), Decline or Back. Nothing is approved here; declining gives no
/// access.
class LinkApproveScreen extends StatefulWidget {
  const LinkApproveScreen({super.key, required this.linkId});

  final String linkId;

  @override
  State<LinkApproveScreen> createState() => _LinkApproveScreenState();
}

class _LinkApproveScreenState extends State<LinkApproveScreen> {
  Future<AccountLink?>? _link;
  var _declining = false;
  String? _notice;

  @override
  void didUpdateWidget(covariant LinkApproveScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.linkId != widget.linkId) {
      _link = findPendingRequest(context, widget.linkId)..ignore();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _link ??= findPendingRequest(context, widget.linkId);
  }

  Future<void> _decline() async {
    if (_declining) return;
    final l10n = AppLocalizations.of(context);
    final account = context.read<SessionState>().account;
    if (account == null) return;
    setState(() {
      _declining = true;
      _notice = null;
    });
    final result = await context.read<AccountLinkService>().decline(
      traveller: account,
      linkId: widget.linkId,
    );
    if (!mounted) return;
    if (result is LinkDeclined) {
      context.go(AppRoutePaths.travellerLinkDeclined, extra: result);
      return;
    }
    setState(() {
      _declining = false;
      _notice = result is LinkDecisionNotPending
          ? l10n.linkRequestGone
          : l10n.changeFailed;
    });
  }

  void _back() => context.canPop()
      ? context.pop()
      : context.go(AppRoutePaths.travellerProfile);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final back = SarthiButton(
      key: const Key('approve-back'),
      label: l10n.backToProfileAction,
      icon: Icons.arrow_back,
      variant: SarthiButtonVariant.secondary,
      onPressed: _back,
    );

    return FutureBuilder<AccountLink?>(
      future: _link,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return SarthiScreenLayout(
            title: l10n.approveCaretakerTitle,
            content: Semantics(
              liveRegion: true,
              child: Text(l10n.loadingMessage, style: AppTypography.body),
            ),
            actions: [back],
          );
        }
        final link = snapshot.data;
        if (snapshot.hasError || link == null) {
          return SarthiScreenLayout(
            title: l10n.approveCaretakerTitle,
            content: Text(
              snapshot.hasError ? l10n.loadFailed : l10n.linkRequestGone,
              key: const Key('approve-missing'),
              style: AppTypography.body,
            ),
            actions: [back],
          );
        }
        final name = linkCaretakerName(l10n, link);
        return SarthiScreenLayout(
          title: l10n.approveCaretakerTitle,
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MergeSemantics(
                child: Container(
                  key: const Key('approve-who'),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadii.card),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.accountNameRole(name, l10n.roleCaretakerLabel),
                        style: AppTypography.accountName,
                      ),
                      const SizedBox(height: AppSpacing.small),
                      Text(
                        l10n.approveCaretakerWants,
                        style: AppTypography.fieldValue,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.medium),
              Text(l10n.approveOnlyKnown, style: AppTypography.body),
              if (_notice case final notice?) ...[
                const SizedBox(height: AppSpacing.medium),
                InlineNotice(key: const Key('approve-notice'), message: notice),
              ],
            ],
          ),
          actions: [
            SarthiButton(
              key: const Key('approve-yes'),
              label: l10n.yesLinkAction,
              icon: Icons.check,
              onPressed: _declining
                  ? null
                  : () => context.push(
                      AppRoutePaths.travellerShareConsent(link.id),
                    ),
            ),
            SarthiButton(
              key: const Key('approve-decline'),
              label: l10n.declineRequestAction,
              icon: Icons.close,
              variant: SarthiButtonVariant.secondary,
              onPressed: _declining ? null : _decline,
            ),
            back,
          ],
        );
      },
    );
  }
}
