import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// 骨架屏微光扫光渐变加载占位组件。
class ReliveSkeletonLoader extends StatefulWidget {
  /// 创建一个骨架屏占位组件。
  const ReliveSkeletonLoader({
    super.key,
    this.width,
    this.height,
    this.borderRadius,
    this.baseColor,
    this.highlightColor,
  });

  /// 可选固定宽度。
  final double? width;

  /// 可选固定高度。
  final double? height;

  /// 可选圆角半径。
  final BorderRadiusGeometry? borderRadius;

  /// 基础背景色。
  final Color? baseColor;

  /// 扫光高亮色。
  final Color? highlightColor;

  @override
  State<ReliveSkeletonLoader> createState() => _ReliveSkeletonLoaderState();
}

class _ReliveSkeletonLoaderState extends State<ReliveSkeletonLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _shimmerAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
    _shimmerAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.fastOutSlowIn,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = widget.baseColor ?? AppColors.reliveGray200.withValues(alpha: 0.3);
    final highlight =
        widget.highlightColor ?? AppColors.reliveGray100.withValues(alpha: 0.6);

    return AnimatedBuilder(
      animation: _shimmerAnimation,
      builder: (context, _) {
        final offset = -1.0 + _shimmerAnimation.value * 2.0;
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: widget.borderRadius,
            gradient: LinearGradient(
              begin: Alignment(offset - 1.0, offset - 1.0),
              end: Alignment(offset + 1.0, offset + 1.0),
              colors: <Color>[base, highlight, base],
            ),
          ),
        );
      },
    );
  }
}
