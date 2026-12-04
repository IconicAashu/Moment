import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/theme/theme_extensions.dart';
import '../../core/utilities/motion_utils.dart';

/// Minimalist rounded surface card with subtle press-scale feedback.
class MomentCard extends StatefulWidget {
  const MomentCard({
    super.key,
    required this.child,
    this.padding = AppDimensions.edgeInsetsCard,
    this.onTap,
    this.backgroundColor,
    this.borderRadius,
    this.hasBorder = true,
    this.reduceMotionOverride,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? backgroundColor;
  final BorderRadius? borderRadius;
  final bool hasBorder;
  final bool? reduceMotionOverride;

  @override
  State<MomentCard> createState() => _MomentCardState();
}

class _MomentCardState extends State<MomentCard> {
  bool _isPressed = false;

  void _setPressed(bool value) {
    if (widget.onTap != null && _isPressed != value) {
      setState(() => _isPressed = value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isReducedMotion = MotionUtils.isReduceMotionEnabled(
      context,
      widget.reduceMotionOverride,
    );
    final effectiveRadius = widget.borderRadius ?? AppDimensions.borderRadiusCard;

    final cardContent = Material(
      color: widget.backgroundColor ?? colors.surface,
      borderRadius: effectiveRadius,
      clipBehavior: Clip.antiAlias,
      child: Container(
        padding: widget.padding,
        decoration: BoxDecoration(
          borderRadius: effectiveRadius,
          border: widget.hasBorder
              ? Border.all(
                  color: colors.separator,
                  width: 0.5,
                )
              : null,
        ),
        child: widget.child,
      ),
    );

    if (widget.onTap == null) {
      return cardContent;
    }

    final scale = (_isPressed && !isReducedMotion) ? 0.98 : 1.0;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) => _setPressed(false),
      onTapCancel: () => _setPressed(false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: scale,
        duration: isReducedMotion ? Duration.zero : MotionUtils.durationFast,
        curve: MotionUtils.standardCurve,
        child: cardContent,
      ),
    );
  }
}
