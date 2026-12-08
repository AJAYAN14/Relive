import 'package:flutter/material.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/ui/relive_bounce_tap.dart';
import '../../../core/ui/relive_responsive_scaffold.dart';

/// 深度整理中心浮层视图，集成后台智能扫描进度与四大专项清理/压缩快捷入口。
class DeepOrganizeModal extends StatelessWidget {
  /// 创建一个深度整理面板。
  const DeepOrganizeModal({
    required this.isScanning,
    required this.scanProgress,
    required this.lowQualityCount,
    required this.similarCount,
    required this.totalCount,
    required this.onBack,
    required this.onStartScan,
    required this.onOpenSimilar,
    required this.onOpenLowQuality,
    required this.onOpenVideoCompress,
    required this.onOpenImageCompress,
    super.key,
    this.hapticsEnabled = true,
    this.isTabPage = false,
    this.pendingTrashCount = 0,
    this.onOpenTrash,
  });

  /// 当前是否正在执行端侧分析扫描。
  final bool isScanning;

  /// 扫描进度（0.0–1.0）。
  final double scanProgress;

  /// 已检出低质照片数量。
  final int lowQualityCount;

  /// 已检出相似照片数量。
  final int similarCount;

  /// 媒体总数（用于估算预计扫描耗时）。
  final int totalCount;

  /// 返回关闭浮层回调。
  final VoidCallback onBack;

  /// 手动触发扫描回调。
  final VoidCallback onStartScan;

  /// 打开相似照片清理页面回调。
  final VoidCallback onOpenSimilar;

  /// 打开低质照片清理页面回调。
  final VoidCallback onOpenLowQuality;

  /// 打开视频压缩页面回调。
  final VoidCallback onOpenVideoCompress;

  /// 打开图片压缩页面回调。
  final VoidCallback onOpenImageCompress;

  /// 是否允许触觉反馈。
  final bool hapticsEnabled;

  /// 是否作为一级底部导航页展示。
  final bool isTabPage;

  /// 全局待删废纸篓计数。
  final int pendingTrashCount;

  /// 打开待删废纸篓审查回调。
  final VoidCallback? onOpenTrash;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final estimatedMinutes = ((totalCount / 1500).ceil()).clamp(1, 30);
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final bottomPadding = isTabPage
        ? ReliveLayoutMetrics.bottomNavClearance(context)
        : AppSpacing.xxl + bottomInset;
    final hasAnyResult =
        scanProgress > 0 || lowQualityCount > 0 || similarCount > 0;
    final displayProgress =
        isScanning ? scanProgress.clamp(0.0, 1.0) : (hasAnyResult ? 1.0 : 0.0);

    final toolCards = <Widget>[
      _DeepToolCard(
        icon: Icons.collections_outlined,
        iconBgColor: semantic.infoSoft,
        iconColor: semantic.onInfoSoft,
        title: l10n.organizeDeepSimilarTitle,
        subtitle: l10n.organizeDeepSimilarSubtitle,
        badgeCount: similarCount,
        hapticsEnabled: hapticsEnabled,
        onTap: onOpenSimilar,
      ),
      _DeepToolCard(
        icon: Icons.blur_on_rounded,
        iconBgColor: semantic.dangerSoft,
        iconColor: semantic.onDangerSoft,
        title: l10n.organizeDeepLowQualityTitle,
        subtitle: l10n.organizeDeepLowQualitySubtitle,
        badgeCount: lowQualityCount,
        hapticsEnabled: hapticsEnabled,
        onTap: onOpenLowQuality,
      ),
      _DeepToolCard(
        icon: Icons.video_file_outlined,
        iconBgColor: semantic.accentSoft,
        iconColor: semantic.onAccentSoft,
        title: l10n.organizeDeepVideoCompressTitle,
        subtitle: l10n.organizeDeepVideoCompressSubtitle,
        hapticsEnabled: hapticsEnabled,
        onTap: onOpenVideoCompress,
      ),
      _DeepToolCard(
        icon: Icons.photo_size_select_large_rounded,
        iconBgColor: semantic.successSoft,
        iconColor: semantic.onSuccessSoft,
        title: l10n.organizeDeepImageCompressTitle,
        subtitle: l10n.organizeDeepImageCompressSubtitle,
        hapticsEnabled: hapticsEnabled,
        onTap: onOpenImageCompress,
      ),
    ];

    final content = Column(
      children: <Widget>[
        if (!isTabPage)
          RelivePageHeader(
            title: l10n.organizeDeepTitle,
            backTooltip: l10n.organizeBack,
            onBack: onBack,
          ),
        Expanded(
          child: ListView(
            padding: EdgeInsets.only(
              top: isTabPage ? AppSpacing.md : AppSpacing.xs,
              bottom: bottomPadding,
            ),
            children: <Widget>[
              ReliveResponsiveContainer(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                ),
                child: Column(
                  children: <Widget>[
                    if (isTabPage) ...<Widget>[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              l10n.organizeDeepTitle,
                              style: textTheme.displaySmall?.copyWith(
                                color: semantic.textPrimary,
                                letterSpacing: -0.6,
                              ),
                            ),
                          ),
                          if (pendingTrashCount > 0 && onOpenTrash != null)
                            ReliveBounceTap(
                              hapticsEnabled: hapticsEnabled,
                              semanticsButton: true,
                              semanticsLabel:
                                  '${l10n.organizeViewTrash}: $pendingTrashCount',
                              focusBorderRadius: const BorderRadius.all(
                                Radius.circular(AppRadius.pill),
                              ),
                              onTap: onOpenTrash!,
                              child: Container(
                                constraints: const BoxConstraints(minHeight: 40),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: semantic.dangerSoft,
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.pill),
                                  border: Border.all(
                                    color:
                                        semantic.danger.withValues(alpha: 0.35),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    Icon(
                                      Icons.delete_outline_rounded,
                                      size: 16,
                                      color: semantic.onDangerSoft,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      '$pendingTrashCount',
                                      style: AppTypography.tabular(
                                        textTheme.labelMedium?.copyWith(
                                          color: semantic.onDangerSoft,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                    ],
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        decoration: BoxDecoration(
                          color: semantic.surface,
                          borderRadius: AppRadius.mdAll,
                          border: Border.all(color: semantic.borderSubtle),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: semantic.accentSoft,
                                    borderRadius: AppRadius.smAll,
                                  ),
                                  child: Icon(
                                    Icons.auto_awesome_rounded,
                                    color: semantic.accent,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    isScanning
                                        ? l10n.organizeDeepScanning
                                        : l10n.organizeDeepComplete,
                                    style: textTheme.titleMedium?.copyWith(
                                      color: semantic.textPrimary,
                                    ),
                                  ),
                                ),
                                if (!isScanning)
                                  IconButton(
                                    onPressed: onStartScan,
                                    tooltip: l10n.organizeDeepTitle,
                                    icon: Icon(
                                      Icons.refresh_rounded,
                                      color: semantic.accent,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.md),
                            ClipRRect(
                              borderRadius:
                                  BorderRadius.circular(AppRadius.pill),
                              child: LinearProgressIndicator(
                                value: displayProgress,
                                minHeight: 8,
                                backgroundColor: semantic.surfaceMuted,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  isScanning
                                      ? semantic.accent
                                      : (hasAnyResult
                                          ? semantic.success
                                          : semantic.borderSubtle),
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              l10n.organizeDeepDescDetailed(estimatedMinutes),
                              style: textTheme.bodySmall?.copyWith(
                                color: semantic.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final useTwoColumns = constraints.maxWidth >= 540;
                          if (!useTwoColumns) {
                            return Column(
                              children: List<Widget>.generate(
                                toolCards.length,
                                (i) => Padding(
                                  padding: EdgeInsets.only(
                                    bottom: i == toolCards.length - 1
                                        ? 0
                                        : AppSpacing.sm,
                                  ),
                                  child: toolCards[i],
                                ),
                              ),
                            );
                          }
                          return Column(
                            children: <Widget>[
                              IntrinsicHeight(
                                child: Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: <Widget>[
                                    Expanded(child: toolCards[0]),
                                    const SizedBox(width: AppSpacing.sm),
                                    Expanded(child: toolCards[1]),
                                  ],
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              IntrinsicHeight(
                                child: Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: <Widget>[
                                    Expanded(child: toolCards[2]),
                                    const SizedBox(width: AppSpacing.sm),
                                    Expanded(child: toolCards[3]),
                                  ],
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      );

    if (isTabPage) {
      return Scaffold(
        backgroundColor: semantic.canvas,
        body: SafeArea(
          bottom: false,
          child: content,
        ),
      );
    }

    return Material(
      color: semantic.canvas,
      child: content,
    );
  }
}

class _DeepToolCard extends StatelessWidget {
  const _DeepToolCard({
    required this.icon,
    required this.iconBgColor,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.badgeCount,
    this.hapticsEnabled = true,
  });

  final IconData icon;
  final Color iconBgColor;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final int? badgeCount;
  final bool hapticsEnabled;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    return ReliveBounceTap(
      hapticsEnabled: hapticsEnabled,
      semanticsButton: true,
      semanticsLabel: badgeCount != null && badgeCount! > 0
          ? '$title ($badgeCount)'
          : title,
      focusBorderRadius: AppRadius.mdAll,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: semantic.surface,
          borderRadius: AppRadius.mdAll,
          border: Border.all(color: semantic.borderSubtle),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: iconBgColor,
                borderRadius: AppRadius.smAll,
              ),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Text(
                    title,
                    style: textTheme.titleMedium?.copyWith(
                      color: semantic.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: textTheme.bodySmall?.copyWith(
                      color: semantic.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (badgeCount != null && badgeCount! > 0) ...<Widget>[
              const SizedBox(width: AppSpacing.xs),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: semantic.accentSoft,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  '$badgeCount',
                  style: AppTypography.tabular(
                    textTheme.labelMedium?.copyWith(
                      color: semantic.onAccentSoft,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(width: AppSpacing.xxs),
            Icon(
              Icons.chevron_right_rounded,
              color: semantic.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
