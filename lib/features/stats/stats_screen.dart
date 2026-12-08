import 'package:flutter/material.dart';

import '../../core/common/context_extensions.dart';
import 'stats_controller.dart';
import 'widgets/stats_contribution_heatmap.dart';
import 'widgets/stats_metric_grid.dart';
import 'widgets/stats_period_segmented_control.dart';
import 'widgets/stats_summary_banner.dart';

/// 拍摄统计与贡献热力图主界面。
class StatsScreen extends StatelessWidget {
  /// 创建一个拍摄统计主界面。
  const StatsScreen({
    required this.controller,
    super.key,
  });

  /// 拍摄统计状态控制器。
  final StatsController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final state = controller.state;

        return Scaffold(
          backgroundColor: colorScheme.surface,
          body: Column(
            children: <Widget>[
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.only(
                    top: 12,
                    left: 16,
                    right: 16,
                    bottom: 12,
                  ),
                  child: Center(
                    child: Text(
                      l10n.statsTitle,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: <Widget>[
                            StatsPeriodSegmentedControl(
                              selectedPeriod: state.period,
                              isHapticsEnabled: state.isHapticsEnabled,
                              onPeriodSelected: controller.selectPeriod,
                            ),
                          ],
                        ),
                      ),
                      StatsSummaryBanner(
                        period: state.period,
                        year: state.targetYear,
                        month: state.targetMonth,
                        canGoNext: state.canGoNext,
                        canGoPrev: state.canGoPrev,
                        stats: state.stats,
                        isHapticsEnabled: state.isHapticsEnabled,
                        onPrevTap: controller.navigatePrevious,
                        onNextTap: controller.navigateNext,
                      ),
                      const SizedBox(height: 16),
                      StatsMetricGrid(stats: state.stats),
                      const SizedBox(height: 24),
                      StatsContributionHeatmap(
                        period: state.period,
                        year: state.targetYear,
                        month: state.targetMonth,
                        heatmapData: state.stats.heatmapData,
                      ),
                      SizedBox(height: 80 + bottomInset),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
