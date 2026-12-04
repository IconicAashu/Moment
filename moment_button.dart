import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/theme/theme_extensions.dart';
import '../../core/utilities/motion_utils.dart';

enum MomentButtonVariant {
  primary,
  secondary,
  tertiary,
}

class MomentButton extends StatefulWidget {
  const MomentButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = MomentButtonVariant.primary,
    this.icon,
    this.isFullWidth = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final MomentButtonVariant variant;
  final Widget? icon;
  final bool isFullWidth;

  @override
  State<MomentButton> createState() => _MomentButtonState();
}

class _MomentButtonState extends State<MomentButton> {
  bool _isPressed = false;

  bool get _isEnabled => widget.onPressed != null;

  void _setPressed(bool value) {
    if (_isEnabled && _isPressed != value) {
      setState(() => _isPressed = value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isReducedMotion = MotionUtils.isReduceMotionEnabled(context);

    final Color backgroundColor;
    final Color foregroundColor;
    final Border? border;

    switch (widget.variant) {
      case MomentButtonVariant.primary:
        backgroundColor =
            _isEnabled ? colors.accent : colors.accent.withValues(alpha: 0.4);
        foregroundColor = Colors.white;
        border = null;
      case MomentButtonVariant.secondary:
        backgroundColor = _isEnabled
            ? colors.surfaceSecondary
            : colors.surfaceSecondary.withValues(alpha: 0.4);
        foregroundColor = _isEnabled ? colors.textPrimary : colors.textTertiary;
        border = Border.all(color: colors.separator, width: 0.5);
      case MomentButtonVariant.tertiary:
        backgroundColor = Colors.transparent;
        foregroundColor = _isEnabled ? colors.accent : colors.textTertiary;
        border = null;
    }

    final scale = (_isPressed && !isReducedMotion) ? 0.97 : 1.0;

    return ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: AppDimensions.minTouchTarget,
        minWidth: AppDimensions.minTouchTarget,
      ),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        onTap: _isEnabled ? widget.onPressed : null,
        child: AnimatedScale(
          scale: scale,
          duration: isReducedMotion ? Duration.zero : MotionUtils.durationFast,
          curve: MotionUtils.standardCurve,
          child: AnimatedContainer(
            duration: isReducedMotion ? Duration.zero : MotionUtils.durationFast,
            padding: AppDimensions.edgeInsetsButton,
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: AppDimensions.borderRadiusButton,
              border: border,
            ),
            child: Row(
              mainAxisSize: widget.isFullWidth ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (widget.icon != null) ...[
                  widget.icon!,
                  const SizedBox(width: AppDimensions.space8),
                ],
                Text(
                  widget.label,
                  style: typography.headline.copyWith(color: foregroundColor),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Accessible icon-only button adhering to 44x44 minimum touch target.
class MomentIconButton extends StatelessWidget {
  const MomentIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.tooltip,
    this.backgroundColor,
  });

  final Widget icon;
  final VoidCallback? onPressed;
  final String tooltip;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Semantics(
      label: tooltip,
      button: true,
      enabled: onPressed != null,
      child: Tooltip(
        message: tooltip,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onPressed,
            customBorder: const CircleBorder(),
            child: Container(
              width: AppDimensions.minTouchTarget,
              height: AppDimensions.minTouchTarget,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: backgroundColor ?? colors.surfaceSecondary,
                shape: BoxShape.circle,
              ),
              child: icon,
            ),
          ),
        ),
      ),
    );
  }
}
