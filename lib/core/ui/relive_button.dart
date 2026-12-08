import 'package:flutter/material.dart';

import '../common/context_extensions.dart';
import '../theme/app_design_tokens.dart';
import 'relive_bounce_tap.dart';

/// 统一胶囊/圆角交互按钮组件，支持自适配高度与无障碍语义。
class ReliveButton extends StatelessWidget {
  /// 创建一个轻量交互按钮。
  const ReliveButton({
    super.key,
    this.backgroundColor,
    this.foregroundColor,
    this.borderColor,
    this.height = 48.0,
    this.horizontalPadding = AppSpacing.lg,
    this.enabled = true,
    this.isPrimary = false,
    this.expandWidth = false,
    this.semanticsLabel,
    this.onTap,
    required this.child,
  });

  /// 按钮背景色。
  final Color? backgroundColor;

  /// 按钮内部文本与图标默认前景色。
  final Color? foregroundColor;

  /// 可选边框色。
  final Color? borderColor;

  /// 按钮最小高度（默认 48dp，随文字缩放安全扩展）。
  final double height;

  /// 水平方向内边距。
  final double horizontalPadding;

  /// 是否允许点击交互。
  final bool enabled;

  /// 未指定背景色时，是否以主题主强调色渲染。
  final bool isPrimary;

  /// 是否横向撑满父容器。
  final bool expandWidth;

  /// 无障碍语义标签。
  final String? semanticsLabel;

  /// 点击事件回调。
  final VoidCallback? onTap;

  /// 按钮内部展示内容。
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final resolvedBg = backgroundColor ??
        (isPrimary ? semantic.accent : semantic.surfaceMuted);
    final resolvedFg = foregroundColor ??
        (isPrimary ? semantic.onAccent : semantic.textPrimary);

    return ReliveBounceTap(
      enabled: enabled && onTap != null,
      semanticsButton: true,
      semanticsLabel: semanticsLabel,
      focusBorderRadius: const BorderRadius.all(Radius.circular(AppRadius.pill)),
      onTap: onTap,
      child: Opacity(
        opacity: enabled ? 1.0 : 0.42,
        child: Container(
          constraints: BoxConstraints(minHeight: height),
          padding: EdgeInsets.symmetric(
            horizontal: horizontalPadding,
            vertical: AppSpacing.xs,
          ),
          decoration: ShapeDecoration(
            color: resolvedBg,
            shape: StadiumBorder(
              side: borderColor != null
                  ? BorderSide(color: borderColor!, width: 1)
                  : BorderSide.none,
            ),
          ),
          child: IconTheme.merge(
            data: IconThemeData(color: resolvedFg, size: 18),
            child: DefaultTextStyle.merge(
              style: (textTheme.labelLarge ?? const TextStyle()).copyWith(
                color: resolvedFg,
              ),
              child: Row(
                mainAxisSize:
                    expandWidth ? MainAxisSize.max : MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Flexible(child: child),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
