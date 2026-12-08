import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../common/context_extensions.dart';
import '../theme/app_design_tokens.dart';
import 'relive_back_button.dart';

/// 全局布局尺寸与安全区计算辅助工具。
abstract final class ReliveLayoutMetrics {
  /// 底部浮空导航栏之上的推荐内容留白高度（包含系统手势条高度）。
  static double bottomNavClearance(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return 116.0 + bottomInset;
  }

  /// 根据可用宽度计算自适应网格列数，避免在窄屏过挤或平板过宽。
  static int adaptiveGridColumns(
    double availableWidth, {
    double minTileWidth = 96.0,
    int minColumns = 3,
    int maxColumns = 8,
  }) {
    if (availableWidth <= 0) {
      return minColumns;
    }
    return math.max(
      minColumns,
      math.min(maxColumns, (availableWidth / minTileWidth).floor()),
    );
  }
}

/// 响应式居中容器，用于在大屏与平板下收敛内容最大宽度并统一水平安全区。
class ReliveResponsiveContainer extends StatelessWidget {
  /// 创建一个响应式内容容器。
  const ReliveResponsiveContainer({
    super.key,
    this.maxWidth = AppBreakpoints.contentMaxWidth,
    this.padding = EdgeInsets.zero,
    this.applyHorizontalSafeArea = true,
    this.alignment = Alignment.topCenter,
    this.heightFactor,
    required this.child,
  });

  /// 允许的最大内容宽度。
  final double maxWidth;

  /// 容器内边距。
  final EdgeInsetsGeometry padding;

  /// 是否在左右两侧应用系统安全区避让。
  final bool applyHorizontalSafeArea;

  /// 容器内部子组件的对齐方式。
  final AlignmentGeometry alignment;

  /// 垂直方向收缩因子；放在 `Center` 等需要包裹高度的父容器中时可设为 `1.0`。
  final double? heightFactor;

  /// 内部子组件。
  final Widget child;

  @override
  Widget build(BuildContext context) {
    Widget content = Align(
      alignment: alignment,
      heightFactor: heightFactor,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: padding,
          child: child,
        ),
      ),
    );

    if (applyHorizontalSafeArea) {
      content = SafeArea(
        top: false,
        bottom: false,
        child: content,
      );
    }

    return content;
  }
}

/// 全应用统一页面顶栏，包含对称占位、防溢出标题与 RTL 兼容返回按钮。
class RelivePageHeader extends StatelessWidget {
  /// 创建一个页面顶栏。
  const RelivePageHeader({
    super.key,
    required this.title,
    this.onBack,
    this.backTooltip,
    this.trailing,
    this.maxWidth = AppBreakpoints.contentMaxWidth,
  });

  /// 顶栏主标题。
  final String title;

  /// 点击返回按钮回调；为 null 时不展示返回按钮。
  final VoidCallback? onBack;

  /// 返回按钮无障碍语义提示。
  final String? backTooltip;

  /// 右侧自定义操作组件。
  final Widget? trailing;

  /// 顶栏最大宽度约束，与主体内容区保持一致对齐边缘。
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    return SafeArea(
      bottom: false,
      child: ReliveResponsiveContainer(
        maxWidth: maxWidth,
        applyHorizontalSafeArea: false,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: <Widget>[
              SizedBox(
                width: 48,
                child: onBack != null
                    ? Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: ReliveBackButton(
                          tooltip: backTooltip,
                          onTap: onBack!,
                        ),
                      )
                    : null,
              ),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: textTheme.titleLarge?.copyWith(
                    color: semantic.textPrimary,
                  ),
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 48),
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: trailing ?? const SizedBox(width: 48),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
