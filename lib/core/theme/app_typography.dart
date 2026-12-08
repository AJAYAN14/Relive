import 'package:flutter/material.dart';

/// 应用程序静态文字排版规范，覆盖全层级语义槽位。
abstract final class AppTypography {
  /// 全局默认文本主题。
  static const TextTheme textTheme = TextTheme(
    displaySmall: TextStyle(
      fontWeight: FontWeight.w700,
      fontSize: 28,
      height: 1.2,
      letterSpacing: -0.4,
    ),
    headlineMedium: TextStyle(
      fontWeight: FontWeight.w700,
      fontSize: 24,
      height: 1.25,
      letterSpacing: -0.25,
    ),
    headlineSmall: TextStyle(
      fontWeight: FontWeight.w700,
      fontSize: 20,
      height: 1.25,
      letterSpacing: -0.1,
    ),
    titleLarge: TextStyle(
      fontWeight: FontWeight.w600,
      fontSize: 20,
      height: 1.3,
      letterSpacing: 0,
    ),
    titleMedium: TextStyle(
      fontWeight: FontWeight.w600,
      fontSize: 16,
      height: 1.35,
      letterSpacing: 0,
    ),
    titleSmall: TextStyle(
      fontWeight: FontWeight.w600,
      fontSize: 14,
      height: 1.35,
      letterSpacing: 0,
    ),
    bodyLarge: TextStyle(
      fontWeight: FontWeight.w400,
      fontSize: 16,
      height: 1.5,
      letterSpacing: 0,
    ),
    bodyMedium: TextStyle(
      fontWeight: FontWeight.w400,
      fontSize: 14,
      height: 1.5,
      letterSpacing: 0,
    ),
    bodySmall: TextStyle(
      fontWeight: FontWeight.w400,
      fontSize: 13,
      height: 1.45,
      letterSpacing: 0,
    ),
    labelLarge: TextStyle(
      fontWeight: FontWeight.w600,
      fontSize: 14,
      height: 1.25,
      letterSpacing: 0.1,
    ),
    labelMedium: TextStyle(
      fontWeight: FontWeight.w500,
      fontSize: 12,
      height: 1.3,
      letterSpacing: 0.2,
    ),
    labelSmall: TextStyle(
      fontWeight: FontWeight.w500,
      fontSize: 12,
      height: 1.3,
      letterSpacing: 0.2,
    ),
  );

  /// 为计数器、进度、时间戳等动态数值附加等宽数字特性。
  static TextStyle tabular(TextStyle? base) {
    return (base ?? const TextStyle()).copyWith(
      fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
    );
  }
}
