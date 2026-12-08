import 'package:flutter/material.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/theme/app_colors.dart';
import '../model/stats_models.dart';

/// 2x2 拍摄指标彩色网格卡片组（视频时长、拍摄足迹、喜欢标记、最活跃单日）。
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
                  backgroundColor: AppColors.reliveBlue50,
                  icon: Icons.videocam_outlined,
                  iconAndTitleColor: AppColors.reliveBlue800,
                  title: l10n.statsVideoTitle,
                  value: durationText,
                  valueColor: AppColors.reliveBlue900,
                  subtitle: comparisonText.isNotEmpty ? comparisonText : null,
                  subtitleColor: AppColors.reliveBlue400,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MetricCard(
                  backgroundColor: AppColors.reliveAmber100,
                  icon: Icons.place_outlined,
                  iconAndTitleColor: AppColors.reliveAmber800,
                  title: l10n.statsLocationTitle,
                  value: l10n.statsLocationCount(stats.locationCount),
                  valueColor: AppColors.reliveAmber900,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 100),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(
                  child: _MetricCard(
                    backgroundColor: AppColors.reliveGreen50,
                    icon: Icons.favorite_border,
                    iconAndTitleColor: AppColors.reliveGreen800,
                    title: l10n.statsLikesTitle,
                    value: stats.likedCount.toString(),
                    valueColor: AppColors.reliveGreen900,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _MetricCard(
                    backgroundColor: AppColors.relivePurple50,
                    icon: Icons.whatshot_outlined,
                    iconAndTitleColor: AppColors.relivePurple800,
                    title: l10n.statsActiveDayTitle,
                    value: stats.mostActiveDate != null
                        ? l10n.statsMostActiveDetail(
                            stats.mostActiveDate!,
                            stats.mostActiveCount,
                          )
                        : l10n.statsActiveEmpty,
                    valueFontSize: stats.mostActiveDate != null ? 16 : 18,
                    valueColor: AppColors.relivePurple900,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.backgroundColor,
    required this.icon,
    required this.iconAndTitleColor,
    required this.title,
    required this.value,
    required this.valueColor,
    this.valueFontSize = 18,
    this.subtitle,
    this.subtitleColor,
  });

  final Color backgroundColor;
  final IconData icon;
  final Color iconAndTitleColor;
  final String title;
  final String value;
  final Color valueColor;
  final double valueFontSize;
  final String? subtitle;
  final Color? subtitleColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, size: 15, color: iconAndTitleColor),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: iconAndTitleColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: valueFontSize,
              fontFamily: 'serif',
              fontWeight: FontWeight.bold,
              color: valueColor,
            ),
          ),
          if (subtitle != null) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              style: TextStyle(
                fontSize: 11,
                height: 14 / 11,
                color: subtitleColor,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
