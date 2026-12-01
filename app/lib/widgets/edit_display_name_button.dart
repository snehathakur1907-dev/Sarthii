import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/generated/app_localizations.dart';
import '../config/app_config.dart';
import '../providers/session_state.dart';
import '../services/account_profile_service.dart';
import '../theme/app_spacing.dart';
import 'sarthi_button.dart';

class EditDisplayNameButton extends StatelessWidget {
  const EditDisplayNameButton({super.key});

  Future<void> _edit(BuildContext context) async {
    final session = context.read<SessionState>();
    final account = session.account;
    if (account == null) return;
    final controller = TextEditingController(text: account.name);
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        final l10n = AppLocalizations.of(dialogContext);
        return AlertDialog(
          title: Text(l10n.editDisplayNameTitle),
          content: TextField(
            key: const Key('display-name-field'),
            controller: controller,
            autofocus: true,
            maxLength: 100,
            decoration: InputDecoration(labelText: l10n.nameLabel),
          ),
          actions: [
            TextButton.icon(
              onPressed: () => Navigator.pop(dialogContext),
              icon: const Icon(Icons.close),
              label: Text(l10n.cancelAction),
              style: TextButton.styleFrom(
                minimumSize: const Size(0, AppSpacing.secondaryButtonHeight),
              ),
            ),
            TextButton.icon(
              key: const Key('save-display-name'),
              onPressed: () => Navigator.pop(dialogContext, controller.text),
              icon: const Icon(Icons.check),
              label: Text(l10n.saveChangesAction),
              style: TextButton.styleFrom(
                minimumSize: const Size(0, AppSpacing.secondaryButtonHeight),
              ),
            ),
          ],
        );
      },
    );
    controller.dispose();
    if (name == null || name.trim().isEmpty || !context.mounted) return;
    try {
      final updated = await context
          .read<AccountProfileService>()
          .updateDisplayName(name);
      if (context.mounted) session.updateAccount(updated);
    } on Exception {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).changeFailed)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!context.read<AppConfig>().mode.usesBackend) {
      return const SizedBox.shrink();
    }
    return SarthiButton(
      key: const Key('edit-display-name'),
      label: AppLocalizations.of(context).editDisplayNameAction,
      icon: Icons.edit_outlined,
      variant: SarthiButtonVariant.secondary,
      onPressed: () => _edit(context),
    );
  }
}
