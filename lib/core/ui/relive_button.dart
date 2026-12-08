import 'package:flutter/material.dart';

import 'relive_bounce_tap.dart';

/// 胶囊形状轻量交互按钮组件。
class ReliveButton extends StatelessWidget {
  /// 创建一个胶囊形状轻量交互按钮。
  const ReliveButton({
    super.key,
    this.backgroundColor,
    this.foregroundColor,
    this.height = 48.0,
    this.horizontalPadding = 16.0,
    this.enabled = true,
    this.onTap,
    required this.child,
  });

  /// 按钮背景色。
  final Color? backgroundColor;

  /// 按钮内部文本与图标默认前景色。
  final Color? foregroundColor;

  /// 按钮固定高度。
  final double height;

  /// 水平方向内边距。
  final double horizontalPadding;

  /// 是否允许点击交互。
  final bool enabled;

  /// 点击事件回调。
  final VoidCallback? onTap;

  /// 按钮内部展示内容。
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final resolvedBg = backgroundColor ?? colorScheme.surfaceContainerHighest;
    final resolvedFg = foregroundColor ?? colorScheme.onSurface;

    return ReliveBounceTap(
      enabled: enabled && onTap != null,
      onTap: onTap,
      child: Opacity(
        opacity: enabled ? 1.0 : 0.38,
        child: Container(
          height: height,
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
          decoration: ShapeDecoration(
            color: resolvedBg,
            shape: const StadiumBorder(),
          ),
          child: IconTheme.merge(
            data: IconThemeData(color: resolvedFg),
            child: DefaultTextStyle.merge(
              style: TextStyle(color: resolvedFg),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[child],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
