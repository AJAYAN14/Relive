import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/common/media_format_extensions.dart';
import '../../../core/model/media_item.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/relive_bounce_tap.dart';
import '../../../core/ui/relive_thumbnail.dart';
import '../compress_controller.dart';
import '../model/compress_models.dart';
import 'compress_shared_components.dart';

/// 图片批量压缩选择与结果展示区域。
class ImageCompressionSection extends StatefulWidget {
  /// 创建一个图片压缩区域。
  const ImageCompressionSection({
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
  State<ImageCompressionSection> createState() =>
      _ImageCompressionSectionState();
}

class _ImageCompressionSectionState extends State<ImageCompressionSection> {
  final Map<int, GlobalKey> _itemKeys = <int, GlobalKey>{};
  final Set<int> _dragVisitedIds = <int>{};
  bool _dragSelectMode = true;

  GlobalKey _keyFor(int id) => _itemKeys.putIfAbsent(id, GlobalKey.new);

  int? _hitTestItemId(Offset globalPosition) {
    for (final entry in _itemKeys.entries) {
      final box =
          entry.value.currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize || !box.attached) {
        continue;
      }
      final topLeft = box.localToGlobal(Offset.zero);
      final rect = topLeft & box.size;
      if (rect.contains(globalPosition)) {
        return entry.key;
      }
    }
    return null;
  }

  void _onHorizontalDragStart(DragStartDetails details) {
    _dragVisitedIds.clear();
    final id = _hitTestItemId(details.globalPosition);
    if (id != null) {
      final selectedIds = widget.state.imageSelectedIds;
      _dragSelectMode = !selectedIds.contains(id);
      final next = Set<int>.of(selectedIds);
      if (_dragSelectMode) {
        next.add(id);
      } else {
        next.remove(id);
      }
      widget.controller.setImageSelection(next);
      _dragVisitedIds.add(id);
    }
  }

  void _onHorizontalDragUpdate(DragUpdateDetails details) {
    final id = _hitTestItemId(details.globalPosition);
    if (id != null && !_dragVisitedIds.contains(id)) {
      final next = Set<int>.of(widget.state.imageSelectedIds);
      if (_dragSelectMode) {
        next.add(id);
      } else {
        next.remove(id);
      }
      widget.controller.setImageSelection(next);
      _dragVisitedIds.add(id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;
    final state = widget.state;
    final selectedQuality = widget.controller.selectedImageQuality;

    return Stack(
      children: <Widget>[
        ColoredBox(
          color: colorScheme.surfaceContainerHighest,
          child: Column(
            children: <Widget>[
              Expanded(
                child: GestureDetector(
                  onHorizontalDragStart: _onHorizontalDragStart,
                  onHorizontalDragUpdate: _onHorizontalDragUpdate,
                  onHorizontalDragEnd: (_) => _dragVisitedIds.clear(),
                  onHorizontalDragCancel: () => _dragVisitedIds.clear(),
                  child: CustomScrollView(
                    slivers: <Widget>[
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                        sliver: SliverToBoxAdapter(
                          child: Column(
                            children: <Widget>[
                              CompressionWarningCard(
                                title: l10n.compressImageWarningTitle,
                                message: l10n.compressImageWarningBody,
                              ),
                              const SizedBox(height: 12),
                              _ImageQualityCard(
                                selected: selectedQuality,
                                options: CompressController.qualityOptions,
                                onSelect: (option) {
                                  widget.controller.setImageQualityKey(
                                    option.key,
                                  );
                                },
                              ),
                              const SizedBox(height: 12),
                              _ImageThresholdCard(
                                label: l10n.compressImageThresholdLabel,
                                thresholdMb: state.imageThresholdMb,
                                isHapticsEnabled: widget.isHapticsEnabled,
                                onChanged:
                                    widget.controller.setImageThresholdMb,
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (state.visiblePhotos.isEmpty)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 40),
                            child: Center(
                              child: Text(
                                l10n.compressImageSelectHint,
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: AppColors.reliveGray600,
                                ),
                              ),
                            ),
                          ),
                        )
                      else
                        for (final group in state.imageMonthGroups) ...<Widget>[
                          SliverPadding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            sliver: SliverToBoxAdapter(
                              child: _MonthSelectionHeader(
                                group: group,
                                selectedIds: state.imageSelectedIds,
                                onToggleAll: (allSelected) {
                                  widget.controller.toggleMonthImagesSelection(
                                    group.items
                                        .map((item) => item.id)
                                        .toList(growable: false),
                                    selectAll: !allSelected,
                                  );
                                },
                              ),
                            ),
                          ),
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                            sliver: SliverGrid(
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 5,
                                mainAxisSpacing: 8,
                                crossAxisSpacing: 8,
                              ),
                              delegate: SliverChildBuilderDelegate(
                                (context, index) {
                                  final item = group.items[index];
                                  final isSelected =
                                      state.imageSelectedIds.contains(item.id);
                                  return _ImageGridItem(
                                    key: ValueKey<int>(item.id),
                                    hitBoxKey: _keyFor(item.id),
                                    item: item,
                                    isSelected: isSelected,
                                    loader: () => widget.controller
                                        .loadThumbnail(item,
                                            width: 240, height: 240),
                                    onTap: () => widget.controller
                                        .toggleImageSelection(item.id),
                                  );
                                },
                                childCount: group.items.length,
                              ),
                            ),
                          ),
                        ],
                    ],
                  ),
                ),
              ),
              CompressionFooter(
                isCompressing: state.isImageCompressing,
                progress: state.imageProgress,
                activeName: state.activeImageItem?.displayName,
                errorMessage:
                    state.hasImageError ? l10n.compressImageError : null,
                actionLabel: l10n.compressImageAction,
                compressingLabel: l10n.compressImageCompressing,
                enabled: state.imageSelectedIds.isNotEmpty,
                onCompress: () {
                  if (widget.isHapticsEnabled) {
                    HapticFeedback.mediumImpact();
                  }
                  widget.controller.startImageCompression();
                },
              ),
            ],
          ),
        ),
        if (state.imageResultSummary != null)
          Positioned.fill(
            child: CompressionResultView(
              summary: state.imageResultSummary!,
              title: l10n.compressImageResultTitle,
              savedLabel: l10n.compressImageResultSaved,
              countLabel: l10n.compressImageResultCount,
              beforeLabel: l10n.compressImageBefore,
              afterLabel: l10n.compressImageAfter,
              ratioLabel: l10n.compressImageRatio,
              deleteOriginalLabel: l10n.compressImageDeleteOriginal,
              keepOriginalLabel: l10n.compressImageKeepOriginal,
              cacheKeyPrefix: 'compress_result_img',
              thumbnailLoader: (item) =>
                  widget.controller.loadThumbnail(item, width: 180, height: 180),
              isDeleting: state.isDeleting,
              isHapticsEnabled: widget.isHapticsEnabled,
              onKeepOriginal: widget.controller.dismissImageResultSummary,
              onDeleteOriginal: () => widget.controller.deleteOriginalImages(
                state.imageResultSummary!.items,
              ),
            ),
          ),
      ],
    );
  }
}

class _ImageQualityCard extends StatelessWidget {
  const _ImageQualityCard({
    required this.selected,
    required this.options,
    required this.onSelect,
  });

  final ImageQualityOption selected;
  final List<ImageQualityOption> options;
  final ValueChanged<ImageQualityOption> onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;
    final description = selected.key == 'original'
        ? '${l10n.compressImageOriginalSize} · ${selected.quality}%'
        : '${selected.maxSizePx}px · ${selected.quality}%';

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
            description,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.reliveGray600,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: options.map((option) {
              final label = switch (option.key) {
                'small' => 'S',
                'balanced' => 'M',
                'sharp' => 'L',
                _ => l10n.compressImageOriginalLabel,
              };
              final isSelected = option.key == selected.key;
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

class _ImageThresholdCard extends StatelessWidget {
  const _ImageThresholdCard({
    required this.label,
    required this.thresholdMb,
    required this.isHapticsEnabled,
    required this.onChanged,
  });

  final String label;
  final int thresholdMb;
  final bool isHapticsEnabled;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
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
            label,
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
            min: 3,
            max: 10,
            divisions: 7,
            activeColor: colorScheme.onSurface,
            inactiveColor: AppColors.reliveGray200,
            onChanged: (value) {
              final rounded = value.round().clamp(3, 10);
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
                '3MB',
                style: TextStyle(fontSize: 11, color: AppColors.reliveGray400),
              ),
              Text(
                '10MB',
                style: TextStyle(fontSize: 11, color: AppColors.reliveGray400),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MonthSelectionHeader extends StatelessWidget {
  const _MonthSelectionHeader({
    required this.group,
    required this.selectedIds,
    required this.onToggleAll,
  });

  final ImageMonthGroup group;
  final Set<int> selectedIds;
  final ValueChanged<bool> onToggleAll;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;
    final selectedCount =
        group.items.where((item) => selectedIds.contains(item.id)).length;
    final allSelected =
        group.items.isNotEmpty && selectedCount == group.items.length;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              group.monthKey,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
            ),
          ),
          ChoiceChip(
            label: Text(
              allSelected
                  ? l10n.compressImageSelected
                  : l10n.compressImageSelectAll,
              maxLines: 1,
            ),
            selected: allSelected,
            showCheckmark: false,
            onSelected: (_) => onToggleAll(allSelected),
            selectedColor: colorScheme.onSurface,
            backgroundColor: colorScheme.surfaceContainerHighest,
            labelStyle: TextStyle(
              color:
                  allSelected ? colorScheme.surface : colorScheme.onSurface,
            ),
            side: BorderSide.none,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
          ),
        ],
      ),
    );
  }
}

class _ImageGridItem extends StatelessWidget {
  const _ImageGridItem({
    super.key,
    required this.hitBoxKey,
    required this.item,
    required this.isSelected,
    required this.loader,
    required this.onTap,
  });

  final GlobalKey hitBoxKey;
  final MediaItem item;
  final bool isSelected;
  final Future<Uint8List?> Function() loader;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: hitBoxKey,
      child: ReliveBounceTap(
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              ReliveThumbnail(
                cacheKey: 'compress_img_${item.id}',
                loader: loader,
                cacheWidth: 240,
                cacheHeight: 240,
              ),
              Positioned(
                left: 4,
                bottom: 4,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.reliveBlack.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(
                    item.size.toFormattedFileSize(),
                    maxLines: 1,
                    overflow: TextOverflow.clip,
                    softWrap: false,
                    style: const TextStyle(
                      fontSize: 9,
                      color: AppColors.reliveWhite,
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 4,
                right: 4,
                child: Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isSelected
                        ? AppColors.reliveBlue500
                        : AppColors.reliveWhite.withValues(alpha: 0.85),
                  ),
                  alignment: Alignment.center,
                  child: isSelected
                      ? const Icon(
                          Icons.check,
                          size: 12,
                          color: AppColors.reliveWhite,
                        )
                      : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
