import 'package:material_ui/material_ui.dart';
import '../../core/theme/theme_extensions.dart';

/// Displays the official MOMENT logo asset fitted to its measured artwork bounds
/// (856/1024 = 0.836 content ratio) without stretching or subpixel clipping seams.
class MomentLogo extends StatelessWidget {
  const MomentLogo({
    super.key,
    this.size = 80.0,
    this.glowIntensity = 0.0,
    this.showShadow = true,
  });

  final double size;
  final double glowIntensity;
  final bool showShadow;

  static const String assetPath = 'assets/images/moment_logo.jpg';
  static const double _contentRatio = 856.0 / 1024.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = context.isDark;
    final radius = BorderRadius.circular(size * 0.22);
    final clampedGlow = glowIntensity.clamp(0.0, 1.0);
    final decodeSize =
        (size / _contentRatio * MediaQuery.devicePixelRatioOf(context))
            .round()
            .clamp(128, 512);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: radius,
        border: showShadow
            ? Border.all(
                color: isDark
                    ? const Color.fromRGBO(255, 255, 255, 0.14)
                    : const Color.fromRGBO(22, 21, 20, 0.08),
                width: 0.5,
              )
            : null,
        boxShadow: showShadow
            ? [
                if (clampedGlow > 0)
                  BoxShadow(
                    color: colors.accent.withValues(alpha: 0.14 * clampedGlow),
                    blurRadius: 16.0 * clampedGlow,
                    spreadRadius: 0.5 * clampedGlow,
                  ),
                BoxShadow(
                  color: isDark
                      ? const Color(0x40000000)
                      : const Color(0x12000000),
                  blurRadius: 10.0,
                  offset: const Offset(0, 3),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Transform.scale(
          scale: 1.0 / _contentRatio,
          child: Image.asset(
            assetPath,
            width: size,
            height: size,
            fit: BoxFit.cover,
            cacheWidth: decodeSize,
            filterQuality: FilterQuality.medium,
            isAntiAlias: true,
          ),
        ),
      ),
    );
  }
}
