import 'package:flutter/widgets.dart';

/// Motion and Physics System following Apple's Fluid Interface guidelines.
abstract final class MotionUtils {
  // Standard response timings
  static const Duration durationInstant = Duration(milliseconds: 100);
  static const Duration durationFast = Duration(milliseconds: 200);
  static const Duration durationStandard = Duration(milliseconds: 320);
  static const Duration durationEmphasis = Duration(milliseconds: 450);

  // Fluid easing curves
  static const Curve standardCurve = Cubic(0.2, 0.0, 0.0, 1.0);
  static const Curve springBouncy = Cubic(0.175, 0.885, 0.32, 1.12);
  static const Curve easeOut = Cubic(0.0, 0.0, 0.2, 1.0);
  static const Curve easeInOut = Cubic(0.4, 0.0, 0.2, 1.0);

  /// Checks if reduce motion is requested by the system or user override.
  static bool isReduceMotionEnabled(BuildContext context, [bool? userOverride]) {
    if (userOverride == true) return true;
    if (userOverride == false) return false;
    return MediaQuery.disableAnimationsOf(context);
  }

  /// Returns [Duration.zero] if motion should be reduced, otherwise [duration].
  static Duration getDuration(
    BuildContext context, {
    Duration duration = durationStandard,
    bool? userOverride,
  }) {
    if (isReduceMotionEnabled(context, userOverride)) {
      return Duration.zero;
    }
    return duration;
  }
}
