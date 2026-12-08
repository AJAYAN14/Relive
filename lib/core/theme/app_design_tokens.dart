import 'package:flutter/material.dart';

import 'app_colors.dart';

/// 全局统一圆角阶梯。
abstract final class AppRadius {
  static const double sm = 12.0;
  static const double md = 20.0;
  static const double pill = 999.0;

  static const BorderRadius smAll = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdAll = BorderRadius.all(Radius.circular(md));
}

/// 全局统一间距阶梯（组间间距不少于组内间距的 2 倍）。
abstract final class AppSpacing {
  static const double xxs = 4.0;
  static const double xs = 8.0;
  static const double sm = 12.0;
  static const double md = 16.0;
  static const double lg = 20.0;
  static const double xl = 24.0;
  static const double xxl = 32.0;
}

/// 全局响应式断点与容器宽度约束（适配手机与平板）。
abstract final class AppBreakpoints {
  static const double tabletWidth = 600.0;
  static const double expandedWidth = 840.0;

  static const double contentMaxWidth = 680.0;
  static const double modalMaxWidth = 560.0;
  static const double floatingNavMaxWidth = 440.0;
  static const double cardMaxWidth = 440.0;
  static const double cardMaxHeight = 580.0;
}

/// 全局动效时长、曲线与系统减弱动态效果降级策略。
abstract final class AppMotion {
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration medium = Duration(milliseconds: 240);
  static const Duration slow = Duration(milliseconds: 360);

  static const Curve standardCurve = Curves.easeOutCubic;
  static const Curve emphasizeCurve = Curves.easeOutBack;

  /// 根据系统无障碍设置返回有效动画时长；启用减弱动画时归零。
  static Duration resolveDuration(BuildContext context, Duration duration) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return Duration.zero;
    }
    return duration;
  }

  /// 判断当前上下文是否关闭或减弱动态效果。
  static bool isReduced(BuildContext context) {
    return MediaQuery.disableAnimationsOf(context);
  }
}

/// 双模式语义颜色扩展，供页面与控件获取统一高对比度表面与状态色。
@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  const AppSemanticColors({
    required this.canvas,
    required this.surface,
    required this.surfaceElevated,
    required this.surfaceMuted,
    required this.borderSubtle,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.accent,
    required this.onAccent,
    required this.accentSoft,
    required this.onAccentSoft,
    required this.success,
    required this.successSoft,
    required this.onSuccessSoft,
    required this.warning,
    required this.warningSoft,
    required this.onWarningSoft,
    required this.info,
    required this.infoSoft,
    required this.onInfoSoft,
    required this.danger,
    required this.dangerSoft,
    required this.onDangerSoft,
    required this.navSurface,
    required this.navUnselected,
    required this.scrim,
  });

  final Color canvas;
  final Color surface;
  final Color surfaceElevated;
  final Color surfaceMuted;
  final Color borderSubtle;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color accent;
  final Color onAccent;
  final Color accentSoft;
  final Color onAccentSoft;
  final Color success;
  final Color successSoft;
  final Color onSuccessSoft;
  final Color warning;
  final Color warningSoft;
  final Color onWarningSoft;
  final Color info;
  final Color infoSoft;
  final Color onInfoSoft;
  final Color danger;
  final Color dangerSoft;
  final Color onDangerSoft;
  final Color navSurface;
  final Color navUnselected;
  final Color scrim;

  static const AppSemanticColors light = AppSemanticColors(
    canvas: AppColors.reliveCanvasLight,
    surface: AppColors.reliveWhite,
    surfaceElevated: AppColors.reliveWhite,
    surfaceMuted: AppColors.reliveSurfaceMutedLight,
    borderSubtle: AppColors.reliveBorderLight,
    textPrimary: AppColors.reliveInkLight,
    textSecondary: AppColors.reliveInkSecondaryLight,
    textMuted: AppColors.reliveInkMutedLight,
    accent: AppColors.reliveAccentLight,
    onAccent: AppColors.reliveWhite,
    accentSoft: AppColors.reliveAccentContainerLight,
    onAccentSoft: AppColors.reliveAccentOnContainerLight,
    success: AppColors.reliveSuccessLight,
    successSoft: AppColors.reliveSuccessSoftLight,
    onSuccessSoft: AppColors.reliveSuccessLight,
    warning: AppColors.reliveWarningLight,
    warningSoft: AppColors.reliveWarningSoftLight,
    onWarningSoft: AppColors.reliveWarningLight,
    info: AppColors.reliveInfoLight,
    infoSoft: AppColors.reliveInfoSoftLight,
    onInfoSoft: AppColors.reliveInfoLight,
    danger: AppColors.reliveDangerLight,
    dangerSoft: AppColors.reliveDangerSoftLight,
    onDangerSoft: AppColors.reliveDangerOnSoftLight,
    navSurface: AppColors.reliveWhite,
    navUnselected: Color(0xA618181B),
    scrim: Color(0x8818181B),
  );

  static const AppSemanticColors dark = AppSemanticColors(
    canvas: AppColors.reliveCanvasDark,
    surface: AppColors.reliveSurfaceDark,
    surfaceElevated: AppColors.reliveSurfaceElevatedDark,
    surfaceMuted: AppColors.reliveSurfaceElevatedDark,
    borderSubtle: AppColors.reliveBorderDark,
    textPrimary: AppColors.reliveInkDark,
    textSecondary: AppColors.reliveInkSecondaryDark,
    textMuted: AppColors.reliveInkSecondaryDark,
    accent: AppColors.reliveAccentDark,
    onAccent: AppColors.reliveInkLight,
    accentSoft: AppColors.reliveAccentContainerDark,
    onAccentSoft: AppColors.reliveAccentOnContainerDark,
    success: AppColors.reliveSuccessDark,
    successSoft: AppColors.reliveSuccessSoftDark,
    onSuccessSoft: AppColors.reliveSuccessDark,
    warning: AppColors.reliveWarningDark,
    warningSoft: AppColors.reliveWarningSoftDark,
    onWarningSoft: AppColors.reliveWarningDark,
    info: AppColors.reliveInfoDark,
    infoSoft: AppColors.reliveInfoSoftDark,
    onInfoSoft: AppColors.reliveInfoDark,
    danger: AppColors.reliveDangerDark,
    dangerSoft: AppColors.reliveDangerSoftDark,
    onDangerSoft: AppColors.reliveDangerOnSoftDark,
    navSurface: AppColors.reliveNavDark,
    navUnselected: Color(0xADF4F4F5),
    scrim: Color(0xB3000000),
  );

  @override
  AppSemanticColors copyWith({
    Color? canvas,
    Color? surface,
    Color? surfaceElevated,
    Color? surfaceMuted,
    Color? borderSubtle,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? accent,
    Color? onAccent,
    Color? accentSoft,
    Color? onAccentSoft,
    Color? success,
    Color? successSoft,
    Color? onSuccessSoft,
    Color? warning,
    Color? warningSoft,
    Color? onWarningSoft,
    Color? info,
    Color? infoSoft,
    Color? onInfoSoft,
    Color? danger,
    Color? dangerSoft,
    Color? onDangerSoft,
    Color? navSurface,
    Color? navUnselected,
    Color? scrim,
  }) {
    return AppSemanticColors(
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      accentSoft: accentSoft ?? this.accentSoft,
      onAccentSoft: onAccentSoft ?? this.onAccentSoft,
      success: success ?? this.success,
      successSoft: successSoft ?? this.successSoft,
      onSuccessSoft: onSuccessSoft ?? this.onSuccessSoft,
      warning: warning ?? this.warning,
      warningSoft: warningSoft ?? this.warningSoft,
      onWarningSoft: onWarningSoft ?? this.onWarningSoft,
      info: info ?? this.info,
      infoSoft: infoSoft ?? this.infoSoft,
      onInfoSoft: onInfoSoft ?? this.onInfoSoft,
      danger: danger ?? this.danger,
      dangerSoft: dangerSoft ?? this.dangerSoft,
      onDangerSoft: onDangerSoft ?? this.onDangerSoft,
      navSurface: navSurface ?? this.navSurface,
      navUnselected: navUnselected ?? this.navUnselected,
      scrim: scrim ?? this.scrim,
    );
  }

  @override
  AppSemanticColors lerp(covariant ThemeExtension<AppSemanticColors>? other, double t) {
    if (other is! AppSemanticColors) {
      return this;
    }
    return AppSemanticColors(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      onAccentSoft: Color.lerp(onAccentSoft, other.onAccentSoft, t)!,
      success: Color.lerp(success, other.success, t)!,
      successSoft: Color.lerp(successSoft, other.successSoft, t)!,
      onSuccessSoft: Color.lerp(onSuccessSoft, other.onSuccessSoft, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningSoft: Color.lerp(warningSoft, other.warningSoft, t)!,
      onWarningSoft: Color.lerp(onWarningSoft, other.onWarningSoft, t)!,
      info: Color.lerp(info, other.info, t)!,
      infoSoft: Color.lerp(infoSoft, other.infoSoft, t)!,
      onInfoSoft: Color.lerp(onInfoSoft, other.onInfoSoft, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerSoft: Color.lerp(dangerSoft, other.dangerSoft, t)!,
      onDangerSoft: Color.lerp(onDangerSoft, other.onDangerSoft, t)!,
      navSurface: Color.lerp(navSurface, other.navSurface, t)!,
      navUnselected: Color.lerp(navUnselected, other.navUnselected, t)!,
      scrim: Color.lerp(scrim, other.scrim, t)!,
    );
  }
}
