import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/theme/app_colors.dart';
import '../model/stats_models.dart';

/// 年度/月度统计周期切换胶囊控件。
class StatsPeriodSegmentedControl extends StatelessWidget {
  /// 创建一个周期切换分段胶囊控件。
  const StatsPeriodSegmentedControl({
    required this.selectedPeriod,
    super.key,
    this.isHapticsEnabled = true,
    required this.onPeriodSelected,
  });

  /// 当前选中的统计周期。
  final StatsPeriod selectedPeriod;

  /// 是否允许触觉反馈。
  final bool isHapticsEnabled;

  /// 周期切换回调。
  final ValueChanged<StatsPeriod> onPeriodSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(50),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: StatsPeriod.values.map((period) {
          final isSelected = selectedPeriod == period;
          final label = period == StatsPeriod.year
              ? l10n.statsPeriodYear
              : l10n.statsPeriodMonth;

          return GestureDetector(
            onTap: () {
              if (!isSelected) {
                if (isHapticsEnabled) {
                  HapticFeedback.mediumImpact();
                }
                onPeriodSelected(period);
              }
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected ? colorScheme.surface : Colors.transparent,
                borderRadius: BorderRadius.circular(50),
              ),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected
                      ? colorScheme.onSurface
                      : AppColors.reliveGray500,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
