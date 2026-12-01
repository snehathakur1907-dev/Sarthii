import 'package:flutter/widgets.dart';

/// Width of [text] on one line, using the phone's current text scale.
///
/// Responsive components use this to decide between a row and a stacked
/// layout, so large system text moves controls rather than clipping them.
double measureTextWidth(BuildContext context, String text, TextStyle style) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
}
