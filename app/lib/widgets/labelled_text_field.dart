import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../theme/app_colors.dart';
import '../theme/app_radii.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// Text field with a visible label above it, as in the Figma forms.
///
/// Password fields start hidden and offer a Show/Hide password control below
/// the field. Errors appear with an icon so colour is not the only signal.
class LabelledTextField extends StatefulWidget {
  const LabelledTextField({
    super.key,
    required this.label,
    this.hint,
    this.controller,
    this.keyboardType,
    this.isPassword = false,
    this.errorText,
    this.autofillHints,
    this.textInputAction,
    this.onChanged,
    this.onSubmitted,
  });

  final String label;
  final String? hint;
  final TextEditingController? controller;
  final TextInputType? keyboardType;
  final bool isPassword;
  final String? errorText;
  final Iterable<String>? autofillHints;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  State<LabelledTextField> createState() => _LabelledTextFieldState();
}

class _LabelledTextFieldState extends State<LabelledTextField> {
  bool _obscured = true;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final hasError = widget.errorText != null;
    final errorBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadii.card),
      borderSide: const BorderSide(color: AppColors.brand, width: 2),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Merged so screen readers announce the label with the field.
        MergeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.label, style: AppTypography.fieldLabel),
              const SizedBox(height: AppSpacing.small),
              TextField(
                controller: widget.controller,
                keyboardType: widget.keyboardType,
                obscureText: widget.isPassword && _obscured,
                enableSuggestions: !widget.isPassword,
                autocorrect: !widget.isPassword,
                autofillHints: widget.autofillHints,
                textInputAction: widget.textInputAction,
                onChanged: widget.onChanged,
                onSubmitted: widget.onSubmitted,
                style: AppTypography.fieldValue,
                decoration: InputDecoration(
                  hintText: widget.hint,
                  enabledBorder: hasError ? errorBorder : null,
                ),
              ),
            ],
          ),
        ),
        if (widget.isPassword)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              key: const Key('password-visibility'),
              onPressed: () => setState(() => _obscured = !_obscured),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.brand,
                minimumSize: const Size(
                  AppSpacing.minimumTapTarget,
                  AppSpacing.minimumTapTarget,
                ),
                textStyle: AppTypography.fieldLabel,
              ),
              icon: Icon(_obscured ? Icons.visibility : Icons.visibility_off),
              label: Text(_obscured ? l10n.showPassword : l10n.hidePassword),
            ),
          ),
        if (hasError)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.small),
            child: Semantics(
              liveRegion: true,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.error_outline, color: AppColors.brand),
                  const SizedBox(width: AppSpacing.small),
                  Expanded(
                    child: Text(
                      widget.errorText!,
                      style: AppTypography.fieldValue.copyWith(
                        color: AppColors.brand,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
