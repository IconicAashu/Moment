import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/theme/theme_extensions.dart';

/// Translucent frosted surface with BackdropFilter blur and hairline border.
class MomentGlassSurface extends StatelessWidget {
  const MomentGlassSurface({
    super.key,
    required this.child,
    this.borderRadius,
    this.blur = 24.0,
    this.padding,
    this.border,
    this.boxShadow,
    this.color,
  });

  final Widget child;
  final BorderRadius? borderRadius;
  final double blur;
  final EdgeInsetsGeometry? padding;
  final BoxBorder? border;
  final List<BoxShadow>? boxShadow;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final radius = borderRadius ?? AppDimensions.borderRadiusCard;

    return Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: boxShadow ??
            [
              BoxShadow(
                color: colors.navBarShadow,
                blurRadius: 20.0,
                offset: const Offset(0, 6),
              ),
            ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              color: color ?? colors.navBarSurface,
              borderRadius: radius,
              border: border ??
                  Border.all(
                    color: colors.navBarBorder,
                    width: 0.5,
                  ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
