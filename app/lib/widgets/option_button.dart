import 'package:flutter/material.dart';

import 'sarthi_button.dart';

/// One choice of a small set (language, text size): the chosen option is
/// the gold main button with a tick, the others are white, and screen
/// readers hear "selected" — so the choice never relies on colour alone.
class OptionButton extends StatelessWidget {
  const OptionButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  final String label;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: SarthiButton(
        label: label,
        icon: selected ? Icons.check_circle : Icons.circle_outlined,
        variant: selected
            ? SarthiButtonVariant.primary
            : SarthiButtonVariant.secondary,
        onPressed: onPressed,
      ),
    ),
  );
}
