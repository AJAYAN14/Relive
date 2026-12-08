import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../theme/app_design_tokens.dart';
import 'relive_back_button.dart';

/// 沉浸式全屏大图查看组件，支持手势双指缩放、拖拽平移、轻触与键盘 Esc 关闭。
class FullScreenImageViewer extends StatelessWidget {
  /// 创建一个全屏大图查看器。
  const FullScreenImageViewer({
    super.key,
    this.onDismiss,
    this.closeTooltip,
    required this.child,
  });

  /// 轻触查看区域或按关闭动作时触发的关闭回调。
  final VoidCallback? onDismiss;

  /// 关闭按钮无障碍提示标签。
  final String? closeTooltip;

  /// 要全屏展示的图像或媒体组件。
  final Widget child;

  @override
  Widget build(BuildContext context) {
    Widget content = ColoredBox(
      color: AppColors.reliveCanvasDark,
      child: Stack(
        children: <Widget>[
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onDismiss,
              child: InteractiveViewer(
                minScale: 1.0,
                maxScale: 5.0,
                child: Center(child: child),
              ),
            ),
          ),
          if (onDismiss != null)
            Positioned(
              top: AppSpacing.sm,
              right: AppSpacing.md,
              child: SafeArea(
                bottom: false,
                child: ReliveBackButton(
                  icon: Icons.close,
                  overlayStyle: true,
                  tooltip: closeTooltip ??
                      MaterialLocalizations.of(context).closeButtonTooltip,
                  onTap: onDismiss!,
                ),
              ),
            ),
        ],
      ),
    );

    if (onDismiss != null) {
      content = CallbackShortcuts(
        bindings: <ShortcutActivator, VoidCallback>{
          const SingleActivator(LogicalKeyboardKey.escape): onDismiss!,
        },
        child: Focus(
          autofocus: true,
          child: content,
        ),
      );
    }

    return content;
  }
}
