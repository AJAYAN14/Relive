import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import '../common/context_extensions.dart';
import '../theme/app_design_tokens.dart';

/// 按压弹性缩放交互包装组件，支持键盘焦点、语义标签与系统减弱动态效果。
class ReliveBounceTap extends StatefulWidget {
  /// 创建一个按压弹性缩放组件。
  const ReliveBounceTap({
    super.key,
    this.scaleDown = 0.96,
    this.springStiffness = 1500.0,
    this.enabled = true,
    this.hapticsEnabled = false,
    this.semanticsLabel,
    this.semanticsButton = false,
    this.semanticsSelected,
    this.focusBorderRadius = const BorderRadius.all(Radius.circular(14)),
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

  /// 可选无障碍语义标签。
  final String? semanticsLabel;

  /// 是否声明为按钮语义角色。
  final bool semanticsButton;

  /// 可选无障碍选中状态。
  final bool? semanticsSelected;

  /// 键盘焦点高亮外框圆角。
  final BorderRadius focusBorderRadius;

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
  bool _isFocused = false;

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
    if (AppMotion.isReduced(context)) {
      _controller.value = 1.0;
      return;
    }
    final spring = SpringDescription.withDampingRatio(
      mass: 1.0,
      stiffness: widget.springStiffness,
      ratio: 0.72,
    );
    final simulation = SpringSimulation(
      spring,
      _controller.value,
      target,
      0.0,
    );
    _controller.animateWith(simulation);
  }

  void _triggerTap() {
    if (!widget.enabled) {
      return;
    }
    if (widget.hapticsEnabled) {
      HapticFeedback.selectionClick();
    }
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final showFocusHighlight = _isFocused &&
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    final accentColor = context.semanticColors.accent;

    Widget content = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.enabled ? (_) => _animateScale(widget.scaleDown) : null,
      onTapUp: widget.enabled ? (_) => _animateScale(1.0) : null,
      onTapCancel: widget.enabled ? () => _animateScale(1.0) : null,
      onTap: widget.enabled ? _triggerTap : null,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Transform.scale(
            scale: _controller.value,
            child: child,
          );
        },
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: showFocusHighlight
              ? BoxDecoration(
                  borderRadius: widget.focusBorderRadius,
                  border: Border.all(color: accentColor, width: 2),
                )
              : const BoxDecoration(),
          child: widget.child,
        ),
      ),
    );

    if (widget.enabled && widget.onTap != null) {
      content = FocusableActionDetector(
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
              _triggerTap();
              return null;
            },
          ),
        },
        child: content,
      );
    }

    if (widget.semanticsButton ||
        widget.semanticsLabel != null ||
        widget.semanticsSelected != null) {
      content = Semantics(
        button: widget.semanticsButton,
        enabled: widget.enabled,
        selected: widget.semanticsSelected,
        label: widget.semanticsLabel,
        child: content,
      );
    }

    return content;
  }
}
