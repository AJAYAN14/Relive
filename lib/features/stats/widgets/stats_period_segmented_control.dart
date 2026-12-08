import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../core/ui/relive_bounce_tap.dart';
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
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final animDuration = AppMotion.resolveDuration(context, AppMotion.fast);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xxs),
      decoration: BoxDecoration(
        color: semantic.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: semantic.borderSubtle),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: StatsPeriod.values.map((period) {
          final isSelected = selectedPeriod == period;
          final label = period == StatsPeriod.year
              ? l10n.statsPeriodYear
              : l10n.statsPeriodMonth;

          return ReliveBounceTap(
            semanticsButton: true,
            semanticsSelected: isSelected,
            semanticsLabel: label,
            focusBorderRadius:
                const BorderRadius.all(Radius.circular(AppRadius.pill)),
            onTap: () {
              if (!isSelected) {
                if (isHapticsEnabled) {
                  HapticFeedback.mediumImpact();
                }
                onPeriodSelected(period);
              }
            },
            child: AnimatedContainer(
              duration: animDuration,
              curve: AppMotion.standardCurve,
              constraints: const BoxConstraints(minHeight: 36),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: isSelected ? semantic.surface : Colors.transparent,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                boxShadow: isSelected
                    ? <BoxShadow>[
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.06),
                          blurRadius: 4,
                          offset: const Offset(0, 1),
                        ),
                      ]
                    : const <BoxShadow>[],
              ),
              alignment: Alignment.center,
              child: Text(
                label,
                style: textTheme.labelLarge?.copyWith(
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color:
                      isSelected ? semantic.textPrimary : semantic.textSecondary,
                ),
              ),
            ),
          );
        }).toList(growable: false),
      ),
    );
  }
}
