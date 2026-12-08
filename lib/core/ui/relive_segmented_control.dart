import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../common/context_extensions.dart';
import '../theme/app_design_tokens.dart';

/// 分段控制器的单个选项数据。
@immutable
class ReliveSegmentItem<T> {
  /// 创建一个分段选项。
  const ReliveSegmentItem({
    required this.value,
    required this.label,
    this.leading,
  });

  /// 该选项对应的业务值。
  final T value;

  /// 显示文字与默认无障碍语义标签。
  final String label;

  /// 可选前置图标或头像缩略组件。
  final Widget? leading;
}

/// 具备物理连续滑动底板的分段控制器，遵循同心圆角与无延迟交互规范。
class ReliveSegmentedControl<T> extends StatelessWidget {
  /// 创建一个连续滑动分段控制器。
  const ReliveSegmentedControl({
    required this.items,
    required this.selectedValue,
    required this.onSelected,
    super.key,
    this.isPill = false,
    this.outerRadius = 14.0,
    this.padding = const EdgeInsets.all(4),
    this.minHeight = 40.0,
    this.expandWidth = true,
    this.isHapticsEnabled = true,
    this.horizontalItemPadding = AppSpacing.sm,
  }) : assert(items.length >= 2);

  /// 选项列表（至少两项）。
  final List<ReliveSegmentItem<T>> items;

  /// 当前选中的值。
  final T selectedValue;

  /// 切换选项回调。
  final ValueChanged<T> onSelected;

  /// 是否使用全圆角胶囊外观。
  final bool isPill;

  /// 非胶囊模式下的外框圆角半径，内部滑块将按外圆角减去内边距自动计算。
  final double outerRadius;

  /// 轨道内边距。
  final EdgeInsets padding;

  /// 选项最小可触控高度。
  final double minHeight;

  /// 是否占满父容器可用宽度。
  final bool expandWidth;

  /// 是否触发轻量触觉反馈。
  final bool isHapticsEnabled;

  /// 选项水平内边距。
  final double horizontalItemPadding;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selectedIndex = math.max(
      0,
      items.indexWhere((item) => item.value == selectedValue),
    );
    final duration = AppMotion.resolveDuration(
      context,
      const Duration(milliseconds: 250),
    );

    final trackBorderRadius = BorderRadius.all(
      Radius.circular(isPill ? AppRadius.pill : outerRadius),
    );
    final innerCorner = isPill
        ? AppRadius.pill
        : math.max(4.0, outerRadius - math.min(padding.left, padding.top));
    final thumbBorderRadius = BorderRadius.all(Radius.circular(innerCorner));

    final thumbShadows = isDark
        ? <BoxShadow>[
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.36),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ]
        : <BoxShadow>[
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 2,
              offset: const Offset(0, 1),
            ),
          ];

    Widget buildTrack(double? totalWidth) {
      final count = items.length;
      final alignmentX = count > 1 ? -1.0 + (2.0 * selectedIndex) / (count - 1) : 0.0;

      return Container(
        padding: padding,
        decoration: BoxDecoration(
          color: semantic.surfaceMuted,
          borderRadius: trackBorderRadius,
        ),
        child: Stack(
          alignment: Alignment.center,
          children: <Widget>[
            Positioned.fill(
              child: AnimatedAlign(
                duration: duration,
                curve: Curves.easeOutCubic,
                alignment: AlignmentDirectional(alignmentX, 0),
                child: FractionallySizedBox(
                  widthFactor: 1.0 / count,
                  heightFactor: 1.0,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: semantic.surfaceElevated,
                      borderRadius: thumbBorderRadius,
                      boxShadow: thumbShadows,
                    ),
                  ),
                ),
              ),
            ),
            Row(
              mainAxisSize: expandWidth ? MainAxisSize.max : MainAxisSize.min,
              children: List<Widget>.generate(count, (index) {
                final item = items[index];
                final isSelected = index == selectedIndex;
                final child = Semantics(
                  button: true,
                  selected: isSelected,
                  label: item.label,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: thumbBorderRadius,
                      splashFactory: NoSplash.splashFactory,
                      highlightColor:
                          semantic.textPrimary.withValues(alpha: 0.05),
                      onTap: () {
                        if (item.value != selectedValue) {
                          if (isHapticsEnabled) {
                            HapticFeedback.selectionClick();
                          }
                          onSelected(item.value);
                        }
                      },
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: minHeight),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: horizontalItemPadding,
                            vertical: 6,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              if (item.leading != null) ...<Widget>[
                                item.leading!,
                                const SizedBox(width: 6),
                              ],
                              Flexible(
                                child: AnimatedDefaultTextStyle(
                                  duration: AppMotion.resolveDuration(
                                    context,
                                    AppMotion.fast,
                                  ),
                                  curve: Curves.easeOut,
                                  style: (textTheme.labelMedium ??
                                          const TextStyle())
                                      .copyWith(
                                    color: isSelected
                                        ? semantic.textPrimary
                                        : semantic.textSecondary,
                                    fontWeight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                  child: Text(
                                    item.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
                return expandWidth ? Expanded(child: child) : child;
              }),
            ),
          ],
        ),
      );
    }

    if (!expandWidth) {
      return IntrinsicWidth(child: buildTrack(null));
    }

    return LayoutBuilder(
      builder: (context, constraints) => buildTrack(constraints.maxWidth),
    );
  }
}
