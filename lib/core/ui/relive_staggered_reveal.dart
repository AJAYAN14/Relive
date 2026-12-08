import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/app_design_tokens.dart';

/// 列表项或卡片错落入场动画包装组件，遵循系统减弱动态效果设置。
class ReliveStaggeredReveal extends StatefulWidget {
  /// 创建一个错落入场包装组件。
  const ReliveStaggeredReveal({
    required this.index,
    super.key,
    this.revealKey,
    this.baseDelay = const Duration(milliseconds: 40),
    this.duration = const Duration(milliseconds: 280),
    this.offsetY = 24.0,
    this.skipAnimation = false,
    required this.child,
  });

  /// 当前项在序列中的索引，用于计算错落起始延时。
  final int index;

  /// 用于外部主动重置入场动画的键值。
  final Object? revealKey;

  /// 每一级索引递增的延时时长。
  final Duration baseDelay;

  /// 主动画参考时长。
  final Duration duration;

  /// 初始垂直入场偏移像素。
  final double offsetY;

  /// 是否跳过入场动画并直接显示终态。
  final bool skipAnimation;

  /// 要应用入场效果的子组件。
  final Widget child;

  @override
  State<ReliveStaggeredReveal> createState() => _ReliveStaggeredRevealState();
}

class _ReliveStaggeredRevealState extends State<ReliveStaggeredReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _alphaAnimation;
  late final Animation<double> _offsetAnimation;
  Timer? _delayTimer;
  bool _hasStarted = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
      value: widget.skipAnimation ? 1.0 : 0.0,
    );
    _alphaAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.85, curve: AppMotion.standardCurve),
    );
    _offsetAnimation = CurvedAnimation(
      parent: _controller,
      curve: AppMotion.standardCurve,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.skipAnimation || AppMotion.isReduced(context)) {
      _delayTimer?.cancel();
      _controller.value = 1.0;
      _hasStarted = true;
      return;
    }
    if (!_hasStarted) {
      _hasStarted = true;
      _scheduleStart();
    }
  }

  @override
  void didUpdateWidget(covariant ReliveStaggeredReveal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.skipAnimation || AppMotion.isReduced(context)) {
      _delayTimer?.cancel();
      _controller.value = 1.0;
      return;
    }
    if (widget.revealKey != null && widget.revealKey != oldWidget.revealKey) {
      _delayTimer?.cancel();
      _controller.value = 0.0;
      _scheduleStart();
    }
  }

  void _scheduleStart() {
    final delay = widget.baseDelay * widget.index.clamp(0, 12);
    if (delay == Duration.zero) {
      _controller.forward();
      return;
    }
    _delayTimer = Timer(delay, () {
      if (mounted) {
        _controller.forward();
      }
    });
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.skipAnimation || AppMotion.isReduced(context)) {
      return widget.child;
    }
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final alpha = _alphaAnimation.value.clamp(0.0, 1.0);
        final translateY = widget.offsetY * (1.0 - _offsetAnimation.value);
        return Opacity(
          opacity: alpha,
          child: Transform.translate(
            offset: Offset(0, translateY),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}
