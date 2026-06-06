package com.boxim.core.ui.theme

import androidx.compose.material3.lightColorScheme
import androidx.compose.ui.graphics.Color

val BoxImLightColorScheme = lightColorScheme(
    primary = BoxImColors.Primary.main,
    onPrimary = BoxImColors.Primary.onPrimary,
    primaryContainer = BoxImColors.Primary.light9,
    onPrimaryContainer = BoxImColors.Primary.main,
    secondary = BoxImColors.Status.info,
    onSecondary = Color.White,
    error = BoxImColors.Status.error,
    onError = Color.White,
    background = BoxImColors.Background.default,
    onBackground = BoxImColors.Text.primary,
    surface = BoxImColors.Background.surface,
    onSurface = BoxImColors.Text.primary,
    surfaceVariant = BoxImColors.Background.surfaceVariant,
    onSurfaceVariant = BoxImColors.Text.secondary,
    outline = BoxImColors.Border.default,
    outlineVariant = BoxImColors.Border.strong
)
