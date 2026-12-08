import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../model/stats_models.dart';

/// 拍摄活跃度贡献热力图组件（支持年度 53 周网格与月度 6x7 日历网格，支持点击查看单日详情）。
class StatsContributionHeatmap extends StatefulWidget {
  /// 创建一个贡献热力图组件。
  const StatsContributionHeatmap({
    required this.period,
    required this.year,
    required this.month,
    required this.heatmapData,
    super.key,
  });

  /// 当前统计周期。
  final StatsPeriod period;

  /// 目标年份。
  final int year;

  /// 目标月份（1~12）。
  final int month;

  /// 按 `yyyy-MM-dd` 映射的每日拍摄计数。
  final Map<String, int> heatmapData;

  @override
  State<StatsContributionHeatmap> createState() =>
      _StatsContributionHeatmapState();
}

class _StatsContributionHeatmapState extends State<StatsContributionHeatmap> {
  final ScrollController _yearScrollController = ScrollController();
  String? _selectedDateKey;
  int _selectedCount = 0;

  @override
  void didUpdateWidget(covariant StatsContributionHeatmap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.period != oldWidget.period ||
        widget.year != oldWidget.year ||
        widget.month != oldWidget.month) {
      _selectedDateKey = null;
      _selectedCount = 0;
      if (_yearScrollController.hasClients) {
        _yearScrollController.jumpTo(0);
      }
    }
  }

  @override
  void dispose() {
    _yearScrollController.dispose();
    super.dispose();
  }

  List<Color> _heatmapScale(BuildContext context) {
    final semantic = context.semanticColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (isDark) {
      return <Color>[
        semantic.surfaceMuted,
        const Color(0xFF14432B),
        const Color(0xFF166534),
        const Color(0xFF15803D),
        const Color(0xFF22C55E),
        const Color(0xFF86EFAC),
      ];
    }
    return <Color>[
      semantic.surfaceMuted,
      AppColors.reliveHeatmapGreen1,
      AppColors.reliveHeatmapGreen2,
      AppColors.reliveHeatmapGreen3,
      AppColors.reliveHeatmapGreen4,
      AppColors.reliveHeatmapGreen5,
    ];
  }

  Color _resolveColor(int count, List<Color> scale) {
    if (count <= 0) {
      return scale[0];
    }
    if (count <= 2) {
      return scale[1];
    }
    if (count <= 5) {
      return scale[2];
    }
    if (count <= 10) {
      return scale[3];
    }
    if (count <= 20) {
      return scale[4];
    }
    return scale[5];
  }

  String _formatDateKey(DateTime date) {
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '${date.year}-$m-$d';
  }

  void _selectCell(String dateKey, int count) {
    setState(() {
      _selectedDateKey = dateKey;
      _selectedCount = count;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final scale = _heatmapScale(context);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: semantic.surface,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: semantic.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  l10n.statsHeatmapTitle,
                  style: textTheme.titleSmall?.copyWith(
                    color: semantic.textPrimary,
                  ),
                ),
              ),
              if (_selectedDateKey != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: semantic.surfaceMuted,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    '$_selectedDateKey · $_selectedCount',
                    style: AppTypography.tabular(
                      textTheme.labelMedium?.copyWith(
                        color: semantic.textPrimary,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          LayoutBuilder(
            builder: (context, constraints) {
              if (widget.period == StatsPeriod.month) {
                return _buildMonthGrid(scale, constraints.maxWidth);
              }
              return _buildYearGrid(scale, constraints.maxWidth);
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 4,
            children: <Widget>[
              Text(
                l10n.statsHeatmapLess,
                style: textTheme.labelMedium?.copyWith(
                  color: semantic.textSecondary,
                ),
              ),
              for (final color in scale)
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              Text(
                l10n.statsHeatmapMore,
                style: textTheme.labelMedium?.copyWith(
                  color: semantic.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMonthGrid(List<Color> scale, double availableWidth) {
    final firstDay = DateTime(widget.year, widget.month, 1);
    final sundayOffset = firstDay.weekday % 7;
    final gridStart = firstDay.subtract(Duration(days: sundayOffset));
    final cellSize = ((availableWidth - 6 * 8) / 7).clamp(20.0, 34.0);

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: List<Widget>.generate(6, (week) {
          return Padding(
            padding: EdgeInsets.only(bottom: week == 5 ? 0 : AppSpacing.xs),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: List<Widget>.generate(7, (day) {
                final cellDate = gridStart.add(Duration(days: week * 7 + day));
                final dateKey = _formatDateKey(cellDate);
                final count = widget.heatmapData[dateKey] ?? 0;
                final isSelected = _selectedDateKey == dateKey;
                return Padding(
                  padding: EdgeInsetsDirectional.only(
                    end: day == 6 ? 0 : AppSpacing.xs,
                  ),
                  child: Tooltip(
                    message: '$dateKey: $count',
                    child: Semantics(
                      button: true,
                      selected: isSelected,
                      label: '$dateKey: $count',
                      child: GestureDetector(
                        onTap: () => _selectCell(dateKey, count),
                        child: Container(
                          width: cellSize,
                          height: cellSize,
                          decoration: BoxDecoration(
                            color: _resolveColor(count, scale),
                            borderRadius: BorderRadius.circular(6),
                            border: isSelected
                                ? Border.all(
                                    color: context.semanticColors.accent,
                                    width: 1.5,
                                  )
                                : null,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildYearGrid(List<Color> scale, double availableWidth) {
    const weeks = 53;
    final cellSize = math.max(10.0, ((availableWidth - weeks * 3) / weeks));
    final columnWidth = cellSize + 4.0;
    const rowSpacing = 3.0;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    final janFirst = DateTime(widget.year, 1, 1);
    final startCal = janFirst.subtract(Duration(days: janFirst.weekday % 7));

    final monthLabels = <int, String>{};
    for (final targetMonth in const <int>[3, 6, 9, 12]) {
      final monthStart = DateTime(widget.year, targetMonth, 1);
      final diffDays = monthStart.difference(startCal).inDays;
      final weekIndex = (diffDays ~/ 7).clamp(0, weeks - 1);
      monthLabels[weekIndex] = targetMonth.toString();
    }

    return SingleChildScrollView(
      controller: _yearScrollController,
      scrollDirection: Axis.horizontal,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: List<Widget>.generate(weeks, (weekIndex) {
                return SizedBox(
                  width: columnWidth,
                  child: Column(
                    children: List<Widget>.generate(7, (dayIndex) {
                      final cellDate = startCal.add(
                        Duration(days: weekIndex * 7 + dayIndex),
                      );
                      final dateKey = _formatDateKey(cellDate);
                      final count = widget.heatmapData[dateKey] ?? 0;
                      final isSelected = _selectedDateKey == dateKey;
                      return Padding(
                        padding: EdgeInsets.only(
                          bottom: dayIndex == 6 ? 0 : rowSpacing,
                        ),
                        child: Tooltip(
                          message: '$dateKey: $count',
                          child: Semantics(
                            button: true,
                            selected: isSelected,
                            label: '$dateKey: $count',
                            child: GestureDetector(
                              onTap: () => _selectCell(dateKey, count),
                              child: Container(
                                width: cellSize,
                                height: cellSize,
                                decoration: BoxDecoration(
                                  color: _resolveColor(count, scale),
                                  borderRadius: BorderRadius.circular(3),
                                  border: isSelected
                                      ? Border.all(
                                          color: semantic.accent,
                                          width: 1.5,
                                        )
                                      : null,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                );
              }),
            ),
          ),
          Row(
            children: List<Widget>.generate(weeks, (weekIndex) {
              final label = monthLabels[weekIndex];
              return SizedBox(
                width: columnWidth,
                child: label != null
                    ? FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          label,
                          maxLines: 1,
                          style: AppTypography.tabular(
                            textTheme.labelMedium?.copyWith(
                              color: semantic.textSecondary,
                            ),
                          ),
                        ),
                      )
                    : const SizedBox.shrink(),
              );
            }),
          ),
        ],
      ),
    );
  }
}
