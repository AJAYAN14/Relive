import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/model/media_item.dart';
import '../../../core/model/relive_result.dart';
import '../../../core/model/swipe_direction.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/full_screen_image_viewer.dart';
import '../../../core/ui/relive_bounce_tap.dart';
import '../../../core/ui/relive_slide_text.dart';
import '../../../core/ui/relive_thumbnail.dart';
import 'model/organize_models.dart';
import 'organize_controller.dart';
import 'widgets/deep_organize_modal.dart';
import 'widgets/delete_review_modal.dart';
import 'widgets/filter_sheet.dart';
import 'widgets/folder_drop_row.dart';
import 'widgets/monthly_view.dart';
import 'widgets/organize_card_stack.dart';
import 'widgets/organize_empty_state.dart';

/// 滑卡相册整理主页面。
class OrganizeScreen extends StatefulWidget {
  /// 创建一个整理主页面。
  const OrganizeScreen({
    required this.controller,
    required this.onOpenLikes,
    required this.onOpenClean,
    required this.onOpenCompress,
    super.key,
  });

  /// 整理模块控制器。
  final OrganizeController controller;

  /// 点击跳转喜欢列表回调。
  final VoidCallback onOpenLikes;

  /// 从深度整理跳转清理模块（0: 相似，1: 低质）回调。
  final ValueChanged<int> onOpenClean;

  /// 从深度整理跳转压缩模块（0: 图片，1: 视频）回调。
  final ValueChanged<int> onOpenCompress;

  @override
  State<OrganizeScreen> createState() => _OrganizeScreenState();
}

class _OrganizeScreenState extends State<OrganizeScreen> {
  Offset _dragOffset = Offset.zero;
  Map<String, Rect> _dropFolderRects = const <String, Rect>{};
  String? _activeDropTargetId;
  MediaItem? _fullScreenItem;

  @override
  void initState() {
    super.initState();
    final repo = widget.controller.mediaRepository;
    if (repo.items.isEmpty && !repo.isLoading) {
      repo.refresh();
    }
  }

  bool get _showDropRow => _dragOffset.dy > 36;

  String? _hitTestFolder(Offset globalPos) {
    for (final entry in _dropFolderRects.entries) {
      if (entry.value.inflate(14).contains(globalPos)) {
        return entry.key;
      }
    }
    return null;
  }

  Future<bool> _handleCardGlobalDragEnd(
    MediaItem item,
    Offset globalPos,
  ) async {
    final targetId = _hitTestFolder(globalPos) ?? _activeDropTargetId;
    setState(() {
      _dragOffset = Offset.zero;
      _activeDropTargetId = null;
    });
    if (targetId == null) {
      return false;
    }

    if (targetId == 'new_folder') {
      final created = await _promptNewFolderAndMove(item);
      return created;
    }

    final ok = await widget.controller.moveToFolder(item, targetId);
    if (ok && mounted) {
      final l10n = context.l10n;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.organizeMoveTo(targetId))),
      );
    }
    return ok;
  }

  Future<bool> _promptNewFolderAndMove(MediaItem item) async {
    final l10n = context.l10n;
    final textController = TextEditingController();
    final folderName = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.reliveWhite,
        title: Text(
          l10n.organizeNewFolder,
          style: const TextStyle(color: AppColors.reliveBlack),
        ),
        content: TextField(
          controller: textController,
          autofocus: true,
          decoration: InputDecoration(
            hintText: l10n.organizeFolderNameHint,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(
              l10n.organizeCancel,
              style: const TextStyle(color: AppColors.reliveGray500),
            ),
          ),
          TextButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(textController.text.trim()),
            child: Text(
              l10n.organizeCreate,
              style: const TextStyle(
                color: AppColors.relivePrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
    textController.dispose();

    if (folderName == null || folderName.isEmpty || !mounted) {
      return false;
    }

    final ok = await widget.controller.moveToFolder(
      item,
      folderName,
      isNewFolder: true,
    );
    if (ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.organizeMoveTo(folderName))),
      );
    }
    return ok;
  }

  Future<Uint8List?> _loadFullImage(MediaItem item) async {
    final result = await widget.controller.fileOperationService.loadThumbnail(
      item: item,
      width: 1440,
      height: 2200,
    );
    return switch (result) {
      ReliveSuccess<Uint8List?>(:final value) => value,
      ReliveFailure<Uint8List?>() => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;
    final topPadding = MediaQuery.paddingOf(context).top;

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final state = widget.controller.state;
        final haptics = widget.controller.isHapticsEnabled;

        return Stack(
          fit: StackFit.expand,
          children: <Widget>[
            Scaffold(
              backgroundColor: colorScheme.surfaceContainerHighest,
              body: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  EdgeGlowEffects(
                    offset: _dragOffset,
                    isUndoAnimating: state.undoAnimationTarget != null,
                  ),
                  if (state.isLoading && state.allMedia.isEmpty)
                    const Center(child: CircularProgressIndicator())
                  else if (state.queue.isEmpty)
                    OrganizeEmptyState(
                      filterFolder: state.filterFolder,
                      filterType: state.filterType,
                      filterMonth: state.filterMonth,
                      remainingCount: state.remainingCount,
                      isFullAlbumDone: state.isFullAlbumDone,
                      hapticsEnabled: haptics,
                      onCelebrate: () => widget.controller.soundEffectPlayer.playLike(),
                      onRestart: () =>
                          widget.controller.loadNewBatch(incrementToken: true),
                      onReleaseKept: widget.controller.releaseKeptMedia,
                      onViewLikes: widget.onOpenLikes,
                      onChangeFilter: () =>
                          widget.controller.openOverlay(OrganizeOverlay.filter),
                    )
                  else
                    OrganizeCardStack(
                      items: state.queue,
                      controller: widget.controller,
                      undoAnimationTarget: state.undoAnimationTarget,
                      animationToken: state.batchAnimationToken,
                      onDragOffsetChange: (offset, globalPos) {
                        final hitId = offset.dy > 36
                            ? _hitTestFolder(globalPos)
                            : null;
                        if (offset != _dragOffset ||
                            hitId != _activeDropTargetId) {
                          setState(() {
                            _dragOffset = offset;
                            _activeDropTargetId = hitId;
                          });
                        }
                      },
                      onGlobalDragEnd: _handleCardGlobalDragEnd,
                      onSwipeLeft: (item) =>
                          widget.controller.handleSwipe(item, SwipeDirection.left),
                      onSwipeRight: (item) => widget.controller
                          .handleSwipe(item, SwipeDirection.right),
                      onSwipeUp: (item) =>
                          widget.controller.handleSwipe(item, SwipeDirection.up),
                      onDetail: (item) {
                        setState(() {
                          _fullScreenItem = item;
                        });
                      },
                      onLongClick: (item) {
                        setState(() {
                          _fullScreenItem = item;
                        });
                      },
                      onClearUndoAnimation:
                          widget.controller.clearUndoAnimation,
                    ),

                  Positioned(
                    top: topPadding + 10,
                    left: 16,
                    right: 16,
                    child: _OrganizeTopBar(
                      state: state,
                      hapticsEnabled: haptics,
                      onFilterTap: () =>
                          widget.controller.openOverlay(OrganizeOverlay.filter),
                      onMonthlyTap: () => widget.controller
                          .openOverlay(OrganizeOverlay.monthlyList),
                      onDeepOrganizeTap: () => widget.controller
                          .openOverlay(OrganizeOverlay.deepOrganize),
                      onTrashTap: () => widget.controller
                          .openOverlay(OrganizeOverlay.deleteReview),
                    ),
                  ),

                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 106,
                    child: Row(
                      children: <Widget>[
                        if (state.comboCount > 1)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.relivePrimary,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              l10n.organizeComboCount(state.comboCount),
                              style: const TextStyle(
                                color: AppColors.reliveWhite,
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        const Spacer(),
                        if (state.undoStack.isNotEmpty)
                          ReliveBounceTap(
                            hapticsEnabled: haptics,
                            onTap: widget.controller.handleUndo,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.reliveWhite
                                    .withValues(alpha: 0.92),
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: AppColors.reliveBlack
                                      .withValues(alpha: 0.1),
                                ),
                                boxShadow: <BoxShadow>[
                                  BoxShadow(
                                    color: AppColors.reliveBlack
                                        .withValues(alpha: 0.08),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Icon(
                                    Icons.replay_rounded,
                                    size: 16,
                                    color: AppColors.reliveBlack
                                        .withValues(alpha: 0.7),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    l10n.organizeUndo,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.reliveBlack
                                          .withValues(alpha: 0.7),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),

                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 88,
                    child: FolderDropRow(
                      visible: _showDropRow && state.queue.isNotEmpty,
                      folders: state.folderList,
                      activeDropTargetId: _activeDropTargetId,
                      onFolderPositionsChanged: (rects) {
                        _dropFolderRects = rects;
                      },
                    ),
                  ),
                ],
              ),
            ),

            if (state.activeOverlay == OrganizeOverlay.filter)
              FilterSheet(
                controller: widget.controller,
                currentFolder: state.filterFolder,
                currentType: state.filterType,
                currentMonth: state.filterMonth,
                folderList: state.filterFolderList,
                onApply: (folder, type, month) {
                  widget.controller.applyFilters(
                    folder: folder,
                    type: type,
                    month: month,
                  );
                },
                onBack: widget.controller.closeOverlay,
                onSelectMonth: () =>
                    widget.controller.openOverlay(OrganizeOverlay.monthlyList),
                onClearMonth: () => widget.controller.applyMonthFilter('All'),
              ),

            if (state.activeOverlay == OrganizeOverlay.monthlyList)
              MonthlyListView(
                allMedia: state.allMedia,
                processedIds: state.processedIds,
                currentMonth: state.filterMonth,
                hapticsEnabled: haptics,
                onMonthClick: widget.controller.openMonthlyReview,
                onAllClick: () => widget.controller.applyMonthFilter('All'),
                onBack: widget.controller.closeOverlay,
              ),

            if (state.activeOverlay == OrganizeOverlay.monthlyReview)
              MonthlyReviewView(
                monthItems: state.selectedMonthlyItems,
                processedIds: state.processedIds,
                pendingTrashCount: state.pendingTrashIds.length,
                controller: widget.controller,
                onTrashClick: () =>
                    widget.controller.openOverlay(OrganizeOverlay.deleteReview),
                onBack: () =>
                    widget.controller.openOverlay(OrganizeOverlay.monthlyList),
              ),

            if (state.activeOverlay == OrganizeOverlay.deleteReview)
              DeleteReviewModal(
                trashItems: state.pendingTrashItems,
                controller: widget.controller,
                onDismiss: widget.controller.closeOverlay,
                onDeleteConfirmed: (selected) async {
                  final ok = await widget.controller
                      .deleteSelectedPendingTrash(selected);
                  if (ok && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.organizeDeleteBatchSuccess)),
                    );
                  }
                },
              ),

            if (state.activeOverlay == OrganizeOverlay.deepOrganize)
              DeepOrganizeModal(
                isScanning: state.isScanning,
                scanProgress: state.scanProgress,
                lowQualityCount: state.lowQualityCount,
                similarCount: state.similarCount,
                totalCount: state.allMedia.length,
                hapticsEnabled: haptics,
                onBack: widget.controller.closeOverlay,
                onStartScan: widget.controller.triggerDeepScan,
                onOpenSimilar: () {
                  widget.controller.closeOverlay();
                  widget.onOpenClean(0);
                },
                onOpenLowQuality: () {
                  widget.controller.closeOverlay();
                  widget.onOpenClean(1);
                },
                onOpenImageCompress: () {
                  widget.controller.closeOverlay();
                  widget.onOpenCompress(0);
                },
                onOpenVideoCompress: () {
                  widget.controller.closeOverlay();
                  widget.onOpenCompress(1);
                },
              ),

            if (_fullScreenItem != null)
              FullScreenImageViewer(
                onDismiss: () {
                  setState(() {
                    _fullScreenItem = null;
                  });
                },
                child: ReliveThumbnail(
                  cacheKey: 'full_${_fullScreenItem!.id}',
                  cacheWidth: 1440,
                  cacheHeight: 2200,
                  fit: BoxFit.contain,
                  loader: () => _loadFullImage(_fullScreenItem!),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _OrganizeTopBar extends StatelessWidget {
  const _OrganizeTopBar({
    required this.state,
    required this.hapticsEnabled,
    required this.onFilterTap,
    required this.onMonthlyTap,
    required this.onDeepOrganizeTap,
    required this.onTrashTap,
  });

  final OrganizeState state;
  final bool hapticsEnabled;
  final VoidCallback onFilterTap;
  final VoidCallback onMonthlyTap;
  final VoidCallback onDeepOrganizeTap;
  final VoidCallback onTrashTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;
    final hasTrash = state.pendingTrashIds.isNotEmpty;

    return Row(
      children: <Widget>[
        ReliveBounceTap(
          hapticsEnabled: hapticsEnabled,
          onTap: onFilterTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: state.isFilterActive
                  ? AppColors.relivePrimary
                  : colorScheme.surface,
              borderRadius: BorderRadius.circular(20),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: AppColors.reliveBlack.withValues(alpha: 0.06),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  Icons.tune_rounded,
                  size: 16,
                  color: state.isFilterActive
                      ? AppColors.reliveWhite
                      : colorScheme.onSurface,
                ),
                const SizedBox(width: 6),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 92),
                  child: Text(
                    state.filterFolder == 'All'
                        ? l10n.organizeFilterAll
                        : state.filterFolder,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: state.isFilterActive
                          ? AppColors.reliveWhite
                          : colorScheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        if (state.batchTotalCount > 0)
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    ReliveSlideText(
                      targetValue: state.currentBatchPosition,
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    Text(
                      ' / ${state.batchTotalCount}',
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 13,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: state.batchProgressFraction,
                    minHeight: 4,
                    backgroundColor:
                        colorScheme.onSurface.withValues(alpha: 0.08),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.relivePrimary,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          const Spacer(),
        const SizedBox(width: 8),
        ReliveBounceTap(
          hapticsEnabled: hapticsEnabled,
          onTap: onMonthlyTap,
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: colorScheme.surface,
              shape: BoxShape.circle,
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: AppColors.reliveBlack.withValues(alpha: 0.06),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(
              Icons.calendar_month_outlined,
              size: 18,
              color: colorScheme.onSurface,
            ),
          ),
        ),
        const SizedBox(width: 6),
        ReliveBounceTap(
          hapticsEnabled: hapticsEnabled,
          onTap: onDeepOrganizeTap,
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: colorScheme.surface,
              shape: BoxShape.circle,
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: AppColors.reliveBlack.withValues(alpha: 0.06),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const Icon(
              Icons.auto_awesome_outlined,
              size: 18,
              color: AppColors.relivePrimary,
            ),
          ),
        ),
        if (hasTrash) ...<Widget>[
          const SizedBox(width: 6),
          Semantics(
            label: l10n.organizeViewTrash,
            button: true,
            child: ReliveBounceTap(
              hapticsEnabled: hapticsEnabled,
              onTap: onTrashTap,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: AppColors.reliveRed50,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.reliveRed200),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const Icon(
                      Icons.delete_outline_rounded,
                      size: 16,
                      color: AppColors.reliveRed600,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${state.pendingTrashIds.length}',
                      style: const TextStyle(
                        color: AppColors.reliveRed600,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
