import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../constants/app_artwork.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../models/auth_flow_data.dart';
import '../../../models/user_role.dart';
import '../../../routes/app_route_names.dart';
import '../../../services/auth_service.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_typography.dart';
import '../../../utils/credential_messages.dart';
import '../../../utils/credential_validator.dart';
import '../../../widgets/illustration_panel.dart';
import '../../../widgets/inline_notice.dart';
import '../../../widgets/labelled_text_field.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_screen_layout.dart';

/// T07 "Check your phone" (Figma `1:478`). The fixed demo code and T08's
/// "Use 2468" are not used (FD23); the person types the code from their
/// message, and "Send a new code" replaces T08 with an inline note shown only
/// after the service accepts the new request.
class ResetCodeScreen extends StatefulWidget {
  const ResetCodeScreen({
    super.key,
    required this.role,
    required this.progress,
  });

  final UserRole role;
  final PasswordResetProgress progress;

  @override
  State<ResetCodeScreen> createState() => _ResetCodeScreenState();
}

class _ResetCodeScreenState extends State<ResetCodeScreen> {
  final _code = TextEditingController();
  CredentialIssue? _issue;
  ResetResult? _notice;
  bool _busy = false;
  Timer? _timer;
  late DateTime _resendAvailableAt;

  @override
  void initState() {
    super.initState();
    _resendAvailableAt = widget.progress.resendAvailableAt ?? DateTime.now();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _secondsRemaining > 0) setState(() {});
    });
  }

  int get _secondsRemaining {
    final milliseconds = _resendAvailableAt
        .difference(DateTime.now())
        .inMilliseconds;
    return milliseconds <= 0 ? 0 : (milliseconds / 1000).ceil();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (_busy) return;
    setState(() {
      _issue = CredentialValidator.checkCode(_code.text);
      _notice = null;
    });
    if (_issue != null) return;

    setState(() => _busy = true);
    final code = _code.text.trim();
    final result = await context.read<AuthService>().verifyResetCode(
      role: widget.role,
      identifier: widget.progress.identifier,
      code: code,
    );
    if (!mounted) return;
    if (result is ResetVerified) {
      await context.push(
        AppRoutePaths.auth(widget.role, AuthStep.newPassword),
        extra: PasswordResetProgress(
          identifier: widget.progress.identifier,
          resetAuthorization: result.resetAuthorization,
        ),
      );
      if (mounted) setState(() => _busy = false);
    } else {
      setState(() {
        _busy = false;
        _notice = result;
      });
    }
  }

  Future<void> _resend() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _notice = null;
    });
    final result = await context.read<AuthService>().requestPasswordReset(
      role: widget.role,
      identifier: widget.progress.identifier,
      locale: Localizations.localeOf(context).languageCode == 'ne'
          ? 'ne'
          : 'en',
      resend: true,
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _notice = result;
      if (result is ResetAccepted) {
        _resendAvailableAt = DateTime.now().add(
          Duration(seconds: result.cooldownSeconds),
        );
        _code.clear();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final notice = switch (_notice) {
      ResetAccepted() => l10n.codeResent,
      ResetInvalidCode() => l10n.codeInvalid,
      ResetExpiredCode() => l10n.codeExpired,
      ResetAttemptsExceeded() => l10n.codeAttemptsExceeded,
      ResetRateLimited() => l10n.resetRateLimited,
      ResetAuthorizationExpired() || ResetVerified() => null,
      ResetUnavailable() => l10n.resetUnavailable,
      null => null,
    };

    return SarthiScreenLayout(
      title: l10n.codeTitleEmail,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const IllustrationPanel(artwork: AppArtwork.phone, decorative: true),
          const SizedBox(height: AppSpacing.section),
          Text(l10n.codeIntro, style: AppTypography.body),
          const SizedBox(height: AppSpacing.section),
          LabelledTextField(
            key: const Key('reset-code'),
            label: l10n.codeLabel,
            controller: _code,
            keyboardType: TextInputType.number,
            autofillHints: const [AutofillHints.oneTimeCode],
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _verify(),
            errorText: credentialMessage(l10n, _issue),
          ),
          if (notice != null) ...[
            const SizedBox(height: AppSpacing.medium),
            InlineNotice(key: const Key('reset-code-notice'), message: notice),
          ],
        ],
      ),
      actions: [
        SarthiButton(
          key: const Key('reset-code-continue'),
          label: l10n.continueAction,
          icon: Icons.arrow_forward,
          onPressed: _busy ? null : _verify,
        ),
        SarthiButton(
          key: const Key('reset-code-resend'),
          label: _secondsRemaining > 0
              ? l10n.resendCodeCountdown('$_secondsRemaining')
              : l10n.resendCodeAction,
          icon: Icons.refresh,
          variant: SarthiButtonVariant.secondary,
          onPressed: _busy || _secondsRemaining > 0 ? null : _resend,
        ),
        SarthiButton(
          key: const Key('reset-code-back'),
          label: l10n.backAction,
          icon: Icons.arrow_back,
          variant: SarthiButtonVariant.secondary,
          onPressed: () => context.pop(),
        ),
      ],
    );
  }
}
