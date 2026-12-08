import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// 从 0 平滑翻滚至目标数值的动态数字文本组件，支持节流触觉反馈。
class ReliveRollingText extends StatefulWidget {
  /// 创建一个动态数字文本组件。
  const ReliveRollingText({
    required this.targetValue,
    super.key,
    this.format,
    this.style,
    this.color,
    this.duration = const Duration(milliseconds: 1500),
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
  int _lastHapticMs = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _resolveDuration(widget.targetValue),
    );
    _configureAnimation();
    _controller.addListener(_onTick);
    _startIfNeeded();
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
      final ms = (targetFloat * 20).toInt().clamp(300, 1000);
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
      CurvedAnimation(parent: _controller, curve: Curves.fastOutSlowIn),
    );
  }

  void _startIfNeeded() {
    if (!widget.shouldAnimate || widget.stopAnimation) {
      _controller.value = 1.0;
      return;
    }
    _controller.forward(from: 0.0);
  }

  void _onTick() {
    final shouldVibrate = _controller.isAnimating &&
        !widget.stopAnimation &&
        widget.enableHaptics &&
        widget.hapticsEnabled;
    if (!shouldVibrate) {
      return;
    }
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (nowMs - _lastHapticMs >= 60) {
      _lastHapticMs = nowMs;
      HapticFeedback.selectionClick();
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onTick);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final effectiveStyle = widget.color != null
        ? (widget.style ?? const TextStyle()).copyWith(color: widget.color)
        : widget.style;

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
