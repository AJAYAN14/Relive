import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/ui/relive_bounce_tap.dart';
import '../model/stats_models.dart';

/// 统计总览大卡片，展示当前周期标题、总量汇总与前后翻页按钮。
class StatsSummaryBanner extends StatelessWidget {
  /// 创建一个统计总览大卡片。
  const StatsSummaryBanner({
    required this.period,
    required this.year,
    required this.month,
    required this.canGoNext,
    required this.canGoPrev,
    required this.stats,
    super.key,
    this.isHapticsEnabled = true,
    required this.onPrevTap,
    required this.onNextTap,
  });

  /// 当前统计周期。
  final StatsPeriod period;

  /// 目标年份。
  final int year;

  /// 目标月份（1~12）。
  final int month;

  /// 是否允许向后切换。
  final bool canGoNext;

  /// 是否允许向前切换。
  final bool canGoPrev;

  /// 统计结果数据。
  final ShootingStatsData stats;

  /// 是否启用触觉反馈。
  final bool isHapticsEnabled;

  /// 切换上一周期回调。
  final VoidCallback onPrevTap;

  /// 切换下一周期回调。
  final VoidCallback onNextTap;

  String _formatPeriodTitle(BuildContext context) {
    if (period == StatsPeriod.year) {
      return year.toString();
    }
    final locale = Localizations.localeOf(context);
    final date = DateTime(year, month, 1);
    return DateFormat.yMMMM(locale.toLanguageTag()).format(date);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final matL10n = MaterialLocalizations.of(context);
    final titleText = _formatPeriodTitle(context);
    final headline = period == StatsPeriod.year
        ? l10n.statsSummaryYear(titleText, stats.totalCount)
        : l10n.statsSummaryMonth(titleText, stats.totalCount);
    final itemsDetail =
        l10n.statsItemsDetail(stats.cameraPhotoCount, stats.videoCount);
    final screenshotsDetail = l10n.statsScreenshotsCount(stats.screenshotCount);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: semantic.accentSoft,
        borderRadius: AppRadius.mdAll,
        border: Border.all(
          color: semantic.accent.withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            headline,
            style: AppTypography.tabular(
              textTheme.headlineMedium?.copyWith(
                color: semantic.onAccentSoft,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '$itemsDetail · $screenshotsDetail',
            style: AppTypography.tabular(
              textTheme.bodyMedium?.copyWith(
                color: semantic.onAccentSoft.withValues(alpha: 0.85),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: <Widget>[
              _BannerNavButton(
                icon: Icons.chevron_left_rounded,
                tooltip: matL10n.previousPageTooltip,
                enabled: canGoPrev,
                hapticsEnabled: isHapticsEnabled,
                onTap: onPrevTap,
              ),
              const SizedBox(width: AppSpacing.xs),
              _BannerNavButton(
                icon: Icons.chevron_right_rounded,
                tooltip: matL10n.nextPageTooltip,
                enabled: canGoNext,
                hapticsEnabled: isHapticsEnabled,
                onTap: onNextTap,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BannerNavButton extends StatelessWidget {
  const _BannerNavButton({
    required this.icon,
    required this.tooltip,
    required this.enabled,
    required this.hapticsEnabled,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final bool enabled;
  final bool hapticsEnabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    return ReliveBounceTap(
      enabled: enabled,
      semanticsButton: true,
      semanticsLabel: tooltip,
      focusBorderRadius:
          const BorderRadius.all(Radius.circular(AppRadius.pill)),
      onTap: () {
        if (hapticsEnabled) {
          HapticFeedback.mediumImpact();
        }
        onTap();
      },
      child: Opacity(
        opacity: enabled ? 1.0 : 0.35,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Center(
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: semantic.surface.withValues(alpha: 0.72),
                shape: BoxShape.circle,
                border: Border.all(
                  color: semantic.accent.withValues(alpha: 0.2),
                ),
              ),
              child: Icon(
                icon,
                size: 22,
                color: semantic.onAccentSoft,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
