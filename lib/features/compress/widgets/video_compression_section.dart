import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/common/media_format_extensions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/relive_thumbnail.dart';
import '../compress_controller.dart';
import '../model/compress_models.dart';
import 'compress_shared_components.dart';

/// 视频批量压缩选择与结果展示区域。
class VideoCompressionSection extends StatelessWidget {
  /// 创建一个视频压缩区域。
  const VideoCompressionSection({
    required this.controller,
    required this.state,
    super.key,
    this.isHapticsEnabled = true,
  });

  /// 压缩模块控制器。
  final CompressController controller;

  /// 当前压缩状态快照。
  final CompressState state;

  /// 全局触觉反馈开关。
  final bool isHapticsEnabled;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;
    final videos = state.visibleVideos;

    return Stack(
      children: <Widget>[
        ColoredBox(
          color: colorScheme.surfaceContainerHighest,
          child: Column(
            children: <Widget>[
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  children: <Widget>[
                    CompressionWarningCard(
                      title: l10n.compressVideoWarningTitle,
                      message: l10n.compressVideoWarningBody,
                    ),
                    const SizedBox(height: 12),
                    _VideoTargetCard(
                      options: CompressController.bitrateOptions,
                      selectedKey: state.videoBitrateKey,
                      onSelect: (option) {
                        controller.setVideoBitrateKey(option.key);
                      },
                    ),
                    const SizedBox(height: 12),
                    _VideoThresholdCard(
                      thresholdMb: state.videoThresholdMb,
                      isHapticsEnabled: isHapticsEnabled,
                      onChanged: controller.setVideoThresholdMb,
                    ),
                    const SizedBox(height: 12),
                    if (videos.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 40),
                        child: Center(
                          child: Text(
                            l10n.compressVideoSelectHint,
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.reliveGray600,
                            ),
                          ),
                        ),
                      )
                    else
                      for (final entry in videos) ...<Widget>[
                        _VideoListItem(
                          key: ValueKey<int>(entry.item.id),
                          entry: entry,
                          isSelected:
                              state.videoSelectedIds.contains(entry.item.id),
                          controller: controller,
                          onTap: () =>
                              controller.toggleVideoSelection(entry.item.id),
                        ),
                        const SizedBox(height: 12),
                      ],
                  ],
                ),
              ),
              CompressionFooter(
                isCompressing: state.isVideoCompressing,
                progress: state.videoProgress,
                activeName: state.activeVideoItem?.displayName,
                errorMessage:
                    state.hasVideoError ? l10n.compressVideoError : null,
                actionLabel: l10n.compressVideoAction,
                compressingLabel: l10n.compressVideoCompressing,
                enabled: state.videoSelectedIds.isNotEmpty,
                onCompress: () {
                  if (isHapticsEnabled) {
                    HapticFeedback.mediumImpact();
                  }
                  controller.startVideoCompression();
                },
              ),
            ],
          ),
        ),
        if (state.videoResultSummary != null)
          Positioned.fill(
            child: CompressionResultView(
              summary: state.videoResultSummary!,
              title: l10n.compressVideoResultTitle,
              savedLabel: l10n.compressVideoResultSaved,
              countLabel: l10n.compressVideoResultCount,
              beforeLabel: l10n.compressVideoBefore,
              afterLabel: l10n.compressVideoAfter,
              ratioLabel: l10n.compressVideoRatio,
              deleteOriginalLabel: l10n.compressVideoDeleteOriginal,
              keepOriginalLabel: l10n.compressVideoKeepOriginal,
              cacheKeyPrefix: 'compress_result_vid',
              thumbnailLoader: (item) =>
                  controller.loadThumbnail(item, width: 180, height: 180),
              isDeleting: state.isDeleting,
              isHapticsEnabled: isHapticsEnabled,
              onKeepOriginal: controller.dismissVideoResultSummary,
              onDeleteOriginal: () => controller.deleteOriginalVideos(
                state.videoResultSummary!.items,
              ),
            ),
          ),
      ],
    );
  }
}

class _VideoTargetCard extends StatelessWidget {
  const _VideoTargetCard({
    required this.options,
    required this.selectedKey,
    required this.onSelect,
  });

  final List<BitrateOption> options;
  final String selectedKey;
  final ValueChanged<BitrateOption> onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            l10n.compressVideoTargetLabel,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: options.map((option) {
              final label = switch (option.key) {
                'low' => l10n.compressVideoBitrateLow,
                'high' => l10n.compressVideoBitrateHigh,
                _ => l10n.compressVideoBitrateBalanced,
              };
              final isSelected = option.key == selectedKey;
              return ChoiceChip(
                label: Text(label, maxLines: 1),
                selected: isSelected,
                showCheckmark: false,
                onSelected: (_) => onSelect(option),
                selectedColor: colorScheme.onSurface,
                backgroundColor: colorScheme.surfaceContainerHighest,
                labelStyle: TextStyle(
                  color: isSelected
                      ? colorScheme.surface
                      : colorScheme.onSurface,
                ),
                side: BorderSide.none,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _VideoThresholdCard extends StatelessWidget {
  const _VideoThresholdCard({
    required this.thresholdMb,
    required this.isHapticsEnabled,
    required this.onChanged,
  });

  final int thresholdMb;
  final bool isHapticsEnabled;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;
    final minBytes = thresholdMb * 1024 * 1024;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            l10n.compressVideoThresholdLabel,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '≥ ${minBytes.toFormattedFileSize()}',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.reliveGray600,
            ),
          ),
          const SizedBox(height: 8),
          Slider(
            value: thresholdMb.toDouble(),
            min: 10,
            max: 200,
            divisions: 19,
            activeColor: colorScheme.onSurface,
            inactiveColor: AppColors.reliveGray200,
            onChanged: (value) {
              final rounded = ((value / 10).round() * 10).clamp(10, 200);
              if (rounded != thresholdMb) {
                if (isHapticsEnabled) {
                  HapticFeedback.mediumImpact();
                }
                onChanged(rounded);
              }
            },
          ),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                '10MB',
                style: TextStyle(fontSize: 11, color: AppColors.reliveGray400),
              ),
              Text(
                '200MB',
                style: TextStyle(fontSize: 11, color: AppColors.reliveGray400),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _VideoListItem extends StatelessWidget {
  const _VideoListItem({
    super.key,
    required this.entry,
    required this.isSelected,
    required this.controller,
    required this.onTap,
  });

  final VisibleVideoEntry entry;
  final bool isSelected;
  final CompressController controller;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;
    final item = entry.item;
    final estimateText = entry.estimatedSize != null
        ? ' · ${l10n.compressVideoEstimate} ~${entry.estimatedSize!.toFormattedFileSize()}'
        : '';

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Material(
        color: colorScheme.surface,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: <Widget>[
                SizedBox(
                  width: 64,
                  height: 64,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Stack(
                      fit: StackFit.expand,
                      children: <Widget>[
                        ReliveThumbnail(
                          cacheKey: 'compress_vid_${item.id}',
                          loader: () => controller.loadThumbnail(
                            item,
                            width: 192,
                            height: 192,
                          ),
                          cacheWidth: 192,
                          cacheHeight: 192,
                        ),
                        ColoredBox(
                          color: AppColors.reliveBlack.withValues(alpha: 0.2),
                          child: const Center(
                            child: Icon(
                              Icons.play_circle_outline,
                              size: 24,
                              color: AppColors.reliveWhite,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        item.displayName.isEmpty
                            ? '#${item.id}'
                            : item.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${item.size.toFormattedFileSize()}$estimateText',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.reliveGray600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isSelected
                        ? AppColors.reliveBlue500
                        : AppColors.reliveGray200,
                  ),
                  alignment: Alignment.center,
                  child: isSelected
                      ? const Icon(
                          Icons.check,
                          size: 16,
                          color: AppColors.reliveWhite,
                        )
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
