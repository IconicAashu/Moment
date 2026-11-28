package com.example.ui.theme

import android.app.Activity
import android.os.Build
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.ColorScheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Shapes
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.dynamicDarkColorScheme
import androidx.compose.material3.dynamicLightColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.unit.dp
import androidx.core.view.WindowCompat
import com.example.data.model.ThemeMode

private val MomentLightColorScheme =
  lightColorScheme(
    primary = MomentLightPrimary,
    onPrimary = MomentLightOnPrimary,
    primaryContainer = MomentLightPrimaryContainer,
    onPrimaryContainer = MomentLightOnPrimaryContainer,
    secondary = MomentLightSecondary,
    onSecondary = MomentLightOnSecondary,
    secondaryContainer = MomentLightSecondaryContainer,
    onSecondaryContainer = MomentLightOnSecondaryContainer,
    tertiary = MomentLightTertiary,
    onTertiary = MomentLightOnTertiary,
    tertiaryContainer = MomentLightTertiaryContainer,
    onTertiaryContainer = MomentLightOnTertiaryContainer,
    background = MomentLightBackground,
    onBackground = MomentLightOnBackground,
    surface = MomentLightSurface,
    onSurface = MomentLightOnSurface,
    surfaceVariant = MomentLightSurfaceVariant,
    onSurfaceVariant = MomentLightOnSurfaceVariant,
    surfaceContainerLowest = MomentLightSurfaceContainerLowest,
    surfaceContainerLow = MomentLightSurfaceContainerLow,
    surfaceContainer = MomentLightSurfaceContainer,
    surfaceContainerHigh = MomentLightSurfaceContainerHigh,
    surfaceContainerHighest = MomentLightSurfaceContainerHighest,
    surfaceDim = MomentLightSurfaceDim,
    outline = MomentLightOutline,
    outlineVariant = MomentLightOutlineVariant,
    inverseSurface = MomentLightInverseSurface,
    inverseOnSurface = MomentLightInverseOnSurface,
    inversePrimary = MomentLightInversePrimary,
    error = MomentLightError,
    onError = MomentLightOnError,
    errorContainer = MomentLightErrorContainer,
    onErrorContainer = MomentLightOnErrorContainer,
  )

private val MomentAmoledDarkColorScheme =
  darkColorScheme(
    primary = MomentDarkPrimary,
    onPrimary = MomentDarkOnPrimary,
    primaryContainer = MomentDarkPrimaryContainer,
    onPrimaryContainer = MomentDarkOnPrimaryContainer,
    secondary = MomentDarkSecondary,
    onSecondary = MomentDarkOnSecondary,
    secondaryContainer = MomentDarkSecondaryContainer,
    onSecondaryContainer = MomentDarkOnSecondaryContainer,
    tertiary = MomentDarkTertiary,
    onTertiary = MomentDarkOnTertiary,
    tertiaryContainer = MomentDarkTertiaryContainer,
    onTertiaryContainer = MomentDarkOnTertiaryContainer,
    background = MomentDarkBackground,
    onBackground = MomentDarkOnBackground,
    surface = MomentDarkSurface,
    onSurface = MomentDarkOnSurface,
    surfaceVariant = MomentDarkSurfaceVariant,
    onSurfaceVariant = MomentDarkOnSurfaceVariant,
    surfaceContainerLowest = MomentDarkSurfaceContainerLowest,
    surfaceContainerLow = MomentDarkSurfaceContainerLow,
    surfaceContainer = MomentDarkSurfaceContainer,
    surfaceContainerHigh = MomentDarkSurfaceContainerHigh,
    surfaceContainerHighest = MomentDarkSurfaceContainerHighest,
    outline = MomentDarkOutline,
    outlineVariant = MomentDarkOutlineVariant,
    inverseSurface = MomentDarkInverseSurface,
    inverseOnSurface = MomentDarkInverseOnSurface,
    error = MomentDarkError,
    onError = MomentDarkOnError,
    errorContainer = MomentDarkErrorContainer,
    onErrorContainer = MomentDarkOnErrorContainer,
  )

val MomentShapes =
  Shapes(
    extraSmall = RoundedCornerShape(8.dp),
    small = RoundedCornerShape(12.dp),
    medium = RoundedCornerShape(16.dp),
    large = RoundedCornerShape(20.dp),
    extraLarge = RoundedCornerShape(28.dp),
  )

val LocalIsAmoledDark = staticCompositionLocalOf { false }

@Composable
fun MomentTheme(
  themeMode: ThemeMode = ThemeMode.LIGHT,
  dynamicColor: Boolean = false,
  forceDark: Boolean? = null,
  content: @Composable () -> Unit,
) {
  val systemDark = isSystemInDarkTheme()
  val isDark =
    forceDark
      ?: when (themeMode) {
        ThemeMode.LIGHT -> false
        ThemeMode.DARK -> true
        ThemeMode.SYSTEM -> systemDark
      }

  val colorScheme: ColorScheme =
    when {
      dynamicColor && Build.VERSION.SDK_INT >= Build.VERSION_CODES.S -> {
        val context = LocalContext.current
        if (isDark) {
          dynamicDarkColorScheme(context).copy(
            background = Color.Black,
            surface = Color.Black,
            surfaceContainerLowest = MomentDarkSurfaceContainerLowest,
            surfaceContainerLow = MomentDarkSurfaceContainerLow,
            surfaceContainer = MomentDarkSurfaceContainer,
            surfaceContainerHigh = MomentDarkSurfaceContainerHigh,
            surfaceContainerHighest = MomentDarkSurfaceContainerHighest,
          )
        } else {
          dynamicLightColorScheme(context)
        }
      }
      isDark -> MomentAmoledDarkColorScheme
      else -> MomentLightColorScheme
    }

  val view = LocalView.current
  if (!view.isInEditMode) {
    SideEffect {
      val window = (view.context as? Activity)?.window
      if (window != null) {
        WindowCompat.getInsetsController(window, view).apply {
          isAppearanceLightStatusBars = !isDark
          isAppearanceLightNavigationBars = !isDark
        }
      }
    }
  }

  CompositionLocalProvider(LocalIsAmoledDark provides isDark) {
    MaterialTheme(
      colorScheme = colorScheme,
      typography = MomentTypography,
      shapes = MomentShapes,
      content = content,
    )
  }
}
