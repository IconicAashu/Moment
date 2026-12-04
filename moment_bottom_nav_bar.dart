import 'dart:ui';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/theme/theme_extensions.dart';
import '../../core/utilities/motion_utils.dart';
import '../models/nav_destination.dart';

/// Softly fading frosted blur backdrop placed strictly below the floating dock.
///
/// Uses a single [ShaderMask] + [BackdropFilter] inside a [RepaintBoundary] so
/// the blur is strongest near the bottom edge and fades smoothly to transparent
/// upward with no visible horizontal boundary.
class MomentBottomBlurBackdrop extends StatelessWidget {
  const MomentBottomBlurBackdrop({
    super.key,
    required this.height,
    required this.isDark,
  });

  final double height;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: SizedBox(
          height: height,
          child: ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (bounds) => const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0x00FFFFFF),
                Color(0x99FFFFFF),
                Color(0xFFFFFFFF),
              ],
              stops: [0.0, 0.48, 1.0],
            ).createShader(bounds),
            child: ClipRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 12.0, sigmaY: 12.0),
                child: ColoredBox(
                  color: isDark
                      ? const Color.fromRGBO(22, 21, 20, 0.56)
                      : const Color.fromRGBO(250, 248, 246, 0.66),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Floating capsule navigation bar with frosted blur strictly below the dock.
///
/// - The floating dock, icons, and active indicator remain completely sharp.
/// - Background blur is applied only to the region underneath the dock down to
///   the physical bottom edge of the display, with a soft upper fade.
/// - The below-dock blur region uses IgnorePointer so it never blocks gestures.
class MomentBottomNavBar extends StatelessWidget {
  const MomentBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.onActiveTabReselected,
    this.reduceMotionOverride,
    this.hapticEnabled = true,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;
  final ValueChanged<int>? onActiveTabReselected;
  final bool? reduceMotionOverride;
  final bool hapticEnabled;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = context.isDark;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final isReducedMotion = MotionUtils.isReduceMotionEnabled(
      context,
      reduceMotionOverride,
    );

    final duration =
        isReducedMotion ? Duration.zero : const Duration(milliseconds: 280);
    const curve = MotionUtils.standardCurve;

    final dockBottomOffset =
        bottomInset + AppDimensions.bottomNavBarBottomMargin;
    final totalHeight = dockBottomOffset + AppDimensions.bottomNavBarHeight;
    // Extra height lets the top alpha mask fade out seamlessly behind the dock
    final belowDockBlurHeight = dockBottomOffset + 28.0;

    return SizedBox(
      height: totalHeight,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          // Frosted blur strip strictly underneath the dock -> physical bottom edge
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: MomentBottomBlurBackdrop(
              height: belowDockBlurHeight,
              isDark: isDark,
            ),
          ),
          // Sharp, clear floating capsule dock
          Positioned(
            left: AppDimensions.bottomNavBarFloatingMargin,
            right: AppDimensions.bottomNavBarFloatingMargin,
            bottom: dockBottomOffset,
            child: Container(
              height: AppDimensions.bottomNavBarHeight,
              padding: const EdgeInsets.symmetric(
                horizontal: 6.0,
                vertical: 6.0,
              ),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xF01C1A19)
                    : const Color(0xF5FFFFFF),
                borderRadius: AppDimensions.borderRadiusNavBar,
                border: Border.all(
                  color: colors.navBarBorder,
                  width: 0.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: colors.navBarShadow,
                    blurRadius: 20.0,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final count = NavDestination.values.length;
                  final slotWidth = constraints.maxWidth / count;
                  final safeIndex = currentIndex.clamp(0, count - 1);

                  return Stack(
                    children: [
                      AnimatedPositioned(
                        duration: duration,
                        curve: curve,
                        left: slotWidth * safeIndex,
                        top: 0,
                        bottom: 0,
                        width: slotWidth,
                        child: Container(
                          decoration: BoxDecoration(
                            color: colors.accent.withValues(
                              alpha: isDark ? 0.22 : 0.15,
                            ),
                            borderRadius: BorderRadius.circular(24.0),
                            border: Border.all(
                              color: colors.accent.withValues(alpha: 0.30),
                              width: 0.5,
                            ),
                          ),
                        ),
                      ),
                      Row(
                        children: List.generate(count, (index) {
                          final destination = NavDestination.values[index];
                          final isSelected = index == safeIndex;

                          return Expanded(
                            child: Semantics(
                              label: destination.label,
                              selected: isSelected,
                              button: true,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () {
                                  if (hapticEnabled) {
                                    HapticFeedback.selectionClick();
                                  }
                                  if (safeIndex == index) {
                                    onActiveTabReselected?.call(index);
                                  } else {
                                    onTap(index);
                                  }
                                },
                                child: Center(
                                  child: AnimatedScale(
                                    scale: isSelected && !isReducedMotion
                                        ? 1.06
                                        : 1.0,
                                    duration: duration,
                                    curve: curve,
                                    child: Icon(
                                      isSelected
                                          ? destination.activeIcon
                                          : destination.icon,
                                      size: AppDimensions.iconLarge,
                                      color: isSelected
                                          ? colors.accent
                                          : colors.navBarInactiveIcon,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
