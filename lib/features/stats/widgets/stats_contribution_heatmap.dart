import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/ui/relive_bounce_tap.dart';
import '../model/stats_models.dart';

/// 拍摄活跃度贡献热力图组件（支持年度 53 周网格与月度日历网格，点击支持选中放大与再次取消）。
class StatsContributionHeatmap extends StatefulWidget {
  /// 创建一个贡献热力图组件。
  const StatsContributionHeatmap({
    required this.period,
    required this.year,
    required this.month,
    required this.heatmapData,
    super.key,
    this.isHapticsEnabled = true,
    this.onOrganizeMonth,
  });

  /// 当前统计周期。
  final StatsPeriod period;

  /// 目标年份。
  final int year;

  /// 目标月份（1~12）。
  final int month;

  /// 按 `yyyy-MM-dd` 映射的每日拍摄计数。
  final Map<String, int> heatmapData;

  /// 是否允许轻量触觉反馈。
  final bool isHapticsEnabled;

  /// 点击选中日期后触发整理对应月份回调（格式 `yyyy-MM`）。
  final ValueChanged<String>? onOrganizeMonth;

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

  void _toggleCell(String dateKey, int count) {
    if (widget.isHapticsEnabled) {
      HapticFeedback.selectionClick();
    }
    setState(() {
      if (_selectedDateKey == dateKey) {
        _selectedDateKey = null;
        _selectedCount = 0;
      } else {
        _selectedDateKey = dateKey;
        _selectedCount = count;
      }
    });
  }

  List<BoxShadow> _cardShadows(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (isDark) {
      return <BoxShadow>[
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.28),
          blurRadius: 14,
          offset: const Offset(0, 4),
        ),
      ];
    }
    return <BoxShadow>[
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.03),
        blurRadius: 16,
        offset: const Offset(0, 6),
      ),
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.02),
        blurRadius: 3,
        offset: const Offset(0, 1),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final scale = _heatmapScale(context);
    final animDuration = AppMotion.resolveDuration(context, AppMotion.fast);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: semantic.surface,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: Colors.transparent),
        boxShadow: _cardShadows(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: semantic.successSoft,
                  borderRadius: const BorderRadius.all(Radius.circular(8)),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.grid_view_rounded,
                  size: 16,
                  color: semantic.onSuccessSoft,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  l10n.statsHeatmapTitle,
                  style: textTheme.titleSmall?.copyWith(
                    color: semantic.textPrimary,
                  ),
                ),
              ),
              AnimatedSwitcher(
                duration: animDuration,
                child: _selectedDateKey != null
                    ? Row(
                        key: ValueKey<String>(_selectedDateKey!),
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: semantic.accentSoft,
                              borderRadius: const BorderRadius.all(
                                Radius.circular(AppRadius.pill),
                              ),
                            ),
                            child: Text(
                              '$_selectedDateKey · $_selectedCount',
                              style: AppTypography.tabular(
                                textTheme.labelMedium?.copyWith(
                                  color: semantic.onAccentSoft,
                                ),
                              ),
                            ),
                          ),
                          if (widget.onOrganizeMonth != null &&
                              _selectedDateKey!.length >= 7) ...<Widget>[
                            const SizedBox(width: AppSpacing.xs),
                            ReliveBounceTap(
                              hapticsEnabled: widget.isHapticsEnabled,
                              semanticsButton: true,
                              semanticsLabel: l10n.statsOrganizeThisMonth,
                              focusBorderRadius: const BorderRadius.all(
                                Radius.circular(AppRadius.pill),
                              ),
                              onTap: () => widget.onOrganizeMonth!(
                                _selectedDateKey!.substring(0, 7),
                              ),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: semantic.accent,
                                  borderRadius: const BorderRadius.all(
                                    Radius.circular(AppRadius.pill),
                                  ),
                                ),
                                child: Text(
                                  l10n.statsOrganizeThisMonth,
                                  style: textTheme.labelSmall?.copyWith(
                                    color: semantic.onAccent,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      )
                    : const SizedBox.shrink(),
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
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: <Widget>[
              Text(
                l10n.statsHeatmapLess,
                style: textTheme.labelSmall?.copyWith(
                  color: semantic.textSecondary,
                ),
              ),
              const SizedBox(width: 6),
              for (var i = 0; i < scale.length; i++)
                Container(
                  width: 11,
                  height: 11,
                  margin: EdgeInsetsDirectional.only(
                    end: i == scale.length - 1 ? 0 : 4,
                  ),
                  decoration: BoxDecoration(
                    color: scale[i],
                    borderRadius: const BorderRadius.all(Radius.circular(3)),
                  ),
                ),
              const SizedBox(width: 6),
              Text(
                l10n.statsHeatmapMore,
                style: textTheme.labelSmall?.copyWith(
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
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final localeTag = Localizations.localeOf(context).toLanguageTag();
    final firstDay = DateTime(widget.year, widget.month, 1);
    final sundayOffset = firstDay.weekday % 7;
    final gridStart = firstDay.subtract(Duration(days: sundayOffset));
    final cellSize = ((availableWidth - 6 * 8) / 7).clamp(24.0, 38.0);
    final sundayRef = DateTime(2026, 3, 1);
    final cellAnimDuration = AppMotion.resolveDuration(context, AppMotion.fast);

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: List<Widget>.generate(7, (day) {
                final label = DateFormat.E(localeTag)
                    .format(sundayRef.add(Duration(days: day)));
                return Padding(
                  padding: EdgeInsetsDirectional.only(
                    end: day == 6 ? 0 : AppSpacing.xs,
                  ),
                  child: SizedBox(
                    width: cellSize,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        style: textTheme.labelSmall?.copyWith(
                          color: semantic.textMuted,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          ...List<Widget>.generate(6, (week) {
            return Padding(
              padding: EdgeInsets.only(bottom: week == 5 ? 0 : AppSpacing.xs),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: List<Widget>.generate(7, (day) {
                  final cellDate = gridStart.add(Duration(days: week * 7 + day));
                  final isCurrentMonth = cellDate.month == widget.month;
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
                          onTap: () => _toggleCell(dateKey, count),
                          child: AnimatedScale(
                            scale: isSelected ? 1.08 : 1.0,
                            duration: cellAnimDuration,
                            curve: Curves.easeOutCubic,
                            child: Opacity(
                              opacity: isCurrentMonth ? 1.0 : 0.35,
                              child: AnimatedContainer(
                                duration: cellAnimDuration,
                                width: cellSize,
                                height: cellSize,
                                decoration: BoxDecoration(
                                  color: _resolveColor(count, scale),
                                  borderRadius: const BorderRadius.all(
                                    Radius.circular(8),
                                  ),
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
                      ),
                    ),
                  );
                }),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildYearGrid(List<Color> scale, double availableWidth) {
    const weeks = 53;
    final cellSize = math.max(11.0, (availableWidth - weeks * 3) / weeks);
    final columnWidth = cellSize + 4.0;
    const rowSpacing = 3.0;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final localeTag = Localizations.localeOf(context).toLanguageTag();
    final cellAnimDuration = AppMotion.resolveDuration(context, AppMotion.fast);

    final janFirst = DateTime(widget.year, 1, 1);
    final startCal = janFirst.subtract(Duration(days: janFirst.weekday % 7));

    final monthLabels = <int, String>{};
    for (final targetMonth in const <int>[1, 4, 7, 10]) {
      final monthStart = DateTime(widget.year, targetMonth, 1);
      final diffDays = monthStart.difference(startCal).inDays;
      final weekIndex = (diffDays ~/ 7).clamp(0, weeks - 1);
      monthLabels[weekIndex] = DateFormat.MMM(localeTag).format(monthStart);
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
                              onTap: () => _toggleCell(dateKey, count),
                              child: AnimatedContainer(
                                duration: cellAnimDuration,
                                width: cellSize,
                                height: cellSize,
                                decoration: BoxDecoration(
                                  color: _resolveColor(count, scale),
                                  borderRadius: const BorderRadius.all(
                                    Radius.circular(3.5),
                                  ),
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
                    ? Text(
                        label,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.visible,
                        style: textTheme.labelSmall?.copyWith(
                          color: semantic.textMuted,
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
