import 'package:flutter/material.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../model/stats_models.dart';

/// 2x2 拍摄指标卡片组（视频时长、拍摄足迹、喜欢标记、最活跃单日）。
class StatsMetricGrid extends StatelessWidget {
  /// 创建一个指标网格卡片组。
  const StatsMetricGrid({
    required this.stats,
    super.key,
  });

  /// 拍摄统计数据。
  final ShootingStatsData stats;

  String _formatComparisonText(BuildContext context, MovieComparison? data) {
    if (data == null) {
      return '';
    }
    final l10n = context.l10n;
    final isZh = Localizations.localeOf(context).languageCode.startsWith('zh');
    switch (data.type) {
      case MovieComparisonType.shortDrama:
        return l10n.statsMovieShortDrama(data.ratioText);
      case MovieComparisonType.tvSeries:
        return l10n.statsMovieTvSeries(data.ratioText);
      case MovieComparisonType.movie:
        if (isZh && data.movieTitleZh != null) {
          final parts = data.movieTitleZh!.split('|');
          final title = parts.first;
          final ratio = parts.length > 1 ? parts[1] : data.ratioText;
          return l10n.statsMovieRatio(ratio, title);
        }
        return l10n.statsMovieRatio(data.ratioText, data.movieTitleEn ?? '');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = context.semanticColors;
    final durationText =
        (stats.totalDurationMins == 0 && stats.videoCount > 0)
            ? l10n.statsVideoDurationLessThanOne
            : l10n.statsVideoDurationMins(stats.totalDurationMins);
    final comparisonText = _formatComparisonText(context, stats.movieComparison);

    return Column(
      children: <Widget>[
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(
                child: _MetricCard(
                  icon: Icons.videocam_outlined,
                  badgeColor: semantic.infoSoft,
                  iconColor: semantic.onInfoSoft,
                  title: l10n.statsVideoTitle,
                  value: durationText,
                  subtitle: comparisonText.isNotEmpty ? comparisonText : null,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _MetricCard(
                  icon: Icons.place_outlined,
                  badgeColor: semantic.warningSoft,
                  iconColor: semantic.onWarningSoft,
                  title: l10n.statsLocationTitle,
                  value: l10n.statsLocationCount(stats.locationCount),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(
                child: _MetricCard(
                  icon: Icons.favorite_border_rounded,
                  badgeColor: semantic.accentSoft,
                  iconColor: semantic.onAccentSoft,
                  title: l10n.statsLikesTitle,
                  value: stats.likedCount.toString(),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _MetricCard(
                  icon: Icons.whatshot_outlined,
                  badgeColor: semantic.successSoft,
                  iconColor: semantic.onSuccessSoft,
                  title: l10n.statsActiveDayTitle,
                  value: stats.mostActiveDate != null
                      ? l10n.statsMostActiveDetail(
                          stats.mostActiveDate!,
                          stats.mostActiveCount,
                        )
                      : l10n.statsActiveEmpty,
                  compactValue: stats.mostActiveDate != null,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.badgeColor,
    required this.iconColor,
    required this.title,
    required this.value,
    this.compactValue = false,
    this.subtitle,
  });

  final IconData icon;
  final Color badgeColor;
  final Color iconColor;
  final String title;
  final String value;
  final bool compactValue;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    return Tooltip(
      message: '$title: $value',
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: semantic.surface,
          borderRadius: AppRadius.mdAll,
          border: Border.all(color: semantic.borderSubtle),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: badgeColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: Icon(icon, size: 16, color: iconColor),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelLarge?.copyWith(
                      color: semantic.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  value,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.tabular(
                    (compactValue
                            ? textTheme.titleMedium
                            : textTheme.titleLarge)
                        ?.copyWith(
                      color: semantic.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (subtitle != null) ...<Widget>[
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    subtitle!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: semantic.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
