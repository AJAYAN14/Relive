import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/common/media_format_extensions.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/ui/relive_responsive_scaffold.dart';
import '../../../core/ui/relive_slider.dart';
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
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final videos = state.visibleVideos;
    final isLocked = state.isVideoCompressing;

    return Stack(
      children: <Widget>[
        ColoredBox(
          color: semantic.canvas,
          child: Column(
            children: <Widget>[
              Expanded(
                child: SingleChildScrollView(
                  child: ReliveResponsiveContainer(
                    maxWidth: AppBreakpoints.contentMaxWidth,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.xs,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        CompressionWarningCard(
                          title: l10n.compressVideoWarningTitle,
                          message: l10n.compressVideoWarningBody,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        if (context.isWideLayout)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Expanded(
                                child: _VideoTargetCard(
                                  options: CompressController.bitrateOptions,
                                  selectedKey: state.videoBitrateKey,
                                  enabled: !isLocked,
                                  onSelect: (option) {
                                    controller.setVideoBitrateKey(option.key);
                                  },
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: _VideoThresholdCard(
                                  thresholdMb: state.videoThresholdMb,
                                  isHapticsEnabled: isHapticsEnabled,
                                  enabled: !isLocked,
                                  onChanged: controller.setVideoThresholdMb,
                                ),
                              ),
                            ],
                          )
                        else ...<Widget>[
                          _VideoTargetCard(
                            options: CompressController.bitrateOptions,
                            selectedKey: state.videoBitrateKey,
                            enabled: !isLocked,
                            onSelect: (option) {
                              controller.setVideoBitrateKey(option.key);
                            },
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          _VideoThresholdCard(
                            thresholdMb: state.videoThresholdMb,
                            isHapticsEnabled: isHapticsEnabled,
                            enabled: !isLocked,
                            onChanged: controller.setVideoThresholdMb,
                          ),
                        ],
                        const SizedBox(height: AppSpacing.sm),
                        if (videos.isNotEmpty) ...<Widget>[
                          CompressionSortRow(
                            sortMode: state.videoSortMode,
                            itemCount: videos.length,
                            enabled: !isLocked,
                            isHapticsEnabled: isHapticsEnabled,
                            onSelected: controller.setVideoSortMode,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                        ],
                        if (videos.isEmpty)
                          Container(
                            padding: const EdgeInsets.all(AppSpacing.xl),
                            decoration: BoxDecoration(
                              color: semantic.surface,
                              borderRadius: AppRadius.mdAll,
                              border: Border.all(color: semantic.borderSubtle),
                            ),
                            child: Column(
                              children: <Widget>[
                                Icon(
                                  Icons.videocam_outlined,
                                  size: 36,
                                  color: semantic.textMuted,
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Text(
                                  l10n.compressVideoSelectHint,
                                  textAlign: TextAlign.center,
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: semantic.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          for (final entry in videos) ...<Widget>[
                            _VideoListItem(
                              key: ValueKey<int>(entry.item.id),
                              entry: entry,
                              isSelected: state.videoSelectedIds
                                  .contains(entry.item.id),
                              enabled: !isLocked,
                              controller: controller,
                              onTap: () =>
                                  controller.toggleVideoSelection(entry.item.id),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                          ],
                      ],
                    ),
                  ),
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
    required this.enabled,
    required this.onSelect,
  });

  final List<BitrateOption> options;
  final String selectedKey;
  final bool enabled;
  final ValueChanged<BitrateOption> onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: semantic.surface,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: semantic.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            l10n.compressVideoTargetLabel,
            style: textTheme.labelLarge?.copyWith(
              color: semantic.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: 6,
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
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                onSelected: enabled ? (_) => onSelect(option) : null,
                selectedColor: semantic.accentSoft,
                backgroundColor: semantic.surfaceMuted,
                labelStyle: textTheme.labelMedium?.copyWith(
                  color: isSelected
                      ? semantic.onAccentSoft
                      : semantic.textPrimary,
                ),
                side: BorderSide(
                  color: isSelected ? semantic.accent : semantic.borderSubtle,
                ),
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(
                    Radius.circular(AppRadius.pill),
                  ),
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
    required this.enabled,
    required this.onChanged,
  });

  final int thresholdMb;
  final bool isHapticsEnabled;
  final bool enabled;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final minBytes = thresholdMb * 1024 * 1024;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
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
              Expanded(
                child: Text(
                  l10n.compressVideoThresholdLabel,
                  style: textTheme.labelLarge?.copyWith(
                    color: semantic.textPrimary,
                  ),
                ),
              ),
              Text(
                '≥ ${minBytes.toFormattedFileSize()}',
                style: AppTypography.tabular(
                  textTheme.labelMedium?.copyWith(
                    color: semantic.accent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          ReliveSlider(
            value: thresholdMb.toDouble(),
            min: 10,
            max: 200,
            steps: 18,
            enabled: enabled,
            semanticsLabel: l10n.compressVideoThresholdLabel,
            semanticFormatterCallback: (val) => '${val.round()} MB',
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
          const SizedBox(height: 2),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                '10 MB',
                style: AppTypography.tabular(
                  textTheme.labelSmall?.copyWith(
                    color: semantic.textMuted,
                  ),
                ),
              ),
              Text(
                '200 MB',
                style: AppTypography.tabular(
                  textTheme.labelSmall?.copyWith(
                    color: semantic.textMuted,
                  ),
                ),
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
    required this.enabled,
    required this.controller,
    required this.onTap,
  });

  final VisibleVideoEntry entry;
  final bool isSelected;
  final bool enabled;
  final CompressController controller;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final item = entry.item;
    final estimateText = entry.estimatedSize != null
        ? ' · ${l10n.compressVideoEstimate} ~${entry.estimatedSize!.toFormattedFileSize()}'
        : '';

    return Semantics(
      button: true,
      selected: isSelected,
      enabled: enabled,
      label: '${item.displayName}, ${item.size.toFormattedFileSize()}',
      child: Material(
        color: semantic.surface,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.mdAll,
          side: BorderSide(
            color: isSelected ? semantic.accent : semantic.borderSubtle,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Row(
              children: <Widget>[
                SizedBox(
                  width: 64,
                  height: 64,
                  child: ClipRRect(
                    borderRadius: AppRadius.smAll,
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
                          color: semantic.scrim.withValues(alpha: 0.35),
                          child: const Center(
                            child: Icon(
                              Icons.play_circle_outline_rounded,
                              size: 24,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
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
                        style: textTheme.labelLarge?.copyWith(
                          color: semantic.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${item.size.toFormattedFileSize()}$estimateText',
                        style: AppTypography.tabular(
                          textTheme.bodySmall?.copyWith(
                            color: semantic.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isSelected ? semantic.accent : semantic.surfaceMuted,
                    border: Border.all(
                      color:
                          isSelected ? semantic.accent : semantic.borderSubtle,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: isSelected
                      ? Icon(
                          Icons.check_rounded,
                          size: 16,
                          color: semantic.onAccent,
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
