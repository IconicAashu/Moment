import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../constants/app_dimensions.dart';
import 'color_tokens.dart';
import 'typography.dart';

/// Central theme factory for MOMENT.
abstract final class AppTheme {
  static ThemeData light() {
    final colors = AppColors.light();
    final typography = AppTypography.standard(
      textColor: colors.textPrimary,
      secondaryColor: colors.textSecondary,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: AppTypography.fontFamily,
      brightness: Brightness.light,
      scaffoldBackgroundColor: colors.background,
      colorScheme: ColorScheme.light(
        surface: colors.surface,
        onSurface: colors.textPrimary,
        primary: colors.accent,
        secondary: colors.accentSecondary,
        onPrimary: Colors.white,
        error: colors.danger,
        onError: Colors.white,
      ),
      dividerColor: colors.separator,
      dividerTheme: DividerThemeData(
        color: colors.separator,
        thickness: 0.5,
        space: 1.0,
      ),
      cardTheme: CardThemeData(
        color: colors.surface,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: AppDimensions.borderRadiusCard,
        ),
        margin: EdgeInsets.zero,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: colors.background,
        foregroundColor: colors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle: SystemUiOverlayStyle.dark.copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: Colors.transparent,
        ),
      ),
      splashFactory: InkSparkle.splashFactory,
      extensions: [colors, typography],
    );
  }

  static ThemeData dark({bool amoled = false}) {
    final colors = AppColors.dark(amoled: amoled);
    final typography = AppTypography.standard(
      textColor: colors.textPrimary,
      secondaryColor: colors.textSecondary,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: AppTypography.fontFamily,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: colors.background,
      colorScheme: ColorScheme.dark(
        surface: colors.surface,
        onSurface: colors.textPrimary,
        primary: colors.accent,
        secondary: colors.accentSecondary,
        onPrimary: Colors.white,
        error: colors.danger,
        onError: Colors.white,
      ),
      dividerColor: colors.separator,
      dividerTheme: DividerThemeData(
        color: colors.separator,
        thickness: 0.5,
        space: 1.0,
      ),
      cardTheme: CardThemeData(
        color: colors.surface,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: AppDimensions.borderRadiusCard,
        ),
        margin: EdgeInsets.zero,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: colors.background,
        foregroundColor: colors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle: SystemUiOverlayStyle.light.copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: Colors.transparent,
        ),
      ),
      splashFactory: InkSparkle.splashFactory,
      extensions: [colors, typography],
    );
  }
}
