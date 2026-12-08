import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../common/context_extensions.dart';
import '../theme/app_design_tokens.dart';

/// 带有步长吸附、无障碍语义与键盘微调支持的胶囊滑块组件。
class ReliveSlider extends StatefulWidget {
  /// 创建一个滑块组件。
  const ReliveSlider({
    required this.value,
    super.key,
    this.min = 0.0,
    this.max = 1.0,
    this.steps = 0,
    this.enabled = true,
    this.accentColor,
    this.semanticsLabel,
    this.semanticFormatterCallback,
    required this.onChanged,
  });

  /// 当前数值。
  final double value;

  /// 最小值。
  final double min;

  /// 最大值。
  final double max;

  /// 离散分段数量，0 表示连续滑动。
  final int steps;

  /// 是否启用交互。
  final bool enabled;

  /// 激活轨道强调色。
  final Color? accentColor;

  /// 无障碍语义标签。
  final String? semanticsLabel;

  /// 无障碍语义读值格式化回调。
  final String Function(double value)? semanticFormatterCallback;

  /// 数值变动回调。
  final ValueChanged<double> onChanged;

  @override
  State<ReliveSlider> createState() => _ReliveSliderState();
}

class _ReliveSliderState extends State<ReliveSlider> {
  static const double _trackHeight = 6.0;
  static const double _thumbWidth = 36.0;
  static const double _thumbHeight = 24.0;
  static const double _hitAreaHeight = 44.0;

  bool _isPressed = false;
  bool _isFocused = false;

  double get _rangeSpan =>
      (widget.max - widget.min) <= 0 ? 1.0 : (widget.max - widget.min);

  double get _stepIncrement =>
      widget.steps > 0 ? _rangeSpan / (widget.steps + 1) : _rangeSpan / 10;

  double _snapValue(double raw) {
    final clamped = raw.clamp(widget.min, widget.max);
    if (widget.steps <= 0) {
      return clamped;
    }
    final stepSize = _rangeSpan / (widget.steps + 1);
    final stepIndex = ((clamped - widget.min) / stepSize).round();
    return (widget.min + stepIndex * stepSize).clamp(widget.min, widget.max);
  }

  void _stepBy(double delta) {
    if (!widget.enabled) {
      return;
    }
    final next = _snapValue(widget.value + delta);
    if (next != widget.value) {
      widget.onChanged(next);
    }
  }

  void _updateFromLocalDx(double dx, double width, bool isLtr) {
    if (!widget.enabled || width <= 0) {
      return;
    }
    final usableWidth = (width - _thumbWidth).clamp(1.0, width);
    final adjustedDx = (dx - _thumbWidth / 2).clamp(0.0, usableWidth);
    final ratio = adjustedDx / usableWidth;
    final raw = isLtr
        ? widget.min + ratio * _rangeSpan
        : widget.max - ratio * _rangeSpan;
    final snapped = _snapValue(raw);
    if (snapped != widget.value) {
      widget.onChanged(snapped);
    }
  }

  String _formatSemantic(double val) {
    return widget.semanticFormatterCallback?.call(val) ??
        val.toStringAsFixed(widget.steps > 0 ? 0 : 2);
  }

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final resolvedAccent = widget.accentColor ?? semantic.accent;
    final inactiveTrackColor = semantic.borderSubtle;
    final isLtr = Directionality.of(context) == TextDirection.ltr;
    final currentSnapped = _snapValue(widget.value);
    final progress = ((currentSnapped - widget.min) / _rangeSpan).clamp(0.0, 1.0);
    final animDuration = AppMotion.resolveDuration(context, AppMotion.fast);
    final showFocusHighlight = _isFocused &&
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;

    final incVal = (currentSnapped + _stepIncrement).clamp(widget.min, widget.max);
    final decVal = (currentSnapped - _stepIncrement).clamp(widget.min, widget.max);

    return Semantics(
      slider: true,
      enabled: widget.enabled,
      label: widget.semanticsLabel,
      value: _formatSemantic(currentSnapped),
      increasedValue: _formatSemantic(incVal),
      decreasedValue: _formatSemantic(decVal),
      onIncrease: widget.enabled ? () => _stepBy(_stepIncrement) : null,
      onDecrease: widget.enabled ? () => _stepBy(-_stepIncrement) : null,
      child: FocusableActionDetector(
        enabled: widget.enabled,
        mouseCursor: SystemMouseCursors.click,
        onShowFocusHighlight: (focused) {
          if (_isFocused != focused) {
            setState(() => _isFocused = focused);
          }
        },
        shortcuts: const <ShortcutActivator, Intent>{
          SingleActivator(LogicalKeyboardKey.arrowRight):
              _AdjustSliderIntent(1),
          SingleActivator(LogicalKeyboardKey.arrowUp): _AdjustSliderIntent(1),
          SingleActivator(LogicalKeyboardKey.arrowLeft):
              _AdjustSliderIntent(-1),
          SingleActivator(LogicalKeyboardKey.arrowDown):
              _AdjustSliderIntent(-1),
        },
        actions: <Type, Action<Intent>>{
          _AdjustSliderIntent: CallbackAction<_AdjustSliderIntent>(
            onInvoke: (intent) {
              _stepBy(intent.direction * _stepIncrement);
              return null;
            },
          ),
        },
        child: Opacity(
          opacity: widget.enabled ? 1.0 : 0.42,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final maxWidth = constraints.maxWidth;
              final usableWidth = (maxWidth - _thumbWidth).clamp(0.0, maxWidth);
              final thumbLeft = isLtr
                  ? usableWidth * progress
                  : usableWidth * (1.0 - progress);
              final activeWidth =
                  (thumbLeft + _thumbWidth / 2).clamp(0.0, maxWidth);

              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: widget.enabled
                    ? (details) {
                        setState(() => _isPressed = true);
                        _updateFromLocalDx(
                          details.localPosition.dx,
                          maxWidth,
                          isLtr,
                        );
                      }
                    : null,
                onTapUp: widget.enabled
                    ? (_) => setState(() => _isPressed = false)
                    : null,
                onTapCancel: widget.enabled
                    ? () => setState(() => _isPressed = false)
                    : null,
                onHorizontalDragStart: widget.enabled
                    ? (details) {
                        setState(() => _isPressed = true);
                        _updateFromLocalDx(
                          details.localPosition.dx,
                          maxWidth,
                          isLtr,
                        );
                      }
                    : null,
                onHorizontalDragUpdate: widget.enabled
                    ? (details) => _updateFromLocalDx(
                          details.localPosition.dx,
                          maxWidth,
                          isLtr,
                        )
                    : null,
                onHorizontalDragEnd: widget.enabled
                    ? (_) => setState(() => _isPressed = false)
                    : null,
                onHorizontalDragCancel: widget.enabled
                    ? () => setState(() => _isPressed = false)
                    : null,
                child: SizedBox(
                  height: _hitAreaHeight,
                  width: double.infinity,
                  child: Stack(
                    alignment: Alignment.centerLeft,
                    children: <Widget>[
                      Container(
                        height: _trackHeight,
                        width: double.infinity,
                        decoration: ShapeDecoration(
                          color: inactiveTrackColor,
                          shape: const StadiumBorder(),
                        ),
                      ),
                      Align(
                        alignment: isLtr
                            ? Alignment.centerLeft
                            : Alignment.centerRight,
                        child: Container(
                          height: _trackHeight,
                          width: isLtr
                              ? activeWidth
                              : (maxWidth - thumbLeft - _thumbWidth / 2)
                                  .clamp(0.0, maxWidth),
                          decoration: ShapeDecoration(
                            color: resolvedAccent,
                            shape: const StadiumBorder(),
                          ),
                        ),
                      ),
                      Positioned(
                        left: thumbLeft,
                        child: AnimatedScale(
                          scale: _isPressed ? 1.12 : 1.0,
                          duration: animDuration,
                          curve: AppMotion.standardCurve,
                          child: DecoratedBox(
                            decoration: ShapeDecoration(
                              color: Colors.white,
                              shape: StadiumBorder(
                                side: showFocusHighlight
                                    ? BorderSide(color: resolvedAccent, width: 2)
                                    : BorderSide(
                                        color: semantic.borderSubtle,
                                        width: 0.5,
                                      ),
                              ),
                              shadows: <BoxShadow>[
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.14),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: const SizedBox(
                              width: _thumbWidth,
                              height: _thumbHeight,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _AdjustSliderIntent extends Intent {
  const _AdjustSliderIntent(this.direction);
  final int direction;
}
