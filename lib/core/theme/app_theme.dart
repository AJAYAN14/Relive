import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_typography.dart';

/// 应用程序静态主题配置，禁止任何动态壁纸取色或色调自动推导。
abstract final class AppTheme {
  static const ColorScheme _lightColorScheme = ColorScheme.light(
    primary: AppColors.relivePrimary,
    onPrimary: AppColors.reliveWhite,
    primaryContainer: AppColors.relivePrimaryContainer,
    onPrimaryContainer: AppColors.relivePrimary,
    secondary: AppColors.reliveGray600,
    onSecondary: AppColors.reliveWhite,
    tertiary: AppColors.reliveBlue500,
    surface: AppColors.reliveWhite,
    onSurface: AppColors.reliveGray900,
    surfaceContainerHighest: AppColors.reliveGray100,
    onSurfaceVariant: AppColors.reliveGray700,
    outline: AppColors.reliveGray200,
    error: AppColors.reliveRed600,
    onError: AppColors.reliveWhite,
  );

  static const ColorScheme _darkColorScheme = ColorScheme.dark(
    primary: AppColors.relivePrimaryLight,
    onPrimary: AppColors.reliveBlack,
    primaryContainer: AppColors.relivePrimary,
    onPrimaryContainer: AppColors.reliveWhite,
    secondary: AppColors.reliveGray400,
    onSecondary: AppColors.reliveBlack,
    tertiary: AppColors.reliveBlue400,
    surface: AppColors.reliveGray900,
    onSurface: AppColors.reliveWhite,
    surfaceContainerHighest: AppColors.reliveGray800,
    onSurfaceVariant: AppColors.reliveGray300,
    outline: AppColors.reliveGray700,
    error: AppColors.reliveRed500,
    onError: AppColors.reliveWhite,
  );

  /// 浅色主题。
  static ThemeData get light => ThemeData(
        useMaterial3: true,
        colorScheme: _lightColorScheme,
        scaffoldBackgroundColor: AppColors.reliveGray50,
        textTheme: AppTypography.textTheme,
      );

  /// 深色主题。
  static ThemeData get dark => ThemeData(
        useMaterial3: true,
        colorScheme: _darkColorScheme,
        scaffoldBackgroundColor: AppColors.reliveBlack,
        textTheme: AppTypography.textTheme,
      );
}
