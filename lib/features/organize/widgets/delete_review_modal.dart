import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/common/media_format_extensions.dart';
import '../../../core/model/media_item.dart';
import '../../../core/model/relive_result.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../core/ui/full_screen_image_viewer.dart';
import '../../../core/ui/relive_bounce_tap.dart';
import '../../../core/ui/relive_button.dart';
import '../../../core/ui/relive_responsive_scaffold.dart';
import '../../../core/ui/relive_thumbnail.dart';
import '../organize_controller.dart';

/// 待清理废纸篓二次确认审查全屏浮层。
class DeleteReviewModal extends StatefulWidget {
  /// 创建一个待删除审查浮层。
  const DeleteReviewModal({
    required this.trashItems,
    required this.controller,
    required this.onDismiss,
    required this.onRemoveFromTrash,
    required this.onDeleteConfirmed,
    super.key,
  });

  /// 当前处于待删队列的媒体项列表。
  final List<MediaItem> trashItems;

  /// 整理模块控制器。
  final OrganizeController controller;

  /// 关闭取消审查回调。
  final VoidCallback onDismiss;

  /// 将选中项移出废纸篓队列回调（参数为实际移出的项）。
  final Future<void> Function(List<MediaItem> selectedItems) onRemoveFromTrash;

  /// 确认提交删除后的完成回调（参数为实际提交的项）。
  final Future<void> Function(List<MediaItem> selectedItems) onDeleteConfirmed;

  @override
  State<DeleteReviewModal> createState() => DeleteReviewModalState();
}

/// 待清理废纸篓审查浮层状态（暴露预览关闭接口供系统返回键逐层回收）。
class DeleteReviewModalState extends State<DeleteReviewModal> {
  late final Set<int> _selectedIds;
  bool _isDeleting = false;
  bool _isRemoving = false;
  MediaItem? _previewItem;

  bool get _isBusy => _isDeleting || _isRemoving;

  /// 若当前正在全屏预览待删图片，则关闭预览并返回 true。
  bool dismissPreviewIfOpen() {
    if (_previewItem == null) {
      return false;
    }
    setState(() => _previewItem = null);
    return true;
  }

  @override
  void initState() {
    super.initState();
    _selectedIds = widget.trashItems.map((e) => e.id).toSet();
  }

  @override
  void didUpdateWidget(covariant DeleteReviewModal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trashItems != oldWidget.trashItems) {
      final validIds = widget.trashItems.map((e) => e.id).toSet();
      _selectedIds.removeWhere((id) => !validIds.contains(id));
    }
  }

  Future<Uint8List?> _loadThumb(MediaItem item, {int size = 320}) async {
    final result = await widget.controller.fileOperationService.loadThumbnail(
      item: item,
      width: size,
      height: size,
    );
    return switch (result) {
      ReliveSuccess<Uint8List?>(:final value) => value,
      ReliveFailure<Uint8List?>() => null,
    };
  }

  void _toggleSelectAll() {
    setState(() {
      if (_selectedIds.length == widget.trashItems.length) {
        _selectedIds.clear();
      } else {
        _selectedIds
          ..clear()
          ..addAll(widget.trashItems.map((e) => e.id));
      }
    });
  }

  Future<void> _removeSelectedFromTrash() async {
    if (_isBusy || _selectedIds.isEmpty) {
      return;
    }
    setState(() {
      _isRemoving = true;
    });

    final selectedItems = widget.trashItems
        .where((e) => _selectedIds.contains(e.id))
        .toList(growable: false);
    await widget.onRemoveFromTrash(selectedItems);

    if (mounted) {
      setState(() {
        _isRemoving = false;
      });
    }
  }

  Future<void> _confirmAndDelete() async {
    if (_isBusy || _selectedIds.isEmpty) {
      return;
    }
    final l10n = context.l10n;
    final semantic = context.semanticColors;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.organizeDeleteConfirmTitle),
        content: Text(l10n.organizeDeleteConfirmMessage(_selectedIds.length)),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              l10n.organizeCancel,
              style: TextStyle(color: semantic.textSecondary),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: semantic.danger,
              foregroundColor: Colors.white,
            ),
            child: Text(l10n.organizeDeleteConfirmButton),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) {
      return;
    }

    setState(() {
      _isDeleting = true;
    });

    final selectedItems = widget.trashItems
        .where((e) => _selectedIds.contains(e.id))
        .toList(growable: false);
    await widget.onDeleteConfirmed(selectedItems);

    if (mounted) {
      setState(() {
        _isDeleting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final haptics = widget.controller.isHapticsEnabled;
    final selectedBytes = widget.trashItems
        .where((item) => _selectedIds.contains(item.id))
        .fold<int>(0, (sum, item) => sum + item.size);
    final selectedSizeText = selectedBytes.toFormattedFileSize();
    final isAllSelected = widget.trashItems.isNotEmpty &&
        _selectedIds.length == widget.trashItems.length;

    return Material(
      color: semantic.canvas,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          SafeArea(
            child: Column(
              children: <Widget>[
                ReliveResponsiveContainer(
                  applyHorizontalSafeArea: false,
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.lg,
                    AppSpacing.sm,
                  ),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              l10n.organizeDeleteReviewTitle,
                              style: textTheme.headlineSmall?.copyWith(
                                color: semantic.textPrimary,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xxs),
                            Text(
                              _selectedIds.isEmpty
                                  ? l10n.organizeDeleteReviewSubtitle
                                  : l10n.organizeReleaseSpaceSummary(
                                      selectedSizeText,
                                    ),
                              style: textTheme.bodySmall?.copyWith(
                                color: _selectedIds.isEmpty
                                    ? semantic.textSecondary
                                    : semantic.accent,
                                fontWeight: _selectedIds.isEmpty
                                    ? FontWeight.w400
                                    : FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (widget.trashItems.isNotEmpty)
                        TextButton(
                          onPressed: _isBusy ? null : _toggleSelectAll,
                          child: Text(
                            isAllSelected
                                ? l10n.organizeDeselectAll
                                : l10n.organizeSelectAll,
                            style: TextStyle(color: semantic.accent),
                          ),
                        ),
                      TextButton(
                        onPressed: widget.onDismiss,
                        child: Text(
                          l10n.organizeCancel,
                          style: TextStyle(color: semantic.textSecondary),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: widget.trashItems.isEmpty
                      ? Center(
                          child: Text(
                            l10n.organizeDone,
                            style: textTheme.bodyLarge?.copyWith(
                              color: semantic.textSecondary,
                            ),
                          ),
                        )
                      : ReliveResponsiveContainer(
                          applyHorizontalSafeArea: false,
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                          ),
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              final columns =
                                  ReliveLayoutMetrics.adaptiveGridColumns(
                                constraints.maxWidth,
                                minTileWidth: 108,
                                minColumns: 3,
                                maxColumns: 6,
                              );
                              return GridView.builder(
                                padding: const EdgeInsets.symmetric(
                                  vertical: AppSpacing.md,
                                ),
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: columns,
                                  mainAxisSpacing: AppSpacing.xs,
                                  crossAxisSpacing: AppSpacing.xs,
                                ),
                                itemCount: widget.trashItems.length,
                                itemBuilder: (context, index) {
                                  final item = widget.trashItems[index];
                                  final isSelected =
                                      _selectedIds.contains(item.id);
                                  return _TrashGridTile(
                                    key: ValueKey<int>(item.id),
                                    item: item,
                                    isSelected: isSelected,
                                    haptics: haptics,
                                    loadThumb: () => _loadThumb(item),
                                    onToggle: () {
                                      setState(() {
                                        if (isSelected) {
                                          _selectedIds.remove(item.id);
                                        } else {
                                          _selectedIds.add(item.id);
                                        }
                                      });
                                    },
                                    onPreview: () {
                                      setState(() => _previewItem = item);
                                    },
                                  );
                                },
                              );
                            },
                          ),
                        ),
                ),
                if (widget.trashItems.isNotEmpty)
                  ReliveResponsiveContainer(
                    applyHorizontalSafeArea: false,
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.sm,
                      AppSpacing.lg,
                      AppSpacing.md,
                    ),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: ReliveButton(
                            backgroundColor: semantic.surfaceElevated,
                            foregroundColor: semantic.textPrimary,
                            borderColor: semantic.borderSubtle,
                            expandWidth: true,
                            enabled: _selectedIds.isNotEmpty && !_isBusy,
                            onTap: _removeSelectedFromTrash,
                            child: _isRemoving
                                ? SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: semantic.textPrimary,
                                    ),
                                  )
                                : Text(
                                    l10n.organizeRemoveCount(
                                      _selectedIds.length,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: ReliveButton(
                            backgroundColor: semantic.danger,
                            foregroundColor: Colors.white,
                            expandWidth: true,
                            enabled: _selectedIds.isNotEmpty && !_isBusy,
                            onTap: _confirmAndDelete,
                            child: _isDeleting
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    _selectedIds.isEmpty
                                        ? l10n.organizeDeleteCount(0)
                                        : l10n.organizeDeleteCountWithSize(
                                            _selectedIds.length,
                                            selectedSizeText,
                                          ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          if (_previewItem != null)
            FullScreenImageViewer(
              closeTooltip: l10n.organizeActionClose,
              onDismiss: () => setState(() => _previewItem = null),
              child: ReliveThumbnail(
                cacheKey: 'trash_preview_${_previewItem!.id}',
                cacheWidth: 1440,
                cacheHeight: 2200,
                fit: BoxFit.contain,
                loader: () => _loadThumb(_previewItem!, size: 1440),
              ),
            ),
        ],
      ),
    );
  }
}

class _TrashGridTile extends StatelessWidget {
  const _TrashGridTile({
    required this.item,
    required this.isSelected,
    required this.haptics,
    required this.loadThumb,
    required this.onToggle,
    required this.onPreview,
    super.key,
  });

  final MediaItem item;
  final bool isSelected;
  final bool haptics;
  final Future<Uint8List?> Function() loadThumb;
  final VoidCallback onToggle;
  final VoidCallback onPreview;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    return ReliveBounceTap(
      hapticsEnabled: haptics,
      semanticsButton: true,
      semanticsSelected: isSelected,
      semanticsLabel: item.displayName,
      focusBorderRadius: AppRadius.smAll,
      onTap: onToggle,
      child: ClipRRect(
        borderRadius: AppRadius.smAll,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            ReliveThumbnail(
              cacheKey: 'trash_${item.id}',
              cacheWidth: 320,
              cacheHeight: 320,
              loader: loadThumb,
            ),
            if (!isSelected)
              ColoredBox(
                color: semantic.canvas.withValues(alpha: 0.55),
              ),
            PositionedDirectional(
              top: 6,
              end: 6,
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: isSelected
                      ? semantic.danger
                      : semantic.scrim,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                child: isSelected
                    ? const Icon(
                        Icons.check_rounded,
                        size: 16,
                        color: Colors.white,
                      )
                    : null,
              ),
            ),
            PositionedDirectional(
              bottom: 4,
              end: 4,
              child: Semantics(
                button: true,
                label: item.displayName,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onPreview,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: semantic.scrim,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.fullscreen_rounded,
                      size: 16,
                      color: Colors.white,
                    ),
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
