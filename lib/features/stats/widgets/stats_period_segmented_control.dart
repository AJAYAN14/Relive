import 'package:flutter/material.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/ui/relive_segmented_control.dart';
import '../model/stats_models.dart';

/// 年度/月度统计周期物理滑移分段控件。
class StatsPeriodSegmentedControl extends StatelessWidget {
  /// 创建一个周期切换分段控件。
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

    return ReliveSegmentedControl<StatsPeriod>(
      selectedValue: selectedPeriod,
      expandWidth: false,
      isPill: true,
      minHeight: 36,
      padding: const EdgeInsets.all(3),
      horizontalItemPadding: 16,
      isHapticsEnabled: isHapticsEnabled,
      items: <ReliveSegmentItem<StatsPeriod>>[
        ReliveSegmentItem<StatsPeriod>(
          value: StatsPeriod.year,
          label: l10n.statsPeriodYear,
        ),
        ReliveSegmentItem<StatsPeriod>(
          value: StatsPeriod.month,
          label: l10n.statsPeriodMonth,
        ),
      ],
      onSelected: onPeriodSelected,
    );
  }
}
