import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

/// 按压弹性缩放交互包装组件。
class ReliveBounceTap extends StatefulWidget {
  /// 创建一个按压弹性缩放组件。
  const ReliveBounceTap({
    super.key,
    this.scaleDown = 0.92,
    this.springStiffness = 1500.0,
    this.enabled = true,
    this.hapticsEnabled = false,
    this.onTap,
    required this.child,
  });

  /// 按下状态的目标缩放比例。
  final double scaleDown;

  /// 回弹弹簧刚度系数。
  final double springStiffness;

  /// 是否允许响应点击与按压反馈。
  final bool enabled;

  /// 是否在点击时触发轻量触觉反馈。
  final bool hapticsEnabled;

  /// 点击完成时触发的回调。
  final VoidCallback? onTap;

  /// 被包装的子组件。
  final Widget child;

  @override
  State<ReliveBounceTap> createState() => _ReliveBounceTapState();
}

class _ReliveBounceTapState extends State<ReliveBounceTap>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController.unbounded(vsync: this, value: 1.0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _animateScale(double target) {
    final spring = SpringDescription.withDampingRatio(
      mass: 1.0,
      stiffness: widget.springStiffness,
      ratio: 0.6,
    );
    final simulation = SpringSimulation(
      spring,
      _controller.value,
      target,
      0.0,
    );
    _controller.animateWith(simulation);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.enabled ? (_) => _animateScale(widget.scaleDown) : null,
      onTapUp: widget.enabled ? (_) => _animateScale(1.0) : null,
      onTapCancel: widget.enabled ? () => _animateScale(1.0) : null,
      onTap: widget.enabled
          ? () {
              if (widget.hapticsEnabled) {
                HapticFeedback.selectionClick();
              }
              widget.onTap?.call();
            }
          : null,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Transform.scale(
            scale: _controller.value,
            child: child,
          );
        },
        child: widget.child,
      ),
    );
  }
}
