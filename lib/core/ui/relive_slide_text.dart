import 'package:flutter/material.dart';

/// 带有里程表上下滑动过渡效果的数字文本组件。
class ReliveSlideText extends StatelessWidget {
  /// 创建一个上下滑动数字文本组件。
  const ReliveSlideText({
    required this.targetValue,
    super.key,
    this.style,
    this.color,
  });

  /// 目标整数值。
  final int targetValue;

  /// 文本样式。
  final TextStyle? style;

  /// 文本颜色。
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final text = targetValue.toString();
    final effectiveStyle = color != null
        ? (style ?? const TextStyle()).copyWith(color: color)
        : style;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List<Widget>.generate(text.length, (index) {
        final char = text[index];
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          transitionBuilder: (child, animation) {
            final offsetTween = Tween<Offset>(
              begin: const Offset(0, 0.5),
              end: Offset.zero,
            );
            return ClipRect(
              child: SlideTransition(
                position: offsetTween.animate(animation),
                child: FadeTransition(
                  opacity: animation,
                  child: child,
                ),
              ),
            );
          },
          child: Text(
            char,
            key: ValueKey<String>('$index-$char'),
            style: effectiveStyle,
          ),
        );
      }),
    );
  }
}
