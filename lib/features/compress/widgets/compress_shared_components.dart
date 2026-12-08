import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/common/media_format_extensions.dart';
import '../../../core/model/media_item.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/ui/relive_bounce_tap.dart';
import '../../../core/ui/relive_button.dart';
import '../../../core/ui/relive_confetti.dart';
import '../../../core/ui/relive_responsive_scaffold.dart';
import '../../../core/ui/relive_thumbnail.dart';
import '../model/compress_models.dart';

/// 压缩列表排序方式切换栏（按时间 / 按体积）。
class CompressionSortRow extends StatelessWidget {
  /// 创建一个排序切换栏。
  const CompressionSortRow({
    required this.sortMode,
    required this.itemCount,
    required this.enabled,
    required this.onSelected,
    super.key,
    this.isHapticsEnabled = true,
  });

  /// 当前排序模式。
  final CompressSortMode sortMode;

  /// 当前列表条目总数。
  final int itemCount;

  /// 是否允许切换排序。
  final bool enabled;

  /// 排序变更回调。
  final ValueChanged<CompressSortMode> onSelected;

  /// 是否允许触觉反馈。
  final bool isHapticsEnabled;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final options = <(CompressSortMode, String)>[
      (CompressSortMode.byDate, l10n.compressSortByDate),
      (CompressSortMode.bySize, l10n.compressSortBySize),
    ];

    return Row(
      children: <Widget>[
        Text(
          '$itemCount',
          style: AppTypography.tabular(
            textTheme.titleSmall?.copyWith(
              color: semantic.textSecondary,
            ),
          ),
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: semantic.surface,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(color: semantic.borderSubtle),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: options.map((entry) {
              final isSelected = sortMode == entry.$1;
              return ReliveBounceTap(
                enabled: enabled,
                hapticsEnabled: isHapticsEnabled,
                semanticsButton: true,
                semanticsSelected: isSelected,
                semanticsLabel: entry.$2,
                focusBorderRadius: const BorderRadius.all(
                  Radius.circular(AppRadius.pill),
                ),
                onTap: () => onSelected(entry.$1),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? semantic.accent
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    entry.$2,
                    style: textTheme.labelMedium?.copyWith(
                      color: isSelected
                          ? semantic.onAccent
                          : semantic.textSecondary,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
              );
            }).toList(growable: false),
          ),
        ),
      ],
    );
  }
}

/// 压缩清晰度提示卡片。
class CompressionWarningCard extends StatelessWidget {
  /// 创建一个压缩提示卡片。
  const CompressionWarningCard({
    required this.title,
    required this.message,
    super.key,
  });

  /// 提示标题。
  final String title;

  /// 提示说明正文。
  final String message;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: semantic.warningSoft,
        borderRadius: AppRadius.mdAll,
        border: Border.all(
          color: semantic.warning.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(
              Icons.tips_and_updates_outlined,
              size: 18,
              color: semantic.onWarningSoft,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: textTheme.labelLarge?.copyWith(
                    color: semantic.onWarningSoft,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: textTheme.bodySmall?.copyWith(
                    color: semantic.textSecondary,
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
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final clampedProgress = progress.clamp(0.0, 1.0);
    final isActionActive = enabled && !isCompressing;
    final switchDuration = AppMotion.resolveDuration(context, AppMotion.fast);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: semantic.surfaceElevated,
        border: Border(top: BorderSide(color: semantic.borderSubtle)),
      ),
      child: ReliveResponsiveContainer(
        maxWidth: AppBreakpoints.contentMaxWidth,
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            AnimatedSwitcher(
              duration: switchDuration,
              child: isCompressing
                  ? Padding(
                      key: const ValueKey<String>('compress_progress'),
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: Semantics(
                        liveRegion: true,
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
                                    style: textTheme.bodySmall?.copyWith(
                                      color: semantic.textSecondary,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                Text(
                                  '${(clampedProgress * 100).toInt()}%',
                                  style: AppTypography.tabular(
                                    textTheme.labelMedium?.copyWith(
                                      color: semantic.accent,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            ClipRRect(
                              borderRadius: const BorderRadius.all(
                                Radius.circular(AppRadius.pill),
                              ),
                              child: LinearProgressIndicator(
                                value: clampedProgress,
                                minHeight: 6,
                                color: semantic.accent,
                                backgroundColor: semantic.surfaceMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            if (errorMessage != null)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    errorMessage!,
                    style: textTheme.bodySmall?.copyWith(
                      color: semantic.danger,
                    ),
                  ),
                ),
              ),
            ReliveButton(
              isPrimary: true,
              expandWidth: true,
              height: 48,
              enabled: isActionActive,
              onTap: onCompress,
              child: Text(
                isCompressing ? compressingLabel : actionLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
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

  /// 点击确认删除原文件回调。
  final VoidCallback onDeleteOriginal;

  Future<void> _confirmAndDeleteOriginals(BuildContext context) async {
    final l10n = context.l10n;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final count = summary.items.length;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: semantic.surfaceElevated,
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
          title: Row(
            children: <Widget>[
              Icon(
                Icons.warning_amber_rounded,
                color: semantic.danger,
                size: 22,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  deleteOriginalLabel,
                  style: textTheme.titleMedium?.copyWith(
                    color: semantic.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            l10n.cleanConfirmDeleteMsg(count),
            style: textTheme.bodyMedium?.copyWith(
              color: semantic.textSecondary,
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(
                l10n.cleanCancel,
                style: TextStyle(color: semantic.textSecondary),
              ),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: semantic.danger,
                foregroundColor: semantic.onAccent,
              ),
              child: Text(l10n.cleanConfirm),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      onDeleteOriginal();
    }
  }

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    return ColoredBox(
      color: semantic.canvas,
      child: Stack(
        children: <Widget>[
          ReliveResponsiveContainer(
            maxWidth: AppBreakpoints.contentMaxWidth,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.md,
            ),
            child: Column(
              children: <Widget>[
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: semantic.successSoft,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.check_rounded,
                    size: 28,
                    color: semantic.success,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  title,
                  style: textTheme.titleLarge?.copyWith(
                    color: semantic.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: semantic.surface,
                    borderRadius: AppRadius.mdAll,
                    border: Border.all(color: semantic.borderSubtle),
                  ),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              savedLabel,
                              style: textTheme.labelMedium?.copyWith(
                                color: semantic.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              summary.savedBytes.toFormattedFileSize(),
                              style: AppTypography.tabular(
                                textTheme.titleLarge?.copyWith(
                                  color: semantic.success,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: semantic.surfaceMuted,
                          borderRadius: AppRadius.smAll,
                        ),
                        child: Text(
                          '$countLabel ${summary.items.length}',
                          style: AppTypography.tabular(
                            textTheme.labelMedium?.copyWith(
                              color: semantic.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                    itemCount: summary.items.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: AppSpacing.xs),
                    itemBuilder: (context, index) {
                      final entry = summary.items[index];
                      final ratio = entry.originalSize > 0
                          ? ((entry.outputSize / entry.originalSize) * 100)
                              .toInt()
                          : 0;
                      return Container(
                        key: ValueKey<int>(entry.id),
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        decoration: BoxDecoration(
                          color: semantic.surface,
                          borderRadius: AppRadius.smAll,
                          border: Border.all(color: semantic.borderSubtle),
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
                                borderRadius: const BorderRadius.all(
                                  Radius.circular(10),
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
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
                                    style: textTheme.labelLarge?.copyWith(
                                      color: semantic.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '$beforeLabel ${entry.originalSize.toFormattedFileSize()} → $afterLabel ${entry.outputSize.toFormattedFileSize()}',
                                    style: AppTypography.tabular(
                                      textTheme.bodySmall?.copyWith(
                                        color: semantic.textSecondary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '$ratioLabel $ratio%',
                                    style: AppTypography.tabular(
                                      textTheme.labelSmall?.copyWith(
                                        color: semantic.textMuted,
                                      ),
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
                const SizedBox(height: AppSpacing.sm),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Column(
                    children: <Widget>[
                      ReliveButton(
                        expandWidth: true,
                        enabled: !isDeleting,
                        backgroundColor: semantic.danger,
                        foregroundColor: semantic.onAccent,
                        onTap: () => _confirmAndDeleteOriginals(context),
                        child: isDeleting
                            ? SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: semantic.onAccent,
                                ),
                              )
                            : Text(deleteOriginalLabel),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      ReliveButton(
                        expandWidth: true,
                        enabled: !isDeleting,
                        onTap: onKeepOriginal,
                        child: Text(keepOriginalLabel),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: ReliveConfetti(hapticsEnabled: isHapticsEnabled),
            ),
          ),
        ],
      ),
    );
  }
}
