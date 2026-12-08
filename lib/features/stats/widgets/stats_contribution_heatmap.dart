import 'package:flutter/material.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/theme/app_colors.dart';
import '../model/stats_models.dart';

/// 拍摄活跃度贡献热力图组件（支持年度 53 周网格与月度 6x7 日历网格）。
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

  @override
  void didUpdateWidget(covariant StatsContributionHeatmap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((widget.period != oldWidget.period || widget.year != oldWidget.year) &&
        _yearScrollController.hasClients) {
      _yearScrollController.jumpTo(0);
    }
  }

  @override
  void dispose() {
    _yearScrollController.dispose();
    super.dispose();
  }

  Color _resolveHeatmapColor(int count, Color emptyColor) {
    if (count == 0) {
      return emptyColor;
    }
    if (count <= 2) {
      return AppColors.reliveHeatmapGreen1;
    }
    if (count <= 5) {
      return AppColors.reliveHeatmapGreen2;
    }
    if (count <= 10) {
      return AppColors.reliveHeatmapGreen3;
    }
    if (count <= 20) {
      return AppColors.reliveHeatmapGreen4;
    }
    return AppColors.reliveHeatmapGreen5;
  }

  String _formatDateKey(DateTime date) {
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '${date.year}-$m-$d';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;
    final emptyCellColor = colorScheme.surfaceContainerHighest;
    final legendColors = <Color>[
      emptyCellColor,
      AppColors.reliveHeatmapGreen1,
      AppColors.reliveHeatmapGreen2,
      AppColors.reliveHeatmapGreen3,
      AppColors.reliveHeatmapGreen4,
      AppColors.reliveHeatmapGreen5,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            l10n.statsHeatmapTitle,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface.withValues(alpha: 0.75),
            ),
          ),
        ),
        if (widget.period == StatsPeriod.month)
          _buildMonthGrid(emptyCellColor)
        else
          _buildYearGrid(emptyCellColor),
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: <Widget>[
              Text(
                l10n.statsHeatmapLess,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.reliveGray500,
                ),
              ),
              const SizedBox(width: 4),
              for (final color in legendColors) ...<Widget>[
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 2),
              ],
              const SizedBox(width: 2),
              Text(
                l10n.statsHeatmapMore,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.reliveGray500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMonthGrid(Color emptyCellColor) {
    final firstDay = DateTime(widget.year, widget.month, 1);
    final sundayOffset = firstDay.weekday % 7;
    final gridStart = firstDay.subtract(Duration(days: sundayOffset));

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: List<Widget>.generate(6, (week) {
          return Padding(
            padding: EdgeInsets.only(bottom: week == 5 ? 0 : 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: List<Widget>.generate(7, (day) {
                final cellDate = gridStart.add(Duration(days: week * 7 + day));
                final count = widget.heatmapData[_formatDateKey(cellDate)] ?? 0;
                return Padding(
                  padding: EdgeInsets.only(right: day == 6 ? 0 : 6),
                  child: Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: _resolveHeatmapColor(count, emptyCellColor),
                      borderRadius: BorderRadius.circular(4),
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

  Widget _buildYearGrid(Color emptyCellColor) {
    const weeks = 53;
    const cellSize = 10.0;
    const columnWidth = 16.0;
    const rowSpacing = 3.0;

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
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 90),
            child: Padding(
              padding: const EdgeInsets.only(bottom: 8),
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
                        final count =
                            widget.heatmapData[_formatDateKey(cellDate)] ?? 0;
                        return Padding(
                          padding: EdgeInsets.only(
                            bottom: dayIndex == 6 ? 0 : rowSpacing,
                          ),
                          child: Container(
                            width: cellSize,
                            height: cellSize,
                            decoration: BoxDecoration(
                              color:
                                  _resolveHeatmapColor(count, emptyCellColor),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        );
                      }),
                    ),
                  );
                }),
              ),
            ),
          ),
          Row(
            children: List<Widget>.generate(weeks, (weekIndex) {
              final label = monthLabels[weekIndex];
              return SizedBox(
                width: columnWidth,
                child: label != null
                    ? Center(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.clip,
                          style: const TextStyle(
                            fontSize: 10,
                            color: AppColors.reliveGray400,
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
