import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/common/media_format_extensions.dart';
import '../../../core/model/media_item.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/relive_bounce_tap.dart';
import '../../../core/ui/relive_confetti.dart';
import '../../../core/ui/relive_thumbnail.dart';
import '../model/compress_models.dart';

/// 压缩风险提示卡片。
class CompressionWarningCard extends StatelessWidget {
  /// 创建一个压缩提示卡片。
  const CompressionWarningCard({
    required this.title,
    required this.message,
    super.key,
  });

  /// 警告标题。
  final String title;

  /// 警告说明正文。
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.reliveWarningRedBg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppColors.reliveWarningRedText,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            style: const TextStyle(
              fontSize: 12,
              height: 16 / 12,
              color: AppColors.reliveWarningRedBody,
            ),
          ),
        ],
      ),
    );
  }
}

/// 压缩页底部进度与启动操作栏。
class CompressionFooter extends StatelessWidget {
  /// 创建一个底部进度操作栏。
  const CompressionFooter({
    required this.isCompressing,
    required this.progress,
    required this.actionLabel,
    required this.compressingLabel,
    required this.enabled,
    super.key,
    this.activeName,
    this.errorMessage,
    required this.onCompress,
  });

  /// 当前是否正在压缩。
  final bool isCompressing;

  /// 总体进度（0.0–1.0）。
  final double progress;

  /// 当前正在处理的媒体文件名。
  final String? activeName;

  /// 错误提示文案。
  final String? errorMessage;

  /// 空闲态按钮文案。
  final String actionLabel;

  /// 压缩中态按钮文案。
  final String compressingLabel;

  /// 按钮是否可用。
  final bool enabled;

  /// 点击开始压缩回调。
  final VoidCallback onCompress;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final clampedProgress = progress.clamp(0.0, 1.0);
    final isActionActive = enabled && !isCompressing;

    return Material(
      color: colorScheme.surface,
      elevation: 4,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: isCompressing
                  ? Padding(
                      key: const ValueKey<String>('compress_progress'),
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Column(
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: Text(
                                  (activeName == null || activeName!.isEmpty)
                                      ? compressingLabel
                                      : activeName!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.reliveGray600,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${(clampedProgress * 100).toInt()}%',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.reliveBlue500,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: LinearProgressIndicator(
                              value: clampedProgress,
                              minHeight: 6,
                              color: AppColors.reliveBlue500,
                              backgroundColor: AppColors.reliveGray200,
                            ),
                          ),
                        ],
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            if (errorMessage != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  errorMessage!,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.reliveRed500,
                  ),
                ),
              ),
            ReliveBounceTap(
              enabled: isActionActive,
              onTap: onCompress,
              child: Container(
                height: 48,
                decoration: BoxDecoration(
                  color: isActionActive
                      ? AppColors.relivePrimary
                      : AppColors.reliveGray200,
                  borderRadius: BorderRadius.circular(16),
                ),
                alignment: Alignment.center,
                child: Text(
                  isCompressing ? compressingLabel : actionLabel,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: isActionActive
                        ? AppColors.reliveWhite
                        : AppColors.reliveGray600,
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

/// 批量压缩完成后的结果汇总与原文件处理覆盖视图。
class CompressionResultView extends StatelessWidget {
  /// 创建一个压缩结果总结视图。
  const CompressionResultView({
    required this.summary,
    required this.title,
    required this.savedLabel,
    required this.countLabel,
    required this.beforeLabel,
    required this.afterLabel,
    required this.ratioLabel,
    required this.deleteOriginalLabel,
    required this.keepOriginalLabel,
    required this.cacheKeyPrefix,
    required this.thumbnailLoader,
    super.key,
    this.isDeleting = false,
    this.isHapticsEnabled = true,
    required this.onKeepOriginal,
    required this.onDeleteOriginal,
  });

  /// 压缩汇总数据。
  final CompressionSummary summary;

  /// 结果页顶部标题。
  final String title;

  /// 节省空间标签。
  final String savedLabel;

  /// 已压缩项数标签。
  final String countLabel;

  /// 原体积前缀文案。
  final String beforeLabel;

  /// 压缩后体积前缀文案。
  final String afterLabel;

  /// 压缩比前缀文案。
  final String ratioLabel;

  /// 删除原文件按钮文案。
  final String deleteOriginalLabel;

  /// 保留原文件按钮文案。
  final String keepOriginalLabel;

  /// 缩略图缓存键前缀。
  final String cacheKeyPrefix;

  /// 缩略图加载回调。
  final Future<Uint8List?> Function(MediaItem item) thumbnailLoader;

  /// 是否正在执行删除请求。
  final bool isDeleting;

  /// 全局触觉开关。
  final bool isHapticsEnabled;

  /// 点击保留原文件回调。
  final VoidCallback onKeepOriginal;

  /// 点击删除原文件回调。
  final VoidCallback onDeleteOriginal;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return ColoredBox(
      color: colorScheme.surfaceContainerHighest,
      child: Stack(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            child: Column(
              children: <Widget>[
                const SizedBox(height: 32),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colorScheme.surface,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        '$savedLabel ${summary.savedBytes.toFormattedFileSize()}',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '$countLabel ${summary.items.length}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.reliveGray600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: summary.items.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final entry = summary.items[index];
                      final ratio = entry.originalSize > 0
                          ? ((entry.outputSize / entry.originalSize) * 100)
                              .toInt()
                          : 0;
                      return Container(
                        key: ValueKey<int>(entry.id),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.reliveSlate100,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: <Widget>[
                            SizedBox(
                              width: 56,
                              height: 56,
                              child: ReliveThumbnail(
                                cacheKey: '${cacheKeyPrefix}_${entry.id}',
                                loader: () =>
                                    thumbnailLoader(entry.originalItem),
                                cacheWidth: 168,
                                cacheHeight: 168,
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    entry.displayName.isEmpty
                                        ? '#${entry.id}'
                                        : entry.displayName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.reliveBlack,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '$beforeLabel ${entry.originalSize.toFormattedFileSize()} · $afterLabel ${entry.outputSize.toFormattedFileSize()}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.reliveBlack,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '$ratioLabel $ratio%',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.reliveGray600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                ReliveBounceTap(
                  enabled: !isDeleting,
                  onTap: onDeleteOriginal,
                  child: Container(
                    width: double.infinity,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.reliveGray900,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      deleteOriginalLabel,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.reliveWhite,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                ReliveBounceTap(
                  enabled: !isDeleting,
                  onTap: onKeepOriginal,
                  child: Container(
                    width: double.infinity,
                    height: 48,
                    decoration: BoxDecoration(
                      color: colorScheme.surface,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      keepOriginalLabel,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned.fill(
            child: ReliveConfetti(hapticsEnabled: isHapticsEnabled),
          ),
        ],
      ),
    );
  }
}
