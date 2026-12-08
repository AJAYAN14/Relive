import 'package:flutter/material.dart';

import '../common/context_extensions.dart';
import '../theme/app_design_tokens.dart';
import 'relive_bounce_tap.dart';

/// 统一圆形顶栏返回按钮组件，提供 48x48 无障碍触控命中区。
class ReliveBackButton extends StatelessWidget {
  /// 创建一个圆形返回按钮。
  const ReliveBackButton({
    super.key,
    this.tooltip,
    this.icon = Icons.arrow_back,
    this.overlayStyle = false,
    required this.onTap,
  });

  /// 无障碍提示标签。
  final String? tooltip;

  /// 展示图标，默认为系统方向自适应返回箭头。
  final IconData icon;

  /// 是否以深色半透明浮层模式渲染（用于媒体大图顶部）。
  final bool overlayStyle;

  /// 点击返回时触发的回调。
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final bgColor = overlayStyle
        ? semantic.scrim
        : semantic.surfaceElevated;
    final fgColor = overlayStyle ? Colors.white : semantic.textPrimary;
    final border = overlayStyle
        ? Border.all(color: Colors.white.withValues(alpha: 0.22), width: 1)
        : Border.all(color: semantic.borderSubtle, width: 1);

    return ReliveBounceTap(
      semanticsButton: true,
      semanticsLabel: tooltip,
      focusBorderRadius: const BorderRadius.all(Radius.circular(AppRadius.pill)),
      onTap: onTap,
      child: SizedBox(
        width: 48,
        height: 48,
        child: Center(
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: bgColor,
              border: border,
            ),
            alignment: Alignment.center,
            child: Icon(
              icon,
              size: 20,
              color: fgColor,
            ),
          ),
        ),
      ),
    );
  }
}
