import 'package:flutter/material.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/relive_bounce_tap.dart';

/// 深度整理中心浮层视图，集成后台智能扫描进与四大专项清理/压缩快捷入口。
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

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final estimatedMinutes = ((totalCount / 1500).ceil()).clamp(1, 30);

    return Material(
      color: AppColors.reliveGray50,
      child: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  Align(
                    alignment: Alignment.centerLeft,
                    child: ReliveBounceTap(
                      hapticsEnabled: hapticsEnabled,
                      onTap: onBack,
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.reliveBlack.withValues(alpha: 0.05),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.arrow_back_rounded,
                          color: AppColors.reliveBlack,
                          semanticLabel: l10n.organizeBack,
                        ),
                      ),
                    ),
                  ),
                  Text(
                    l10n.organizeDeepTitle,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.reliveBlack,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.reliveWhite,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: AppColors.reliveBlack.withValues(alpha: 0.05),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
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
                                color: AppColors.relivePrimaryContainer,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(
                                Icons.auto_awesome_rounded,
                                color: AppColors.relivePrimary,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                isScanning
                                    ? l10n.organizeDeepScanning
                                    : l10n.organizeDeepComplete,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.reliveBlack,
                                ),
                              ),
                            ),
                            if (!isScanning)
                              IconButton(
                                onPressed: onStartScan,
                                icon: const Icon(
                                  Icons.refresh_rounded,
                                  color: AppColors.relivePrimary,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: isScanning
                                ? scanProgress.clamp(0.0, 1.0)
                                : 1.0,
                            minHeight: 8,
                            backgroundColor: AppColors.reliveGray100,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              isScanning
                                  ? AppColors.relivePrimary
                                  : AppColors.reliveGreen500,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          l10n.organizeDeepDescDetailed(estimatedMinutes),
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.reliveGray500,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  _DeepToolCard(
                    icon: Icons.collections_outlined,
                    iconBgColor: AppColors.reliveBlue100,
                    iconColor: AppColors.reliveBlue600,
                    title: l10n.organizeDeepSimilarTitle,
                    subtitle: l10n.organizeDeepSimilarSubtitle,
                    badgeCount: similarCount,
                    hapticsEnabled: hapticsEnabled,
                    onTap: onOpenSimilar,
                  ),
                  const SizedBox(height: 12),
                  _DeepToolCard(
                    icon: Icons.blur_on_rounded,
                    iconBgColor: AppColors.reliveRed50,
                    iconColor: AppColors.reliveRed500,
                    title: l10n.organizeDeepLowQualityTitle,
                    subtitle: l10n.organizeDeepLowQualitySubtitle,
                    badgeCount: lowQualityCount,
                    hapticsEnabled: hapticsEnabled,
                    onTap: onOpenLowQuality,
                  ),
                  const SizedBox(height: 12),
                  _DeepToolCard(
                    icon: Icons.video_file_outlined,
                    iconBgColor: AppColors.relivePurple50,
                    iconColor: AppColors.relivePurple500,
                    title: l10n.organizeDeepVideoCompressTitle,
                    subtitle: l10n.organizeDeepVideoCompressSubtitle,
                    hapticsEnabled: hapticsEnabled,
                    onTap: onOpenVideoCompress,
                  ),
                  const SizedBox(height: 12),
                  _DeepToolCard(
                    icon: Icons.photo_size_select_large_rounded,
                    iconBgColor: AppColors.reliveGreen50,
                    iconColor: AppColors.reliveGreen600,
                    title: l10n.organizeDeepImageCompressTitle,
                    subtitle: l10n.organizeDeepImageCompressSubtitle,
                    hapticsEnabled: hapticsEnabled,
                    onTap: onOpenImageCompress,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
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
    return ReliveBounceTap(
      hapticsEnabled: hapticsEnabled,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.reliveWhite,
          borderRadius: BorderRadius.circular(20),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: AppColors.reliveBlack.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: iconBgColor,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: iconColor, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.reliveBlack,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.reliveGray500,
                    ),
                  ),
                ],
              ),
            ),
            if (badgeCount != null && badgeCount! > 0) ...<Widget>[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.relivePrimaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  '$badgeCount',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.relivePrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.reliveGray400,
            ),
          ],
        ),
      ),
    );
  }
}
