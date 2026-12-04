import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/theme/theme_extensions.dart';
import '../../core/utilities/motion_utils.dart';
import '../../features/media/domain/media_item.dart';
import 'media_thumbnail.dart';

/// Stateless grid tile supporting isolated single-tap and long-press
/// multi-selection. Avoids per-tile Riverpod subscriptions and animation
/// controllers during normal scrolling.
class SelectableMediaTile extends StatelessWidget {
  const SelectableMediaTile({
    super.key,
    required this.item,
    required this.isSelectionMode,
    required this.isSelected,
    required this.onTap,
    required this.onLongPress,
    this.hapticEnabled = true,
    this.thumbnailSize = 360,
    this.borderRadius = BorderRadius.zero,
  });

  final MediaItem item;
  final bool isSelectionMode;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final bool hapticEnabled;
  final int thumbnailSize;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final reduceMotion = MotionUtils.isReduceMotionEnabled(context);

    final Widget content = Stack(
      fit: StackFit.expand,
      children: [
        MediaThumbnail(
          item: item,
          thumbnailSize: thumbnailSize,
          borderRadius: borderRadius,
        ),
        if (isSelected)
          DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0x2E000000),
              borderRadius:
                  borderRadius == BorderRadius.zero ? null : borderRadius,
              border: Border.all(
                color: colors.accent,
                width: 2.0,
              ),
            ),
          ),
        if (isSelectionMode)
          Positioned(
            top: AppDimensions.space4,
            right: AppDimensions.space4,
            child: Container(
              width: 22.0,
              height: 22.0,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected
                    ? colors.accent
                    : const Color(0x66000000),
                border: Border.all(
                  color: isSelected ? colors.accent : Colors.white,
                  width: 1.5,
                ),
              ),
              child: isSelected
                  ? const Icon(
                      Icons.check_rounded,
                      size: 14.0,
                      color: Colors.white,
                    )
                  : null,
            ),
          ),
      ],
    );

    return RepaintBoundary(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        onLongPress: () {
          if (hapticEnabled) {
            HapticFeedback.mediumImpact();
          }
          onLongPress();
        },
        child: isSelectionMode
            ? AnimatedScale(
                scale: isSelected && !reduceMotion ? 0.92 : 1.0,
                duration:
                    reduceMotion ? Duration.zero : MotionUtils.durationFast,
                curve: MotionUtils.standardCurve,
                child: content,
              )
            : content,
      ),
    );
  }
}
