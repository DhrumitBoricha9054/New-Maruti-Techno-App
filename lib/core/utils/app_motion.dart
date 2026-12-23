import 'package:flutter/widgets.dart';

/// Respects the device "reduce motion" accessibility setting across all animations.
abstract final class AppMotion {
  static bool enabled(BuildContext context) {
    return !MediaQuery.disableAnimationsOf(context);
  }
}
