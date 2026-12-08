import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/common/media_format_extensions.dart';
import '../../../core/model/media_item.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/ui/relive_bounce_tap.dart';
import '../../../core/ui/relive_responsive_scaffold.dart';
import '../../../core/ui/relive_slider.dart';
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
    if (widget.state.isImageCompressing) {
      return;
    }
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
    if (widget.state.isImageCompressing) {
      return;
    }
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
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final state = widget.state;
    final selectedQuality = widget.controller.selectedImageQuality;
    final isLocked = state.isImageCompressing;

    return Stack(
      children: <Widget>[
        ColoredBox(
          color: semantic.canvas,
          child: Column(
            children: <Widget>[
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final horizontalInset = math.max(
                      AppSpacing.md,
                      (constraints.maxWidth - AppBreakpoints.contentMaxWidth) /
                          2,
                    );
                    final contentWidth =
                        constraints.maxWidth - horizontalInset * 2;
                    final gridColumns = ReliveLayoutMetrics.adaptiveGridColumns(
                      contentWidth,
                      minTileWidth: 74,
                      minColumns: 3,
                      maxColumns: 7,
                    );

                    return GestureDetector(
                      onHorizontalDragStart:
                          isLocked ? null : _onHorizontalDragStart,
                      onHorizontalDragUpdate:
                          isLocked ? null : _onHorizontalDragUpdate,
                      onHorizontalDragEnd: (_) => _dragVisitedIds.clear(),
                      onHorizontalDragCancel: () => _dragVisitedIds.clear(),
                      child: CustomScrollView(
                        slivers: <Widget>[
                          SliverPadding(
                            padding: EdgeInsets.fromLTRB(
                              horizontalInset,
                              AppSpacing.xs,
                              horizontalInset,
                              AppSpacing.xs,
                            ),
                            sliver: SliverToBoxAdapter(
                              child: Column(
                                children: <Widget>[
                                  CompressionWarningCard(
                                    title: l10n.compressImageWarningTitle,
                                    message: l10n.compressImageWarningBody,
                                  ),
                                  const SizedBox(height: AppSpacing.sm),
                                  if (contentWidth >= 540)
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Expanded(
                                          flex: 6,
                                          child: _ImageQualityCard(
                                            selected: selectedQuality,
                                            options: CompressController
                                                .qualityOptions,
                                            enabled: !isLocked,
                                            onSelect: (option) {
                                              widget.controller
                                                  .setImageQualityKey(
                                                option.key,
                                              );
                                            },
                                          ),
                                        ),
                                        const SizedBox(width: AppSpacing.sm),
                                        Expanded(
                                          flex: 5,
                                          child: _ImageThresholdCard(
                                            label: l10n
                                                .compressImageThresholdLabel,
                                            thresholdMb: state.imageThresholdMb,
                                            isHapticsEnabled:
                                                widget.isHapticsEnabled,
                                            enabled: !isLocked,
                                            onChanged: widget.controller
                                                .setImageThresholdMb,
                                          ),
                                        ),
                                      ],
                                    )
                                  else ...<Widget>[
                                    _ImageQualityCard(
                                      selected: selectedQuality,
                                      options: CompressController.qualityOptions,
                                      enabled: !isLocked,
                                      onSelect: (option) {
                                        widget.controller.setImageQualityKey(
                                          option.key,
                                        );
                                      },
                                    ),
                                    const SizedBox(height: AppSpacing.sm),
                                    _ImageThresholdCard(
                                      label: l10n.compressImageThresholdLabel,
                                      thresholdMb: state.imageThresholdMb,
                                      isHapticsEnabled: widget.isHapticsEnabled,
                                      enabled: !isLocked,
                                      onChanged:
                                          widget.controller.setImageThresholdMb,
                                    ),
                                  ],
                                  if (state.visiblePhotos.isNotEmpty) ...<Widget>[
                                    const SizedBox(height: AppSpacing.sm),
                                    CompressionSortRow(
                                      sortMode: state.imageSortMode,
                                      itemCount: state.visiblePhotos.length,
                                      enabled: !isLocked,
                                      isHapticsEnabled: widget.isHapticsEnabled,
                                      onSelected:
                                          widget.controller.setImageSortMode,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                          if (state.visiblePhotos.isEmpty)
                            SliverPadding(
                              padding: EdgeInsets.symmetric(
                                horizontal: horizontalInset,
                                vertical: AppSpacing.xxl,
                              ),
                              sliver: SliverToBoxAdapter(
                                child: Container(
                                  padding: const EdgeInsets.all(AppSpacing.xl),
                                  decoration: BoxDecoration(
                                    color: semantic.surface,
                                    borderRadius: AppRadius.mdAll,
                                    border: Border.all(
                                      color: semantic.borderSubtle,
                                    ),
                                  ),
                                  child: Column(
                                    children: <Widget>[
                                      Icon(
                                        Icons.photo_library_outlined,
                                        size: 36,
                                        color: semantic.textMuted,
                                      ),
                                      const SizedBox(height: AppSpacing.sm),
                                      Text(
                                        l10n.compressImageSelectHint,
                                        textAlign: TextAlign.center,
                                        style: textTheme.bodyMedium?.copyWith(
                                          color: semantic.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            )
                          else if (state.imageSortMode ==
                              CompressSortMode.bySize)
                            SliverPadding(
                              padding: EdgeInsets.fromLTRB(
                                horizontalInset,
                                AppSpacing.xs,
                                horizontalInset,
                                AppSpacing.sm,
                              ),
                              sliver: SliverGrid(
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: gridColumns,
                                  mainAxisSpacing: AppSpacing.xs,
                                  crossAxisSpacing: AppSpacing.xs,
                                ),
                                delegate: SliverChildBuilderDelegate(
                                  (context, index) {
                                    final item = state.visiblePhotos[index];
                                    final isSelected = state.imageSelectedIds
                                        .contains(item.id);
                                    return _ImageGridItem(
                                      key: ValueKey<int>(item.id),
                                      hitBoxKey: _keyFor(item.id),
                                      item: item,
                                      isSelected: isSelected,
                                      enabled: !isLocked,
                                      loader: () => widget.controller
                                          .loadThumbnail(
                                        item,
                                        width: 240,
                                        height: 240,
                                      ),
                                      onTap: () => widget.controller
                                          .toggleImageSelection(item.id),
                                    );
                                  },
                                  childCount: state.visiblePhotos.length,
                                ),
                              ),
                            )
                          else
                            for (final group in state.imageMonthGroups) ...<Widget>[
                              SliverPadding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: horizontalInset,
                                ),
                                sliver: SliverToBoxAdapter(
                                  child: _MonthSelectionHeader(
                                    group: group,
                                    selectedIds: state.imageSelectedIds,
                                    enabled: !isLocked,
                                    onToggleAll: (allSelected) {
                                      widget.controller
                                          .toggleMonthImagesSelection(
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
                                padding: EdgeInsets.fromLTRB(
                                  horizontalInset,
                                  0,
                                  horizontalInset,
                                  AppSpacing.sm,
                                ),
                                sliver: SliverGrid(
                                  gridDelegate:
                                      SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: gridColumns,
                                    mainAxisSpacing: AppSpacing.xs,
                                    crossAxisSpacing: AppSpacing.xs,
                                  ),
                                  delegate: SliverChildBuilderDelegate(
                                    (context, index) {
                                      final item = group.items[index];
                                      final isSelected = state.imageSelectedIds
                                          .contains(item.id);
                                      return _ImageGridItem(
                                        key: ValueKey<int>(item.id),
                                        hitBoxKey: _keyFor(item.id),
                                        item: item,
                                        isSelected: isSelected,
                                        enabled: !isLocked,
                                        loader: () => widget.controller
                                            .loadThumbnail(
                                          item,
                                          width: 240,
                                          height: 240,
                                        ),
                                        onTap: () => widget.controller
                                            .toggleImageSelection(item.id),
                                      );
                                    },
                                    childCount: group.items.length,
                                  ),
                                ),
                              ),
                            ],
                          const SliverPadding(
                            padding: EdgeInsets.only(bottom: AppSpacing.md),
                          ),
                        ],
                      ),
                    );
                  },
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
    required this.enabled,
    required this.onSelect,
  });

  final ImageQualityOption selected;
  final List<ImageQualityOption> options;
  final bool enabled;
  final ValueChanged<ImageQualityOption> onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final description = selected.key == 'original'
        ? '${l10n.compressImageOriginalSize} · ${selected.quality}%'
        : '${selected.maxSizePx}px · ${selected.quality}%';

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
                  l10n.compressImageTitle,
                  style: textTheme.labelLarge?.copyWith(
                    color: semantic.textPrimary,
                  ),
                ),
              ),
              Text(
                description,
                style: AppTypography.tabular(
                  textTheme.labelMedium?.copyWith(
                    color: semantic.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: 6,
            children: options.map((option) {
              final label = switch (option.key) {
                'small' => 'S · 1280',
                'balanced' => 'M · 1920',
                'sharp' => 'L · 2560',
                _ => l10n.compressImageOriginalLabel,
              };
              final isSelected = option.key == selected.key;
              return ChoiceChip(
                label: Text(label, maxLines: 1),
                selected: isSelected,
                showCheckmark: false,
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                onSelected: enabled ? (_) => onSelect(option) : null,
                selectedColor: semantic.accentSoft,
                backgroundColor: semantic.surfaceMuted,
                labelStyle: AppTypography.tabular(
                  textTheme.labelMedium?.copyWith(
                    color: isSelected
                        ? semantic.onAccentSoft
                        : semantic.textPrimary,
                  ),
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

class _ImageThresholdCard extends StatelessWidget {
  const _ImageThresholdCard({
    required this.label,
    required this.thresholdMb,
    required this.isHapticsEnabled,
    required this.enabled,
    required this.onChanged,
  });

  final String label;
  final int thresholdMb;
  final bool isHapticsEnabled;
  final bool enabled;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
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
                  label,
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
            min: 3,
            max: 10,
            steps: 6,
            enabled: enabled,
            semanticsLabel: label,
            semanticFormatterCallback: (val) => '${val.round()} MB',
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
          const SizedBox(height: 2),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                '3 MB',
                style: AppTypography.tabular(
                  textTheme.labelSmall?.copyWith(
                    color: semantic.textMuted,
                  ),
                ),
              ),
              Text(
                '10 MB',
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

class _MonthSelectionHeader extends StatelessWidget {
  const _MonthSelectionHeader({
    required this.group,
    required this.selectedIds,
    required this.enabled,
    required this.onToggleAll,
  });

  final ImageMonthGroup group;
  final Set<int> selectedIds;
  final bool enabled;
  final ValueChanged<bool> onToggleAll;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final selectedCount =
        group.items.where((item) => selectedIds.contains(item.id)).length;
    final allSelected =
        group.items.isNotEmpty && selectedCount == group.items.length;

    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: AppSpacing.xs,
        horizontal: AppSpacing.xxs,
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              group.monthKey,
              style: AppTypography.tabular(
                textTheme.titleSmall?.copyWith(
                  color: semantic.textPrimary,
                ),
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
            onSelected: enabled ? (_) => onToggleAll(allSelected) : null,
            selectedColor: semantic.accent,
            backgroundColor: semantic.surface,
            labelStyle: textTheme.labelMedium?.copyWith(
              color: allSelected ? semantic.onAccent : semantic.textPrimary,
            ),
            side: BorderSide(
              color: allSelected ? semantic.accent : semantic.borderSubtle,
            ),
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(AppRadius.pill)),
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
    required this.enabled,
    required this.loader,
    required this.onTap,
  });

  final GlobalKey hitBoxKey;
  final MediaItem item;
  final bool isSelected;
  final bool enabled;
  final Future<Uint8List?> Function() loader;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    return Container(
      key: hitBoxKey,
      child: ReliveBounceTap(
        enabled: enabled,
        onTap: onTap,
        semanticsButton: true,
        semanticsSelected: isSelected,
        semanticsLabel:
            '${item.displayName}, ${item.size.toFormattedFileSize()}',
        focusBorderRadius: AppRadius.smAll,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: AppRadius.smAll,
            border: Border.all(
              color: isSelected ? semantic.accent : semantic.borderSubtle,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: ClipRRect(
            borderRadius: const BorderRadius.all(Radius.circular(11)),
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
                      horizontal: 5,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: semantic.scrim.withValues(alpha: 0.72),
                      borderRadius: const BorderRadius.all(Radius.circular(6)),
                    ),
                    child: Text(
                      item.size.toFormattedFileSize(),
                      maxLines: 1,
                      overflow: TextOverflow.clip,
                      softWrap: false,
                      style: AppTypography.tabular(
                        textTheme.labelSmall?.copyWith(
                          fontSize: 10.5,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 4,
                  right: 4,
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isSelected
                          ? semantic.accent
                          : semantic.scrim.withValues(alpha: 0.45),
                      border: Border.all(
                        color: isSelected ? semantic.accent : Colors.white,
                        width: 1.5,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: isSelected
                        ? Icon(
                            Icons.check_rounded,
                            size: 13,
                            color: semantic.onAccent,
                          )
                        : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
