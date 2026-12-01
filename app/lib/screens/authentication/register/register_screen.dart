import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../constants/app_artwork.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../models/auth_flow_data.dart';
import '../../../models/user_role.dart';
import '../../../routes/app_route_names.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_typography.dart';
import '../../../utils/credential_messages.dart';
import '../../../utils/credential_validator.dart';
import '../../../widgets/illustration_panel.dart';
import '../../../widgets/labelled_text_field.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_screen_layout.dart';

/// T04 "Create your account" (Figma `1:370`) and C02 "Caretaker account"
/// (`1:1992`). Figma's "Use sample details" and "Create and link" are demo
/// or linking actions (FD23, 3F), so the app collects the details instead.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, required this.role});

  final UserRole role;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _name = TextEditingController();
  final _identifier = TextEditingController();
  final _password = TextEditingController();
  CredentialIssue? _nameIssue;
  CredentialIssue? _identifierIssue;
  CredentialIssue? _passwordIssue;
  bool _continuing = false;

  @override
  void dispose() {
    _name.dispose();
    _identifier.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    // Ignores a second tap while the review screen is opening.
    if (_continuing) return;
    setState(() {
      _nameIssue = CredentialValidator.checkName(_name.text);
      _identifierIssue = CredentialValidator.checkIdentifier(_identifier.text);
      _passwordIssue = CredentialValidator.checkNewPassword(_password.text);
    });
    if (_nameIssue != null ||
        _identifierIssue != null ||
        _passwordIssue != null) {
      return;
    }
    // The form stays below the review screen, so "Edit details" returns to
    // the same values.
    _continuing = true;
    await context.push(
      AppRoutePaths.auth(widget.role, AuthStep.registerReview),
      extra: RegistrationDraft(
        role: widget.role,
        name: _name.text.trim(),
        identifier: _identifier.text.trim(),
        password: _password.text,
      ),
    );
    _continuing = false;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isTraveller = widget.role == UserRole.traveller;

    return SarthiScreenLayout(
      title: isTraveller
          ? l10n.registerTravellerTitle
          : l10n.registerCaretakerTitle,
      content: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            IllustrationPanel(
              artwork: isTraveller
                  ? AppArtwork.traveller
                  : AppArtwork.caretaker,
              decorative: true,
            ),
            const SizedBox(height: AppSpacing.section),
            Text(l10n.registerIntro, style: AppTypography.body),
            const SizedBox(height: AppSpacing.section),
            LabelledTextField(
              key: const Key('register-name'),
              label: l10n.nameLabel,
              controller: _name,
              keyboardType: TextInputType.name,
              autofillHints: const [AutofillHints.name],
              textInputAction: TextInputAction.next,
              errorText: credentialMessage(l10n, _nameIssue),
            ),
            const SizedBox(height: AppSpacing.section),
            LabelledTextField(
              key: const Key('register-identifier'),
              label: l10n.identifierLabel,
              hint: l10n.identifierHint,
              controller: _identifier,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [
                AutofillHints.email,
                AutofillHints.telephoneNumber,
              ],
              textInputAction: TextInputAction.next,
              errorText: credentialMessage(l10n, _identifierIssue),
            ),
            const SizedBox(height: AppSpacing.section),
            LabelledTextField(
              key: const Key('register-password'),
              label: l10n.passwordLabel,
              hint: l10n.passwordRule(
                '${CredentialValidator.minimumPasswordLength}',
              ),
              controller: _password,
              isPassword: true,
              autofillHints: const [AutofillHints.newPassword],
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _continue(),
              errorText: credentialMessage(l10n, _passwordIssue),
            ),
          ],
        ),
      ),
      actions: [
        SarthiButton(
          key: const Key('register-continue'),
          label: l10n.continueAction,
          icon: Icons.arrow_forward,
          onPressed: _continue,
        ),
        SarthiButton(
          key: const Key('register-back'),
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
