import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_design_tokens.dart';
import 'app_typography.dart';

/// 应用程序静态主题配置，统一亮暗双模式语义配色与组件默认规范。
abstract final class AppTheme {
  static const ColorScheme _lightColorScheme = ColorScheme.light(
    primary: AppColors.reliveAccentLight,
    onPrimary: AppColors.reliveWhite,
    primaryContainer: AppColors.reliveAccentContainerLight,
    onPrimaryContainer: AppColors.reliveAccentOnContainerLight,
    secondary: AppColors.reliveInkSecondaryLight,
    onSecondary: AppColors.reliveWhite,
    tertiary: AppColors.reliveInfoLight,
    onTertiary: AppColors.reliveWhite,
    surface: AppColors.reliveWhite,
    onSurface: AppColors.reliveInkLight,
    surfaceContainerHighest: AppColors.reliveSurfaceMutedLight,
    onSurfaceVariant: AppColors.reliveInkSecondaryLight,
    outline: AppColors.reliveBorderLight,
    outlineVariant: AppColors.reliveBorderLight,
    error: AppColors.reliveDangerLight,
    onError: AppColors.reliveWhite,
    errorContainer: AppColors.reliveDangerSoftLight,
    onErrorContainer: AppColors.reliveDangerOnSoftLight,
  );

  static const ColorScheme _darkColorScheme = ColorScheme.dark(
    primary: AppColors.reliveAccentDark,
    onPrimary: AppColors.reliveInkLight,
    primaryContainer: AppColors.reliveAccentContainerDark,
    onPrimaryContainer: AppColors.reliveAccentOnContainerDark,
    secondary: AppColors.reliveInkSecondaryDark,
    onSecondary: AppColors.reliveInkLight,
    tertiary: AppColors.reliveInfoDark,
    onTertiary: AppColors.reliveInkLight,
    surface: AppColors.reliveSurfaceDark,
    onSurface: AppColors.reliveInkDark,
    surfaceContainerHighest: AppColors.reliveSurfaceElevatedDark,
    onSurfaceVariant: AppColors.reliveInkSecondaryDark,
    outline: AppColors.reliveBorderDark,
    outlineVariant: AppColors.reliveBorderDark,
    error: AppColors.reliveDangerDark,
    onError: AppColors.reliveInkLight,
    errorContainer: AppColors.reliveDangerSoftDark,
    onErrorContainer: AppColors.reliveDangerOnSoftDark,
  );

  static ThemeData _buildTheme({
    required ColorScheme colorScheme,
    required AppSemanticColors semanticColors,
  }) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: semanticColors.canvas,
      textTheme: AppTypography.textTheme.apply(
        bodyColor: colorScheme.onSurface,
        displayColor: colorScheme.onSurface,
      ),
      dividerTheme: DividerThemeData(
        color: semanticColors.borderSubtle,
        thickness: 1,
        space: 1,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: semanticColors.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
        titleTextStyle: AppTypography.textTheme.titleLarge?.copyWith(
          color: semanticColors.textPrimary,
        ),
        contentTextStyle: AppTypography.textTheme.bodyMedium?.copyWith(
          color: semanticColors.textSecondary,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: semanticColors.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.md)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.smAll),
          textStyle: AppTypography.textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          side: BorderSide(color: semanticColors.borderSubtle),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.smAll),
          textStyle: AppTypography.textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 44),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.smAll),
          textStyle: AppTypography.textTheme.labelLarge,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: semanticColors.surfaceElevated,
        contentTextStyle: AppTypography.textTheme.bodyMedium?.copyWith(
          color: semanticColors.textPrimary,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.smAll,
          side: BorderSide(color: semanticColors.borderSubtle),
        ),
      ),
      extensions: <ThemeExtension<dynamic>>[semanticColors],
    );
  }

  /// 浅色主题。
  static ThemeData get light => _buildTheme(
        colorScheme: _lightColorScheme,
        semanticColors: AppSemanticColors.light,
      );

  /// 深色主题。
  static ThemeData get dark => _buildTheme(
        colorScheme: _darkColorScheme,
        semanticColors: AppSemanticColors.dark,
      );
}
