import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// 沉浸式全屏大图查看组件，支持手势双指缩放、拖拽平移与轻触关闭。
class FullScreenImageViewer extends StatelessWidget {
  /// 创建一个全屏大图查看器。
  const FullScreenImageViewer({
    super.key,
    this.onDismiss,
    required this.child,
  });

  /// 轻触查看区域时触发的关闭回调。
  final VoidCallback? onDismiss;

  /// 要全屏展示的图像或媒体组件。
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.reliveBlack,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onDismiss,
        child: InteractiveViewer(
          minScale: 1.0,
          maxScale: 5.0,
          child: Center(child: child),
        ),
      ),
    );
  }
}
