import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/signed_in_account.dart';
import '../theme/app_colors.dart';
import '../theme/app_radii.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import '../utils/credential_validator.dart';

/// Account details card on the profiles (Figma `76:2638`, `76:2657`): the
/// signed-in name and role, then the email or masked mobile. It never shows
/// a password, token or internal account id.
class AccountCard extends StatelessWidget {
  const AccountCard({
    super.key,
    required this.account,
    required this.roleLabel,
    this.note,
  });

  final SignedInAccount? account;
  final String roleLabel;

  /// Optional extra line, such as L02's "Choose a traveller to support".
  final String? note;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final name = account?.name.trim() ?? '';
    final identifier = account?.identifier.trim() ?? '';

    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadii.card),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name.isEmpty ? roleLabel : l10n.accountNameRole(name, roleLabel),
              style: AppTypography.accountName,
            ),
            if (identifier.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.small),
              Text(
                CredentialValidator.isEmail(identifier)
                    ? l10n.accountEmail(identifier)
                    : l10n.accountMobile(
                        CredentialValidator.displayIdentifier(identifier),
                      ),
                style: AppTypography.fieldValue,
              ),
            ],
            if (note case final note?) ...[
              const SizedBox(height: AppSpacing.small),
              Text(note, style: AppTypography.fieldValue),
            ],
          ],
        ),
      ),
    );
  }
}
