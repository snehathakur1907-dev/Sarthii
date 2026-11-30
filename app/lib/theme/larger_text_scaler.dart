import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// "Large text" (E02, 3H.3): the phone's own text scaling, made 20% larger.
/// It never makes text smaller than the phone's setting, and it does not
/// add to scaling that is already at 2× or more, so layouts stay usable.
class LargerTextScaler extends TextScaler {
  const LargerTextScaler(this.system);

  /// The scaling the phone asks for (accessibility settings).
  final TextScaler system;

  static const boost = 1.2;
  static const cap = 2.0;

  @override
  double scale(double fontSize) {
    final phone = system.scale(fontSize);
    return math.max(phone, math.min(phone * boost, fontSize * cap));
  }

  @override
  // ignore: deprecated_member_use
  double get textScaleFactor => scale(14) / 14;

  @override
  bool operator ==(Object other) =>
      other is LargerTextScaler && other.system == system;

  @override
  int get hashCode => system.hashCode;
}
