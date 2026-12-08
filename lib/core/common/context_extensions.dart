import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../theme/app_design_tokens.dart';

/// 应用常用上下文访问扩展（文案、主题与响应式辅助）。
extension ReliveBuildContextExtension on BuildContext {
  /// 获取当前上下文的多语言文案对象。
  AppLocalizations get l10n => AppLocalizations.of(this);

  /// 获取当前主题配色方案。
  ColorScheme get colorScheme => Theme.of(this).colorScheme;

  /// 获取当前主题字体排版阶梯。
  TextTheme get textTheme => Theme.of(this).textTheme;

  /// 获取当前双模式语义颜色扩展；若测试树未挂载则回退亮色默认配置。
  AppSemanticColors get semanticColors =>
      Theme.of(this).extension<AppSemanticColors>() ?? AppSemanticColors.light;

  /// 当前是否应遵循系统“减弱动态效果”设置。
  bool get disableAnimations => MediaQuery.disableAnimationsOf(this);

  /// 当前视口是否处于平板或宽屏断点（宽度 >= 600）。
  bool get isWideLayout =>
      MediaQuery.sizeOf(this).width >= AppBreakpoints.tabletWidth;
}
