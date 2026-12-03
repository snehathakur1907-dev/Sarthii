import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../constants/app_artwork.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../models/auth_flow_data.dart';
import '../../../models/user_role.dart';
import '../../../providers/session_state.dart';
import '../../../routes/app_route_names.dart';
import '../../../services/auth_service.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_typography.dart';
import '../../../utils/credential_messages.dart';
import '../../../utils/credential_validator.dart';
import '../../../widgets/illustration_panel.dart';
import '../../../widgets/inline_notice.dart';
import '../../../widgets/labelled_text_field.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_screen_layout.dart';

/// T01 Traveller sign in (Figma `1:256`) and C01 Caretaker sign in
/// (`1:1952`): one layout with a [role] parameter (FD7, FD9). "Forgot
/// password?" and "Create account" follow FD26.
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key, required this.role});

  final UserRole role;

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _identifier = TextEditingController();
  final _password = TextEditingController();
  CredentialIssue? _identifierIssue;
  CredentialIssue? _passwordIssue;
  String? _failureMessage;
  bool _submitting = false;

  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    // A second tap before the first request finishes is ignored.
    if (_submitting) return;
    final identifierIssue = CredentialValidator.checkIdentifier(
      _identifier.text,
    );
    final passwordIssue = CredentialValidator.checkPassword(_password.text);
    setState(() {
      _identifierIssue = identifierIssue;
      _passwordIssue = passwordIssue;
      _failureMessage = null;
    });
    if (identifierIssue != null || passwordIssue != null) return;

    setState(() => _submitting = true);
    final result = await context.read<AuthService>().signIn(
      role: widget.role,
      identifier: _identifier.text,
      password: _password.text,
    );
    if (!mounted) return;

    // The form stays locked until the next screen has opened, so a quick
    // second tap cannot send it again.
    switch (result) {
      case SignInSuccess(:final account):
      // In-memory session only (no token yet).
        context.read<SessionState>().signIn(account);
        context.go(AppRoutePaths.home(account.role));
      case SignInRejected():
      // T03 explains the problem on its own screen; the password is
      // cleared so "Try again" starts fresh.
        _password.clear();
        await context.push(
          AppRoutePaths.auth(widget.role, AuthStep.signInFailed),
          extra: const AuthFlowOutcome(),
        );
        if (mounted) setState(() => _submitting = false);
      case SignInUnavailable():
        setState(() {
          _submitting = false;
          _failureMessage = AppLocalizations.of(context).signInUnavailable;
        });
      case SignInRateLimited():
        setState(() {
          _submitting = false;
          _failureMessage = AppLocalizations.of(context).signInRateLimited;
        });
      case SignInWrongRole(:final actualRole):
        setState(() {
          _submitting = false;
          _failureMessage = actualRole == UserRole.traveller
              ? AppLocalizations.of(context).signInUseTraveller
              : AppLocalizations.of(context).signInUseCaretaker;
        });
    }
  }

  void _back() =>
      context.canPop() ? context.pop() : context.go(AppRoutePaths.roleChoice);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return SarthiScreenLayout(
      title: widget.role == UserRole.traveller
          ? l10n.travellerSignInTitle
          : l10n.caretakerSignInTitle,
      content: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Decorative role picture: the title already names the role.
            IllustrationPanel(
              key: const Key('sign-in-illustration'),
              artwork: widget.role == UserRole.traveller
                  ? AppArtwork.bus
                  : AppArtwork.place,
              decorative: true,
            ),
            const SizedBox(height: AppSpacing.section),
            Text(l10n.signInIntro, style: AppTypography.body),
            const SizedBox(height: AppSpacing.section),
            LabelledTextField(
              key: const Key('sign-in-identifier'),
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
              key: const Key('sign-in-password'),
              label: l10n.passwordLabel,
              controller: _password,
              isPassword: true,
              autofillHints: const [AutofillHints.password],
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              errorText: credentialMessage(l10n, _passwordIssue),
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                key: const Key('sign-in-forgot'),
                onPressed: () => context.push(
                  AppRoutePaths.auth(widget.role, AuthStep.forgotPassword),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.brand,
                  minimumSize: const Size(
                    AppSpacing.minimumTapTarget,
                    AppSpacing.minimumTapTarget,
                  ),
                  textStyle: AppTypography.fieldLabel,
                ),
                icon: const Icon(Icons.lock_reset),
                label: Text(l10n.forgotPasswordAction),
              ),
            ),
            if (_failureMessage != null) ...[
              const SizedBox(height: AppSpacing.medium),
              InlineNotice(
                key: const Key('sign-in-failure'),
                message: _failureMessage!,
              ),
            ],
          ],
        ),
      ),
      actions: [
        SarthiButton(
          key: const Key('sign-in-submit'),
          label: l10n.loginAction,
          icon: Icons.login,
          onPressed: _submitting ? null : _submit,
        ),
        SarthiButton(
          key: const Key('sign-in-create-account'),
          label: l10n.createAccountAction,
          icon: Icons.person_add_alt,
          variant: SarthiButtonVariant.secondary,
          onPressed: () =>
              context.push(AppRoutePaths.auth(widget.role, AuthStep.register)),
        ),
        SarthiButton(
          key: const Key('sign-in-back'),
          label: l10n.backToRoleAction,
          icon: Icons.arrow_back,
          variant: SarthiButtonVariant.secondary,
          onPressed: _back,
        ),
      ],
    );
  }
}