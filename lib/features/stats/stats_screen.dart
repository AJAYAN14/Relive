import 'package:flutter/material.dart';

import '../../core/common/context_extensions.dart';
import '../../core/theme/app_design_tokens.dart';
import '../../core/ui/relive_responsive_scaffold.dart';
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
    final semantic = context.semanticColors;
    final bottomClearance = ReliveLayoutMetrics.bottomNavClearance(context);

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final state = controller.state;

        return Scaffold(
          backgroundColor: semantic.canvas,
          body: Column(
            children: <Widget>[
              RelivePageHeader(title: l10n.statsTitle),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.only(
                    top: AppSpacing.xs,
                    bottom: bottomClearance,
                  ),
                  child: ReliveResponsiveContainer(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    child: state.isLoading && state.stats.totalCount == 0
                        ? const _StatsLoadingSkeleton()
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              Padding(
                                padding: const EdgeInsets.only(
                                  bottom: AppSpacing.md,
                                ),
                                child: Align(
                                  alignment: AlignmentDirectional.centerEnd,
                                  child: StatsPeriodSegmentedControl(
                                    selectedPeriod: state.period,
                                    isHapticsEnabled: state.isHapticsEnabled,
                                    onPeriodSelected: controller.selectPeriod,
                                  ),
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
                              const SizedBox(height: AppSpacing.md),
                              StatsMetricGrid(stats: state.stats),
                              const SizedBox(height: AppSpacing.lg),
                              StatsContributionHeatmap(
                                period: state.period,
                                year: state.targetYear,
                                month: state.targetMonth,
                                heatmapData: state.stats.heatmapData,
                              ),
                            ],
                          ),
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

class _StatsLoadingSkeleton extends StatelessWidget {
  const _StatsLoadingSkeleton();

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    Widget box({double? width, required double height, BorderRadiusGeometry radius = AppRadius.mdAll}) {
      return Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: semantic.surfaceMuted,
          borderRadius: radius,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: box(
            width: 140,
            height: 40,
            radius: const BorderRadius.all(Radius.circular(AppRadius.pill)),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        box(height: 150),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: <Widget>[
            Expanded(child: box(height: 108)),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: box(height: 108)),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: <Widget>[
            Expanded(child: box(height: 108)),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: box(height: 108)),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        box(height: 160),
      ],
    );
  }
}
