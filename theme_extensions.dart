import 'package:material_ui/material_ui.dart';
import 'color_tokens.dart';
import 'typography.dart';

/// Ergonomic accessors for MOMENT semantic theme tokens.
extension ThemeExtensions on BuildContext {
  AppColors get colors {
    final colors = Theme.of(this).extension<AppColors>();
    assert(colors != null, 'AppColors extension is missing in current ThemeData');
    return colors ?? AppColors.dark();
  }

  AppTypography get typography {
    final typography = Theme.of(this).extension<AppTypography>();
    assert(typography != null, 'AppTypography extension is missing in current ThemeData');
    return typography ??
        AppTypography.standard(
          textColor: const Color(0xFFF5F3F0),
          secondaryColor: const Color(0xFFAFA9A2),
        );
  }

  Brightness get brightness => Theme.of(this).brightness;
  bool get isDark => brightness == Brightness.dark;
}
