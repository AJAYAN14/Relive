import 'package:flutter/material.dart';

import '../theme/app_design_tokens.dart';
import '../theme/app_typography.dart';

/// 从 0 平滑翻滚至目标数值的动态数字文本组件，默认启用等宽数字并支持减弱动态效果。
class ReliveRollingText extends StatefulWidget {
  /// 创建一个动态数字文本组件。
  const ReliveRollingText({
    required this.targetValue,
    super.key,
    this.format,
    this.style,
    this.color,
    this.duration = const Duration(milliseconds: 900),
    this.shouldAnimate = true,
    this.stopAnimation = false,
    this.enableHaptics = true,
    this.hapticsEnabled = true,
  });

  /// 目标数值。
  final num targetValue;

  /// 数值格式化函数。
  final String Function(double value)? format;

  /// 文本排版样式。
  final TextStyle? style;

  /// 文本颜色。
  final Color? color;

  /// 基础动画时长。
  final Duration duration;

  /// 是否播放翻滚入场动画。
  final bool shouldAnimate;

  /// 是否立即终止动画并跳转至终态。
  final bool stopAnimation;

  /// 组件自身是否开启触觉反馈。
  final bool enableHaptics;

  /// 全局触觉反馈配置开关。
  final bool hapticsEnabled;

  @override
  State<ReliveRollingText> createState() => _ReliveRollingTextState();
}

class _ReliveRollingTextState extends State<ReliveRollingText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _valueAnimation;
  bool _hasInitialized = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _resolveDuration(widget.targetValue),
    );
    _configureAnimation();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_hasInitialized) {
      _hasInitialized = true;
      _startIfNeeded();
    }
  }

  @override
  void didUpdateWidget(covariant ReliveRollingText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.stopAnimation && !oldWidget.stopAnimation) {
      _controller.value = 1.0;
      return;
    }
    if (widget.targetValue != oldWidget.targetValue ||
        widget.shouldAnimate != oldWidget.shouldAnimate) {
      _controller.duration = _resolveDuration(widget.targetValue);
      _configureAnimation();
      _startIfNeeded();
    }
  }

  Duration _resolveDuration(num target) {
    final targetFloat = target.toDouble();
    if (targetFloat < 50) {
      final ms = (targetFloat * 18).toInt().clamp(240, 750);
      return Duration(milliseconds: ms);
    }
    return widget.duration;
  }

  void _configureAnimation() {
    final targetFloat = widget.targetValue.toDouble();
    _valueAnimation = Tween<double>(
      begin: widget.shouldAnimate ? 0.0 : targetFloat,
      end: targetFloat,
    ).animate(
      CurvedAnimation(parent: _controller, curve: AppMotion.standardCurve),
    );
  }

  void _startIfNeeded() {
    if (!widget.shouldAnimate ||
        widget.stopAnimation ||
        AppMotion.isReduced(context)) {
      _controller.value = 1.0;
      return;
    }
    _controller.forward(from: 0.0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final inherited = DefaultTextStyle.of(context).style;
    final merged = AppTypography.tabular(inherited.merge(widget.style));
    final effectiveStyle =
        widget.color != null ? merged.copyWith(color: widget.color) : merged;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final current = _valueAnimation.value;
        final text = widget.format != null
            ? widget.format!(current)
            : current.round().toString();
        return Text(text, style: effectiveStyle);
      },
    );
  }
}
