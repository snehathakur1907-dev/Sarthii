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

/// T09 "Create a new password" (Figma `1:553`). Figma shows only a Continue
/// button; the app adds the password field it implies, with Show password.
class NewPasswordScreen extends StatefulWidget {
  const NewPasswordScreen({
    super.key,
    required this.role,
    required this.progress,
  });

  final UserRole role;
  final PasswordResetProgress progress;

  @override
  State<NewPasswordScreen> createState() => _NewPasswordScreenState();
}

class _NewPasswordScreenState extends State<NewPasswordScreen> {
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  CredentialIssue? _issue;
  CredentialIssue? _confirmIssue;
  ResetResult? _failure;
  bool _submitting = false;

  @override
  void dispose() {
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_submitting) return;
    setState(() {
      _issue = CredentialValidator.checkNewPassword(_password.text);
      _confirmIssue = CredentialValidator.checkConfirmPassword(
        _password.text,
        _confirmPassword.text,
      );
      _failure = null;
    });
    if (_issue != null || _confirmIssue != null) return;

    setState(() => _submitting = true);
    final result = await context.read<AuthService>().completePasswordReset(
      resetAuthorization: widget.progress.resetAuthorization ?? '',
      newPassword: _password.text,
    );
    if (!mounted) return;
    if (result is ResetAccepted) {
      // Clears the recovery stack so Back cannot return to old steps.
      context.go(
        AppRoutePaths.auth(widget.role, AuthStep.passwordChanged),
        extra: const AuthFlowOutcome(),
      );
    } else {
      setState(() {
        _submitting = false;
        _failure = result;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final failure = switch (_failure) {
      ResetInvalidCode() => l10n.codeInvalid,
      ResetAuthorizationExpired() => l10n.resetAuthorizationExpired,
      ResetUnavailable() => l10n.resetUnavailable,
      _ => null,
    };

    return SarthiScreenLayout(
      title: l10n.newPasswordTitle,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const IllustrationPanel(artwork: AppArtwork.done, decorative: true),
          const SizedBox(height: AppSpacing.section),
          Text(l10n.newPasswordIntro, style: AppTypography.body),
          const SizedBox(height: AppSpacing.section),
          LabelledTextField(
            key: const Key('new-password'),
            label: l10n.newPasswordLabel,
            hint: l10n.passwordRule(
              '${CredentialValidator.minimumPasswordLength}',
            ),
            controller: _password,
            isPassword: true,
            autofillHints: const [AutofillHints.newPassword],
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _save(),
            errorText: credentialMessage(l10n, _issue),
          ),
          const SizedBox(height: AppSpacing.medium),
          LabelledTextField(
            key: const Key('confirm-new-password'),
            label: l10n.confirmPasswordLabel,
            controller: _confirmPassword,
            isPassword: true,
            autofillHints: const [AutofillHints.newPassword],
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _save(),
            errorText: credentialMessage(l10n, _confirmIssue),
          ),
          if (failure != null) ...[
            const SizedBox(height: AppSpacing.medium),
            InlineNotice(
              key: const Key('new-password-failure'),
              message: failure,
            ),
          ],
        ],
      ),
      actions: [
        SarthiButton(
          key: const Key('new-password-continue'),
          label: l10n.continueAction,
          icon: Icons.check,
          onPressed: _submitting ? null : _save,
        ),
        SarthiButton(
          key: const Key('new-password-back'),
          label: l10n.backAction,
          icon: Icons.arrow_back,
          variant: SarthiButtonVariant.secondary,
          onPressed: () => context.pop(),
        ),
      ],
    );
  }
}
