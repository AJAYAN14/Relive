import 'package:flutter/material.dart';

import '../common/context_extensions.dart';
import '../theme/app_design_tokens.dart';

/// 骨架屏微光扫光渐变加载占位组件，自动适配深浅主题与系统减弱动态效果。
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
    );
    _shimmerAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.fastOutSlowIn,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.isReduced(context)) {
      if (_controller.isAnimating) {
        _controller.stop();
      }
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final base = widget.baseColor ?? semantic.surfaceMuted;
    final highlight = widget.highlightColor ?? semantic.surfaceElevated;

    if (AppMotion.isReduced(context)) {
      return Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: base,
          borderRadius: widget.borderRadius,
        ),
      );
    }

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
