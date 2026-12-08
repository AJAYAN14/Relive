import 'package:flutter/material.dart';

import 'relive_bounce_tap.dart';

/// 统一圆形顶栏返回按钮组件。
class ReliveBackButton extends StatelessWidget {
  /// 创建一个圆形返回按钮。
  const ReliveBackButton({
    super.key,
    this.tooltip,
    required this.onTap,
  });

  /// 无障碍提示标签。
  final String? tooltip;

  /// 点击返回时触发的回调。
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      label: tooltip,
      child: ReliveBounceTap(
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: colorScheme.onSurface.withValues(alpha: 0.05),
          ),
          alignment: Alignment.center,
          child: Icon(
            Icons.arrow_back,
            size: 24,
            color: colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}
