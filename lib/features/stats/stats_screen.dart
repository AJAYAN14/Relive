import 'package:flutter/material.dart';

import '../../core/common/context_extensions.dart';
import '../../core/common/media_format_extensions.dart';
import '../../core/theme/app_design_tokens.dart';
import '../../core/theme/app_typography.dart';
import '../../core/ui/relive_responsive_scaffold.dart';
import 'model/stats_models.dart';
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
    this.onOrganizeMonth,
  });

  /// 拍摄统计状态控制器。
  final StatsController controller;

  /// 点击热力图选中日期跳转按月整理回调（格式 `yyyy-MM`）。
  final ValueChanged<String>? onOrganizeMonth;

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
                                _OrganizeAchievementsCard(state: state),
                                const SizedBox(height: AppSpacing.sm),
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
                              onOrganizeMonth: onOrganizeMonth,
                            ),
                          ),
                        ],
                      )
                    else
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          _OrganizeAchievementsCard(state: state),
                          const SizedBox(height: AppSpacing.sm),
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
                            onOrganizeMonth: onOrganizeMonth,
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

class _OrganizeAchievementsCard extends StatelessWidget {
  const _OrganizeAchievementsCard({required this.state});

  final StatsState state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: semantic.surface,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: semantic.borderSubtle),
        boxShadow: isDark
            ? <BoxShadow>[
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.24),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : <BoxShadow>[
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: semantic.accentSoft,
                  borderRadius: const BorderRadius.all(Radius.circular(8)),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.auto_awesome_rounded,
                  size: 16,
                  color: semantic.onAccentSoft,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  l10n.statsOrganizeProgressTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall?.copyWith(
                    color: semantic.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: <Widget>[
              Expanded(
                child: _AchievementMetricCell(
                  value: '${state.organizedCount}',
                  label: l10n.statsOrganizedCount,
                  valueColor: semantic.accent,
                ),
              ),
              Expanded(
                child: _AchievementMetricCell(
                  value: '${state.trashedCount}',
                  label: l10n.statsTrashedCount,
                  valueColor: semantic.danger,
                ),
              ),
              Expanded(
                child: _AchievementMetricCell(
                  value: state.savedBytes.toFormattedFileSize(),
                  label: l10n.statsSavedSpace,
                  valueColor: semantic.success,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AchievementMetricCell extends StatelessWidget {
  const _AchievementMetricCell({
    required this.value,
    required this.label,
    required this.valueColor,
  });

  final String value;
  final String label;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.tabular(
            textTheme.titleMedium?.copyWith(
              color: valueColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textTheme.labelSmall?.copyWith(
            color: semantic.textSecondary,
          ),
        ),
      ],
    );
  }
}
