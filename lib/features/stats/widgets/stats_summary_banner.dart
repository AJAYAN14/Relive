import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/ui/relive_bounce_tap.dart';
import '../model/stats_models.dart';

/// 统计总览仪表大卡片，支持翻页方向过渡、数字滚动变化及分布比例条平滑伸缩。
class StatsSummaryBanner extends StatefulWidget {
  /// 创建一个统计总览仪表大卡片。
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

  @override
  State<StatsSummaryBanner> createState() => _StatsSummaryBannerState();
}

class _StatsSummaryBannerState extends State<StatsSummaryBanner> {
  late int _previousCount;
  int _slideDirection = 1;

  @override
  void initState() {
    super.initState();
    _previousCount = widget.stats.totalCount;
  }

  @override
  void didUpdateWidget(covariant StatsSummaryBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.stats.totalCount != widget.stats.totalCount) {
      _previousCount = oldWidget.stats.totalCount;
    }
    final oldKey = oldWidget.year * 12 + oldWidget.month;
    final newKey = widget.year * 12 + widget.month;
    if (newKey != oldKey) {
      _slideDirection = newKey > oldKey ? 1 : -1;
    } else if (oldWidget.period != widget.period) {
      _slideDirection = widget.period == StatsPeriod.month ? 1 : -1;
    }
  }

  String _formatPeriodTitle(BuildContext context) {
    if (widget.period == StatsPeriod.year) {
      return widget.year.toString();
    }
    final locale = Localizations.localeOf(context);
    final date = DateTime(widget.year, widget.month, 1);
    return DateFormat.yMMMM(locale.toLanguageTag()).format(date);
  }

  List<BoxShadow> _shadows(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (isDark) {
      return <BoxShadow>[
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.30),
          blurRadius: 16,
          offset: const Offset(0, 4),
        ),
      ];
    }
    return <BoxShadow>[
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.035),
        blurRadius: 18,
        offset: const Offset(0, 6),
      ),
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.025),
        blurRadius: 3,
        offset: const Offset(0, 1),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final matL10n = MaterialLocalizations.of(context);
    final titleText = _formatPeriodTitle(context);
    final headline = widget.period == StatsPeriod.year
        ? l10n.statsSummaryYear(titleText, widget.stats.totalCount)
        : l10n.statsSummaryMonth(titleText, widget.stats.totalCount);
    final itemsDetail = l10n.statsItemsDetail(
      widget.stats.cameraPhotoCount,
      widget.stats.videoCount,
    );
    final screenshotsDetail =
        l10n.statsScreenshotsCount(widget.stats.screenshotCount);
    final reducedMotion = AppMotion.isReduced(context);
    final switchDuration = AppMotion.resolveDuration(
      context,
      const Duration(milliseconds: 220),
    );
    final countDuration = AppMotion.resolveDuration(
      context,
      const Duration(milliseconds: 340),
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: semantic.surface,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: Colors.transparent),
        boxShadow: _shadows(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: AnimatedSwitcher(
                    duration: switchDuration,
                    transitionBuilder: (child, animation) {
                      if (reducedMotion) {
                        return FadeTransition(opacity: animation, child: child);
                      }
                      final offsetTween = Tween<Offset>(
                        begin: Offset(0.04 * _slideDirection, 0),
                        end: Offset.zero,
                      );
                      return FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: offsetTween.animate(
                            CurvedAnimation(
                              parent: animation,
                              curve: Curves.easeOutCubic,
                            ),
                          ),
                          child: child,
                        ),
                      );
                    },
                    child: Container(
                      key: ValueKey<String>(headline),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: semantic.accentSoft,
                        borderRadius: const BorderRadius.all(
                          Radius.circular(AppRadius.pill),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            Icons.calendar_today_rounded,
                            size: 14,
                            color: semantic.onAccentSoft,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              headline,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.tabular(
                                textTheme.labelLarge?.copyWith(
                                  color: semantic.onAccentSoft,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              _BannerNavButton(
                icon: Icons.chevron_left_rounded,
                tooltip: matL10n.previousPageTooltip,
                enabled: widget.canGoPrev,
                hapticsEnabled: widget.isHapticsEnabled,
                onTap: widget.onPrevTap,
              ),
              const SizedBox(width: AppSpacing.xs),
              _BannerNavButton(
                icon: Icons.chevron_right_rounded,
                tooltip: matL10n.nextPageTooltip,
                enabled: widget.canGoNext,
                hapticsEnabled: widget.isHapticsEnabled,
                onTap: widget.onNextTap,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: <Widget>[
              TweenAnimationBuilder<double>(
                tween: Tween<double>(
                  begin: _previousCount.toDouble(),
                  end: widget.stats.totalCount.toDouble(),
                ),
                duration: countDuration,
                curve: Curves.easeOutCubic,
                builder: (context, value, _) {
                  return Text(
                    '${value.round()}',
                    style: AppTypography.tabular(
                      textTheme.displaySmall?.copyWith(
                        fontSize: 40,
                        height: 1.05,
                        fontWeight: FontWeight.w800,
                        color: semantic.textPrimary,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  titleText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium?.copyWith(
                    color: semantic.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _MediaCompositionBar(
            cameraCount: widget.stats.cameraPhotoCount,
            videoCount: widget.stats.videoCount,
            screenshotCount: widget.stats.screenshotCount,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '$itemsDetail · $screenshotsDetail',
            style: AppTypography.tabular(
              textTheme.bodySmall?.copyWith(
                color: semantic.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MediaCompositionBar extends StatelessWidget {
  const _MediaCompositionBar({
    required this.cameraCount,
    required this.videoCount,
    required this.screenshotCount,
  });

  final int cameraCount;
  final int videoCount;
  final int screenshotCount;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final total = cameraCount + videoCount + screenshotCount;
    final animDuration = AppMotion.resolveDuration(
      context,
      const Duration(milliseconds: 320),
    );

    if (total <= 0) {
      return Container(
        height: 10,
        decoration: BoxDecoration(
          color: semantic.surfaceMuted,
          borderRadius: const BorderRadius.all(Radius.circular(AppRadius.pill)),
        ),
      );
    }

    final cameraRatio = cameraCount / total;
    final videoRatio = videoCount / total;
    final screenshotRatio = screenshotCount / total;

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth;
        final activeGaps = <bool>[
          cameraCount > 0,
          videoCount > 0,
          screenshotCount > 0,
        ].where((has) => has).length - 1;
        final usableW = (maxW - activeGaps * 2).clamp(0.0, maxW);

        return ClipRRect(
          borderRadius: const BorderRadius.all(Radius.circular(AppRadius.pill)),
          child: SizedBox(
            height: 10,
            width: maxW,
            child: Row(
              children: <Widget>[
                if (cameraCount > 0)
                  AnimatedContainer(
                    duration: animDuration,
                    curve: Curves.easeOutCubic,
                    width: usableW * cameraRatio,
                    height: 10,
                    margin: EdgeInsetsDirectional.only(
                      end: (videoCount > 0 || screenshotCount > 0) ? 2 : 0,
                    ),
                    color: semantic.accent,
                  ),
                if (videoCount > 0)
                  AnimatedContainer(
                    duration: animDuration,
                    curve: Curves.easeOutCubic,
                    width: usableW * videoRatio,
                    height: 10,
                    margin: EdgeInsetsDirectional.only(
                      end: screenshotCount > 0 ? 2 : 0,
                    ),
                    color: semantic.info,
                  ),
                if (screenshotCount > 0)
                  AnimatedContainer(
                    duration: animDuration,
                    curve: Curves.easeOutCubic,
                    width: usableW * screenshotRatio,
                    height: 10,
                    color: semantic.warning,
                  ),
              ],
            ),
          ),
        );
      },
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
          width: 40,
          height: 40,
          child: Center(
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: semantic.surfaceMuted,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 20,
                color: semantic.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
