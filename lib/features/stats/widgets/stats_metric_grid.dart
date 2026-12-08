import 'package:flutter/material.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../model/stats_models.dart';

/// 非对称 Bento 拍摄指标卡片组（采用通透微阴影与同心圆角排版，消除生硬边框套娃）。
class StatsMetricGrid extends StatelessWidget {
  /// 创建一个 Bento 指标卡片组。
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
    final activeDayText = stats.mostActiveDate != null
        ? l10n.statsMostActiveDetail(
            stats.mostActiveDate!,
            stats.mostActiveCount,
          )
        : l10n.statsActiveEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _FeaturedVideoCard(
          title: l10n.statsVideoTitle,
          value: durationText,
          comparisonText: comparisonText.isNotEmpty ? comparisonText : null,
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: <Widget>[
            Expanded(
              child: _CompactMetricTile(
                icon: Icons.place_outlined,
                badgeColor: semantic.warningSoft,
                iconColor: semantic.onWarningSoft,
                title: l10n.statsLocationTitle,
                value: l10n.statsLocationCount(stats.locationCount),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _CompactMetricTile(
                icon: Icons.favorite_border_rounded,
                badgeColor: semantic.accentSoft,
                iconColor: semantic.onAccentSoft,
                title: l10n.statsLikesTitle,
                value: stats.likedCount.toString(),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        _HighlightStripCard(
          icon: Icons.local_fire_department_rounded,
          badgeColor: semantic.successSoft,
          iconColor: semantic.onSuccessSoft,
          title: l10n.statsActiveDayTitle,
          value: activeDayText,
        ),
      ],
    );
  }
}

List<BoxShadow> _metricCardShadows(BuildContext context) {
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

class _FeaturedVideoCard extends StatelessWidget {
  const _FeaturedVideoCard({
    required this.title,
    required this.value,
    this.comparisonText,
  });

  final String title;
  final String value;
  final String? comparisonText;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final animDuration = AppMotion.resolveDuration(context, AppMotion.fast);

    return Tooltip(
      message: '$title: $value',
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: semantic.surface,
          borderRadius: AppRadius.mdAll,
          border: Border.all(color: Colors.transparent),
          boxShadow: _metricCardShadows(context),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: semantic.infoSoft,
                borderRadius: const BorderRadius.all(Radius.circular(12)),
              ),
              alignment: Alignment.center,
              child: Icon(
                Icons.videocam_outlined,
                size: 22,
                color: semantic.onInfoSoft,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelLarge?.copyWith(
                      color: semantic.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  AnimatedSwitcher(
                    duration: animDuration,
                    child: Align(
                      key: ValueKey<String>(value),
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.tabular(
                          textTheme.headlineSmall?.copyWith(
                            color: semantic.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (comparisonText != null) ...<Widget>[
                    const SizedBox(height: AppSpacing.xs),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: semantic.infoSoft,
                        borderRadius: const BorderRadius.all(
                          Radius.circular(AppRadius.pill),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            Icons.movie_outlined,
                            size: 13,
                            color: semantic.onInfoSoft,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              comparisonText!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.labelMedium?.copyWith(
                                color: semantic.onInfoSoft,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompactMetricTile extends StatelessWidget {
  const _CompactMetricTile({
    required this.icon,
    required this.badgeColor,
    required this.iconColor,
    required this.title,
    required this.value,
  });

  final IconData icon;
  final Color badgeColor;
  final Color iconColor;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final animDuration = AppMotion.resolveDuration(context, AppMotion.fast);

    return Tooltip(
      message: '$title: $value',
      child: Container(
        constraints: const BoxConstraints(minHeight: 110),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: semantic.surface,
          borderRadius: AppRadius.mdAll,
          border: Border.all(color: Colors.transparent),
          boxShadow: _metricCardShadows(context),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: badgeColor,
                    borderRadius: const BorderRadius.all(Radius.circular(8)),
                  ),
                  alignment: Alignment.center,
                  child: Icon(icon, size: 17, color: iconColor),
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
            AnimatedSwitcher(
              duration: animDuration,
              child: Align(
                key: ValueKey<String>(value),
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.tabular(
                    textTheme.headlineSmall?.copyWith(
                      color: semantic.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HighlightStripCard extends StatelessWidget {
  const _HighlightStripCard({
    required this.icon,
    required this.badgeColor,
    required this.iconColor,
    required this.title,
    required this.value,
  });

  final IconData icon;
  final Color badgeColor;
  final Color iconColor;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final animDuration = AppMotion.resolveDuration(context, AppMotion.fast);

    return Tooltip(
      message: '$title: $value',
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: semantic.surface,
          borderRadius: AppRadius.mdAll,
          border: Border.all(color: Colors.transparent),
          boxShadow: _metricCardShadows(context),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: badgeColor,
                borderRadius: const BorderRadius.all(Radius.circular(10)),
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: 18, color: iconColor),
            ),
            const SizedBox(width: AppSpacing.sm),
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
            const SizedBox(width: AppSpacing.sm),
            AnimatedSwitcher(
              duration: animDuration,
              child: Text(
                key: ValueKey<String>(value),
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.tabular(
                  textTheme.titleSmall?.copyWith(
                    color: semantic.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
