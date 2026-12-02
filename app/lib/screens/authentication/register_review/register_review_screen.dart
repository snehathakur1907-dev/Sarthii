import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../models/auth_flow_data.dart';
import '../../../routes/app_route_names.dart';
import '../../../services/auth_service.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_typography.dart';
import '../../../utils/credential_validator.dart';
import '../../../widgets/inline_notice.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_screen_layout.dart';

/// T05 "Check your details" (Figma `1:407`). Shows the person's own details
/// with the mobile number partly hidden and the password never shown.
/// Figma's "Caretaker: Mum" line belongs to account linking (3F).
class RegisterReviewScreen extends StatefulWidget {
  const RegisterReviewScreen({super.key, required this.draft});

  final RegistrationDraft draft;

  @override
  State<RegisterReviewScreen> createState() => _RegisterReviewScreenState();
}

class _RegisterReviewScreenState extends State<RegisterReviewScreen> {
  RegisterResult? _failure;
  bool _submitting = false;

  Future<void> _create() async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _failure = null;
    });
    final draft = widget.draft;
    final result = await context.read<AuthService>().register(
      role: draft.role,
      name: draft.name,
      email: draft.email,
      mobile: draft.mobile,
      password: draft.password,
    );
    if (!mounted) return;
    if (result is RegisterSuccess) {
      // Replaces the whole registration stack so Back cannot resubmit.
      context.go(
        AppRoutePaths.auth(draft.role, AuthStep.registered),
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
    final draft = widget.draft;
    final failure = switch (_failure) {
      RegisterDuplicate() => l10n.registerDuplicate,
      RegisterPasswordRejected(:final problem) => switch (problem) {
        RegistrationPasswordProblem.tooShort => l10n.passwordTooShort(
          '${CredentialValidator.minimumPasswordLength}',
        ),
        RegistrationPasswordProblem.tooLong => l10n.passwordTooLong,
        RegistrationPasswordProblem.compromised => l10n.passwordCompromised,
      },
      RegisterInvalidDetails() => l10n.registerInvalidDetails,
      RegisterUnavailable() => l10n.registerUnavailable,
      _ => null,
    };

    return SarthiScreenLayout(
      title: l10n.reviewTitle,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.reviewName(draft.name), style: AppTypography.body),
          Text(l10n.reviewEmail(draft.email), style: AppTypography.body),
          Text(
            l10n.reviewMobile(
              CredentialValidator.displayIdentifier(draft.mobile),
            ),
            style: AppTypography.body,
          ),
          Text(l10n.reviewPassword, style: AppTypography.body),
          if (failure != null) ...[
            const SizedBox(height: AppSpacing.section),
            InlineNotice(key: const Key('register-failure'), message: failure),
          ],
        ],
      ),
      actions: [
        SarthiButton(
          key: const Key('register-create'),
          label: l10n.createAccountAction,
          icon: Icons.person_add_alt,
          onPressed: _submitting ? null : _create,
        ),
        SarthiButton(
          key: const Key('register-edit'),
          label: l10n.editDetailsAction,
          icon: Icons.edit,
          variant: SarthiButtonVariant.secondary,
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(AppRoutePaths.auth(draft.role, AuthStep.register)),
        ),
      ],
    );
  }
}
