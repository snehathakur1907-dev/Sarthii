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

/// T06 "Reset your password" (Figma `1:441`). Figma's "Send demo code" is
/// replaced by a real request (FD23). The next screen opens only when the
/// service confirms the request, so the app never claims a code was sent
/// when it was not.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, required this.role});

  final UserRole role;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _identifier = TextEditingController();
  CredentialIssue? _issue;
  bool _unavailable = false;
  bool _submitting = false;

  @override
  void dispose() {
    _identifier.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_submitting) return;
    setState(() {
      _issue = CredentialValidator.checkIdentifier(_identifier.text);
      _unavailable = false;
    });
    if (_issue != null) return;

    setState(() => _submitting = true);
    final identifier = _identifier.text.trim();
    final result = await context.read<AuthService>().requestPasswordReset(
      role: widget.role,
      identifier: identifier,
    );
    if (!mounted) return;
    if (result is ResetAccepted) {
      await context.push(
        AppRoutePaths.auth(widget.role, AuthStep.resetCode),
        extra: PasswordResetProgress(identifier: identifier),
      );
      if (mounted) setState(() => _submitting = false);
    } else {
      setState(() {
        _submitting = false;
        _unavailable = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SarthiScreenLayout(
      title: l10n.resetTitle,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Temporary icon: the white phone artwork waits for FD16.
          const IllustrationPanel(artwork: AppArtwork.phone, decorative: true),
          const SizedBox(height: AppSpacing.section),
          Text(l10n.resetIntro, style: AppTypography.body),
          const SizedBox(height: AppSpacing.section),
          LabelledTextField(
            key: const Key('reset-identifier'),
            label: l10n.identifierLabel,
            hint: l10n.identifierHint,
            controller: _identifier,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [
              AutofillHints.email,
              AutofillHints.telephoneNumber,
            ],
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _send(),
            errorText: credentialMessage(l10n, _issue),
          ),
          if (_unavailable) ...[
            const SizedBox(height: AppSpacing.medium),
            InlineNotice(
              key: const Key('reset-unavailable'),
              message: l10n.resetUnavailable,
            ),
          ],
        ],
      ),
      actions: [
        SarthiButton(
          key: const Key('reset-send'),
          label: l10n.sendCodeAction,
          icon: Icons.send,
          onPressed: _submitting ? null : _send,
        ),
        SarthiButton(
          key: const Key('reset-back'),
          label: l10n.backAction,
          icon: Icons.arrow_back,
          variant: SarthiButtonVariant.secondary,
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(AppRoutePaths.auth(widget.role, AuthStep.signIn)),
        ),
      ],
    );
  }
}
