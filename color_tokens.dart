import 'package:material_ui/material_ui.dart';

/// Semantic color tokens for MOMENT.
///
/// Design system anchors:
/// - Accent: #D97746
/// - Secondary accent: #C87D55
/// - Dark background: #161514
/// - True AMOLED dark mode: #000000
/// - Matching warm minimalist light mode
/// - Zero gradients
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.background,
    required this.surface,
    required this.surfaceSecondary,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.separator,
    required this.accent,
    required this.accentSecondary,
    required this.success,
    required this.warning,
    required this.danger,
    required this.navBarSurface,
    required this.navBarBorder,
    required this.navBarShadow,
    required this.navBarInactiveIcon,
    required this.isAmoled,
  });

  final Color background;
  final Color surface;
  final Color surfaceSecondary;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color separator;
  final Color accent;
  final Color accentSecondary;
  final Color success;
  final Color warning;
  final Color danger;
  final Color navBarSurface;
  final Color navBarBorder;
  final Color navBarShadow;
  final Color navBarInactiveIcon;
  final bool isAmoled;

  static const Color primaryAccentHex = Color(0xFFD97746);
  static const Color secondaryAccentHex = Color(0xFFC87D55);
  static const Color darkBackgroundHex = Color(0xFF161514);
  static const Color amoledBackgroundHex = Color(0xFF000000);

  /// Warm minimalist light mode matching MOMENT's terracotta & charcoal palette.
  factory AppColors.light() {
    return const AppColors(
      background: Color(0xFFFAF8F6),
      surface: Color(0xFFFFFFFF),
      surfaceSecondary: Color(0xFFF1EDE9),
      textPrimary: Color(0xFF161514),
      textSecondary: Color(0xFF68635E),
      textTertiary: Color(0xFF968F88),
      separator: Color(0x1F161514), // #161514 at 12%
      accent: primaryAccentHex,
      accentSecondary: secondaryAccentHex,
      success: Color(0xFF248A3D),
      warning: Color(0xFFB26B00),
      danger: Color(0xFFD70015),
      navBarSurface: Color.fromRGBO(255, 255, 255, 0.85),
      navBarBorder: Color.fromRGBO(22, 21, 20, 0.08),
      navBarShadow: Color(0x18000000),
      navBarInactiveIcon: Color(0xFF161514),
      isAmoled: false,
    );
  }

  /// Dark mode with #161514 warm charcoal background, or True AMOLED #000000.
  factory AppColors.dark({bool amoled = false}) {
    return AppColors(
      background: amoled ? amoledBackgroundHex : darkBackgroundHex,
      surface: amoled ? darkBackgroundHex : const Color(0xFF1F1D1B),
      surfaceSecondary: amoled ? const Color(0xFF1F1D1B) : const Color(0xFF2A2724),
      textPrimary: const Color(0xFFF5F3F0),
      textSecondary: const Color(0xFFAFA9A2),
      textTertiary: const Color(0xFF7D7770),
      separator: const Color(0x24F5F3F0), // #F5F3F0 at 14%
      accent: primaryAccentHex,
      accentSecondary: secondaryAccentHex,
      success: const Color(0xFF30D158),
      warning: const Color(0xFFFFD60A),
      danger: const Color(0xFFFF453A),
      navBarSurface: amoled
          ? const Color.fromRGBO(18, 17, 16, 0.86)
          : const Color.fromRGBO(28, 26, 25, 0.84),
      navBarBorder: const Color.fromRGBO(255, 255, 255, 0.14),
      navBarShadow: const Color(0x77000000),
      navBarInactiveIcon: const Color(0xFFEAE6E1),
      isAmoled: amoled,
    );
  }

  @override
  AppColors copyWith({
    Color? background,
    Color? surface,
    Color? surfaceSecondary,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? separator,
    Color? accent,
    Color? accentSecondary,
    Color? success,
    Color? warning,
    Color? danger,
    Color? navBarSurface,
    Color? navBarBorder,
    Color? navBarShadow,
    Color? navBarInactiveIcon,
    bool? isAmoled,
  }) {
    return AppColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceSecondary: surfaceSecondary ?? this.surfaceSecondary,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      separator: separator ?? this.separator,
      accent: accent ?? this.accent,
      accentSecondary: accentSecondary ?? this.accentSecondary,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      danger: danger ?? this.danger,
      navBarSurface: navBarSurface ?? this.navBarSurface,
      navBarBorder: navBarBorder ?? this.navBarBorder,
      navBarShadow: navBarShadow ?? this.navBarShadow,
      navBarInactiveIcon: navBarInactiveIcon ?? this.navBarInactiveIcon,
      isAmoled: isAmoled ?? this.isAmoled,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceSecondary: Color.lerp(surfaceSecondary, other.surfaceSecondary, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textTertiary: Color.lerp(textTertiary, other.textTertiary, t)!,
      separator: Color.lerp(separator, other.separator, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentSecondary: Color.lerp(accentSecondary, other.accentSecondary, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      navBarSurface: Color.lerp(navBarSurface, other.navBarSurface, t)!,
      navBarBorder: Color.lerp(navBarBorder, other.navBarBorder, t)!,
      navBarShadow: Color.lerp(navBarShadow, other.navBarShadow, t)!,
      navBarInactiveIcon: Color.lerp(navBarInactiveIcon, other.navBarInactiveIcon, t)!,
      isAmoled: t < 0.5 ? isAmoled : other.isAmoled,
    );
  }
}
