import 'package:flutter/material.dart';

import '../theme/app_design_tokens.dart';
import '../theme/app_typography.dart';

/// 带有里程表上下滑动过渡效果的数字文本组件，默认启用等宽数字并支持减弱动态效果。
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
    final inherited = DefaultTextStyle.of(context).style;
    final merged = AppTypography.tabular(inherited.merge(style));
    final effectiveStyle =
        color != null ? merged.copyWith(color: color) : merged;
    final duration = AppMotion.resolveDuration(context, AppMotion.fast);

    if (duration == Duration.zero) {
      return Text(text, style: effectiveStyle);
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List<Widget>.generate(text.length, (index) {
        final char = text[index];
        return AnimatedSwitcher(
          duration: duration,
          switchInCurve: AppMotion.standardCurve,
          switchOutCurve: AppMotion.standardCurve,
          transitionBuilder: (child, animation) {
            final offsetTween = Tween<Offset>(
              begin: const Offset(0, 0.45),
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
