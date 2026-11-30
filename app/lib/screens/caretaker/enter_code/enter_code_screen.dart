import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../providers/session_state.dart';
import '../../../routes/app_route_names.dart';
import '../../../services/account_link_service.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_typography.dart';
import '../../../widgets/inline_notice.dart';
import '../../../widgets/labelled_text_field.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_screen_layout.dart';

/// L04 "Link a traveller" (Figma `76:2688`): the caretaker types the
/// traveller's code and sends a link request. Wrong, expired, used and
/// duplicate codes are explained on the field. L05 opens only when the
/// service created the request, which gives no access until the traveller
/// approves. Figma's "Demo code: SAR-4827" is not shown.
class EnterCodeScreen extends StatefulWidget {
  const EnterCodeScreen({super.key});

  @override
  State<EnterCodeScreen> createState() => _EnterCodeScreenState();
}

class _EnterCodeScreenState extends State<EnterCodeScreen> {
  final _code = TextEditingController();
  String? _error;
  var _sending = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_sending) return;
    final l10n = AppLocalizations.of(context);
    final account = context.read<SessionState>().account;
    if (account == null) return;
    if (_code.text.trim().isEmpty) {
      setState(() => _error = l10n.linkCodeMissing);
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    final result = await context.read<AccountLinkService>().requestLink(
      caretaker: account,
      code: _code.text,
    );
    if (!mounted) return;
    if (result is LinkRequestSent) {
      // Replaces L04 so Back cannot send the request again.
      context.pushReplacement(AppRoutePaths.caretakerLinkSent, extra: result);
      return;
    }
    setState(() {
      _sending = false;
      _error = switch (result) {
        LinkCodeInvalid() => l10n.linkCodeInvalid,
        LinkCodeExpired() => l10n.linkCodeExpiredError,
        LinkCodeAlreadyUsed() => l10n.linkCodeUsed,
        LinkAlreadyPending(:final travellerName) => l10n.linkAlreadyPending(
          travellerName.isEmpty ? l10n.roleTravellerLabel : travellerName,
        ),
        LinkAlreadyActive(:final travellerName) => l10n.linkAlreadyActive(
          travellerName.isEmpty ? l10n.roleTravellerLabel : travellerName,
        ),
        LinkRequestNotAllowed() => l10n.linkNotAllowed,
        LinkRequestRateLimited() => l10n.apiErrorTooManyTries,
        _ => l10n.changeFailed,
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final localOnly = context.read<AccountLinkService>().isLocalOnly;
    return SarthiScreenLayout(
      title: l10n.linkTravellerAction,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.enterCodeIntro, style: AppTypography.body),
          const SizedBox(height: AppSpacing.section),
          LabelledTextField(
            key: const Key('link-code-field'),
            label: l10n.linkCodeFieldLabel,
            hint: 'SAR-ABCD-1234',
            controller: _code,
            errorText: _error,
            textInputAction: TextInputAction.send,
            onSubmitted: (_) => _send(),
          ),
          if (localOnly) ...[
            const SizedBox(height: AppSpacing.medium),
            InlineNotice(
              key: const Key('link-local-only'),
              message: l10n.linkLocalOnly,
            ),
          ],
        ],
      ),
      actions: [
        SarthiButton(
          key: const Key('send-link-request'),
          label: l10n.sendLinkRequestAction,
          icon: Icons.send_outlined,
          onPressed: _sending ? null : _send,
        ),
        SarthiButton(
          key: const Key('enter-code-back'),
          // L04 opens from C06 or L02, so plain Back.
          label: l10n.backAction,
          icon: Icons.arrow_back,
          variant: SarthiButtonVariant.secondary,
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(AppRoutePaths.caretakerProfile),
        ),
      ],
    );
  }
}
