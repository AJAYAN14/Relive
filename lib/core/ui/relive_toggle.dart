import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import '../common/context_extensions.dart';
import '../theme/app_design_tokens.dart';

/// 带有弹簧阻尼交互手感的开关组件，提供 44dp 命中区、键盘焦点与减弱动画支持。
class ReliveToggle extends StatefulWidget {
  /// 创建一个开关组件。
  const ReliveToggle({
    required this.value,
    super.key,
    this.enabled = true,
    this.accentColor,
    this.semanticsLabel,
    required this.onChanged,
  });

  /// 当前开关是否处于开启状态。
  final bool value;

  /// 是否允许用户交互。
  final bool enabled;

  /// 开启状态下的轨道强调色；未指定时使用当前主题品牌色。
  final Color? accentColor;

  /// 无障碍语义标签。
  final String? semanticsLabel;

  /// 状态改变时的回调。
  final ValueChanged<bool> onChanged;

  @override
  State<ReliveToggle> createState() => _ReliveToggleState();
}

class _ReliveToggleState extends State<ReliveToggle>
    with SingleTickerProviderStateMixin {
  static const double _hitWidth = 64.0;
  static const double _hitHeight = 44.0;
  static const double _trackWidth = 56.0;
  static const double _trackHeight = 28.0;
  static const double _thumbWidth = 34.0;
  static const double _thumbHeight = 24.0;
  static const double _thumbPadding = 2.0;
  static const double _dragWidth = _trackWidth - _thumbWidth - _thumbPadding * 2;
  static const double _touchSlop = 6.0;

  late final AnimationController _controller;
  double _dragDistance = 0.0;
  bool _isPressed = false;
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      value: widget.value ? 1.0 : 0.0,
    );
  }

  @override
  void didUpdateWidget(covariant ReliveToggle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value) {
      _animateTo(widget.value ? 1.0 : 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _animateTo(double target) {
    if (mounted && AppMotion.isReduced(context)) {
      _controller.value = target;
      return;
    }
    final spring = SpringDescription.withDampingRatio(
      mass: 1.0,
      stiffness: 1000.0,
      ratio: 1.0,
    );
    final simulation = SpringSimulation(
      spring,
      _controller.value,
      target,
      0.0,
    );
    _controller.animateWith(simulation);
  }

  void _toggle() {
    if (!widget.enabled) {
      return;
    }
    final nextValue = !widget.value;
    _animateTo(nextValue ? 1.0 : 0.0);
    widget.onChanged(nextValue);
  }

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final resolvedAccent = widget.accentColor ?? semantic.accent;
    final inactiveTrackColor = semantic.borderSubtle;
    final isLtr = Directionality.of(context) == TextDirection.ltr;
    final animDuration = AppMotion.resolveDuration(context, AppMotion.fast);
    final showFocusHighlight = _isFocused &&
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;

    return Semantics(
      toggled: widget.value,
      enabled: widget.enabled,
      label: widget.semanticsLabel,
      child: FocusableActionDetector(
        enabled: widget.enabled,
        mouseCursor: SystemMouseCursors.click,
        onShowFocusHighlight: (focused) {
          if (_isFocused != focused) {
            setState(() => _isFocused = focused);
          }
        },
        shortcuts: const <ShortcutActivator, Intent>{
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
        },
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _toggle();
              return null;
            },
          ),
        },
        child: Opacity(
          opacity: widget.enabled ? 1.0 : 0.42,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _toggle,
            onHorizontalDragStart: widget.enabled
                ? (_) {
                    _dragDistance = 0.0;
                    setState(() => _isPressed = true);
                  }
                : null,
            onHorizontalDragUpdate: widget.enabled
                ? (details) {
                    _dragDistance += details.delta.dx.abs();
                    final delta = details.delta.dx / _dragWidth;
                    final nextFraction = isLtr
                        ? (_controller.value + delta).clamp(0.0, 1.0)
                        : (_controller.value - delta).clamp(0.0, 1.0);
                    _controller.value = nextFraction;
                  }
                : null,
            onHorizontalDragEnd: widget.enabled
                ? (_) {
                    setState(() => _isPressed = false);
                    if (_dragDistance > _touchSlop) {
                      final target = _controller.value >= 0.5;
                      _animateTo(target ? 1.0 : 0.0);
                      if (target != widget.value) {
                        widget.onChanged(target);
                      }
                    } else {
                      _toggle();
                    }
                    _dragDistance = 0.0;
                  }
                : null,
            onHorizontalDragCancel: widget.enabled
                ? () {
                    setState(() => _isPressed = false);
                    _animateTo(widget.value ? 1.0 : 0.0);
                    _dragDistance = 0.0;
                  }
                : null,
            child: SizedBox(
              width: _hitWidth,
              height: _hitHeight,
              child: Center(
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    final fraction = _controller.value.clamp(0.0, 1.0);
                    final trackColor = Color.lerp(
                      inactiveTrackColor,
                      resolvedAccent,
                      fraction,
                    )!;
                    final offsetX = isLtr
                        ? _thumbPadding + _dragWidth * fraction
                        : _trackWidth -
                            _thumbWidth -
                            _thumbPadding -
                            _dragWidth * fraction;

                    return DecoratedBox(
                      position: DecorationPosition.foreground,
                      decoration: showFocusHighlight
                          ? BoxDecoration(
                              borderRadius: BorderRadius.circular(AppRadius.pill),
                              border: Border.all(
                                color: resolvedAccent,
                                width: 2,
                              ),
                            )
                          : const BoxDecoration(),
                      child: SizedBox(
                        width: _trackWidth,
                        height: _trackHeight,
                        child: DecoratedBox(
                          decoration: ShapeDecoration(
                            color: trackColor,
                            shape: const StadiumBorder(),
                          ),
                          child: Stack(
                            alignment: Alignment.centerLeft,
                            children: <Widget>[
                              Positioned(
                                left: offsetX,
                                child: AnimatedScale(
                                  scale: _isPressed ? 1.06 : 1.0,
                                  duration: animDuration,
                                  curve: AppMotion.standardCurve,
                                  child: child,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      color: Colors.white,
                      shape: const StadiumBorder(),
                      shadows: <BoxShadow>[
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.14),
                          blurRadius: 4,
                          offset: const Offset(0, 1),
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
            ),
          ),
        ),
      ),
    );
  }
}
