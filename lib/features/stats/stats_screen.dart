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
    final textTheme = context.textTheme;
    final bottomClearance = ReliveLayoutMetrics.bottomNavClearance(context);
    final isWide = context.isWideLayout;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final state = controller.state;

        return Scaffold(
          backgroundColor: semantic.canvas,
          body: SafeArea(
            bottom: false,
            child: SingleChildScrollView(
              padding: EdgeInsets.only(
                top: AppSpacing.md,
                bottom: bottomClearance,
              ),
              child: ReliveResponsiveContainer(
                maxWidth: isWide ? 920 : AppBreakpoints.contentMaxWidth,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            l10n.statsTitle,
                            style: textTheme.displaySmall?.copyWith(
                              color: semantic.textPrimary,
                              letterSpacing: -0.6,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        StatsPeriodSegmentedControl(
                          selectedPeriod: state.period,
                          isHapticsEnabled: state.isHapticsEnabled,
                          onPeriodSelected: controller.selectPeriod,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    if (state.isLoading && state.stats.totalCount == 0)
                      const _StatsLoadingSkeleton()
                    else if (isWide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(
                            flex: 5,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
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
                                const SizedBox(height: AppSpacing.sm),
                                StatsMetricGrid(stats: state.stats),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            flex: 6,
                            child: StatsContributionHeatmap(
                              period: state.period,
                              year: state.targetYear,
                              month: state.targetMonth,
                              heatmapData: state.stats.heatmapData,
                              isHapticsEnabled: state.isHapticsEnabled,
                            ),
                          ),
                        ],
                      )
                    else
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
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
                          const SizedBox(height: AppSpacing.sm),
                          StatsMetricGrid(stats: state.stats),
                          const SizedBox(height: AppSpacing.sm),
                          StatsContributionHeatmap(
                            period: state.period,
                            year: state.targetYear,
                            month: state.targetMonth,
                            heatmapData: state.stats.heatmapData,
                            isHapticsEnabled: state.isHapticsEnabled,
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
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
    Widget box({double? width, required double height}) {
      return Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: semantic.surfaceMuted,
          borderRadius: AppRadius.mdAll,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        box(height: 170),
        const SizedBox(height: AppSpacing.sm),
        box(height: 92),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: <Widget>[
            Expanded(child: box(height: 110)),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: box(height: 110)),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        box(height: 58),
        const SizedBox(height: AppSpacing.sm),
        box(height: 180),
      ],
    );
  }
}
