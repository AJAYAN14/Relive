import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/theme/app_colors.dart';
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
    final isZh = locale.languageCode.startsWith('zh');
    return isZh
        ? DateFormat('yyyy年 MMMM', locale.toLanguageTag()).format(date)
        : DateFormat('MMMM yyyy', locale.toLanguageTag()).format(date);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final titleText = _formatPeriodTitle(context);
    final headline = period == StatsPeriod.year
        ? l10n.statsSummaryYear(titleText, stats.totalCount)
        : l10n.statsSummaryMonth(titleText, stats.totalCount);
    final itemsDetail =
        l10n.statsItemsDetail(stats.cameraPhotoCount, stats.videoCount);
    final screenshotsDetail = l10n.statsScreenshotsCount(stats.screenshotCount);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.reliveWarmOrangeBg,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            headline,
            style: const TextStyle(
              fontSize: 30,
              fontFamily: 'serif',
              fontWeight: FontWeight.bold,
              color: AppColors.reliveWarmOrangeDark,
              height: 38 / 30,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            '$itemsDetail | $screenshotsDetail',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.reliveWarmOrangeMedium,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: <Widget>[
                SizedBox(
                  width: 36,
                  height: 36,
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    tooltip: l10n.statsBack,
                    onPressed: canGoPrev
                        ? () {
                            if (isHapticsEnabled) {
                              HapticFeedback.mediumImpact();
                            }
                            onPrevTap();
                          }
                        : null,
                    icon: const Icon(
                      Icons.keyboard_arrow_left,
                      color: AppColors.reliveWarmOrangeDark,
                    ),
                  ),
                ),
                SizedBox(
                  width: 36,
                  height: 36,
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    onPressed: canGoNext
                        ? () {
                            if (isHapticsEnabled) {
                              HapticFeedback.mediumImpact();
                            }
                            onNextTap();
                          }
                        : null,
                    icon: Icon(
                      Icons.keyboard_arrow_right,
                      color: canGoNext
                          ? AppColors.reliveWarmOrangeDark
                          : AppColors.reliveWarmOrangeDark
                              .withValues(alpha: 0.3),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
