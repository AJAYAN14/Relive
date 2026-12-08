import 'package:flutter/material.dart';

/// 应用程序静态文字排版规范。
abstract final class AppTypography {
  /// 全局默认文本主题。
  static const TextTheme textTheme = TextTheme(
    bodyLarge: TextStyle(
      fontWeight: FontWeight.w400,
      fontSize: 16,
      height: 24 / 16,
      letterSpacing: 0.5,
    ),
    titleLarge: TextStyle(
      fontWeight: FontWeight.w600,
      fontSize: 22,
      height: 28 / 22,
      letterSpacing: 0,
    ),
    labelSmall: TextStyle(
      fontWeight: FontWeight.w500,
      fontSize: 11,
      height: 16 / 11,
      letterSpacing: 0.5,
    ),
  );
}
