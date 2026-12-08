import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/model/media_item.dart';
import '../../../core/model/relive_result.dart';
import '../../../core/model/swipe_direction.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/ui/full_screen_image_viewer.dart';
import '../../../core/ui/relive_bounce_tap.dart';
import '../../../core/ui/relive_responsive_scaffold.dart';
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
    this.isActiveTab = true,
    this.onOverlayActiveChanged,
  });

  /// 整理模块控制器。
  final OrganizeController controller;

  /// 点击跳转喜欢列表回调。
  final VoidCallback onOpenLikes;

  /// 从深度整理跳转清理模块（0: 相似，1: 低质）回调。
  final ValueChanged<int> onOpenClean;

  /// 从深度整理跳转压缩模块（0: 图片，1: 视频）回调。
  final ValueChanged<int> onOpenCompress;

  /// 当前是否处于底部导航激活页签，非激活时暂停卡片视频。
  final bool isActiveTab;

  /// 整理全屏浮层或大图预览激活状态变化回调，用于控制宿主底部导航栏显隐。
  final ValueChanged<bool>? onOverlayActiveChanged;

  @override
  State<OrganizeScreen> createState() => _OrganizeScreenState();
}

class _OrganizeScreenState extends State<OrganizeScreen> {
  final GlobalKey<DeleteReviewModalState> _deleteReviewKey =
      GlobalKey<DeleteReviewModalState>();
  Offset _dragOffset = Offset.zero;
  Map<String, Rect> _dropFolderRects = const <String, Rect>{};
  String? _activeDropTargetId;
  MediaItem? _fullScreenItem;
  bool _reportedOverlayActive = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_syncOverlayActive);
    final repo = widget.controller.mediaRepository;
    if (repo.items.isEmpty && !repo.isLoading) {
      repo.refresh();
    }
    if (_computeOverlayActive(widget.controller.state)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _syncOverlayActive();
        }
      });
    }
  }

  @override
  void didUpdateWidget(covariant OrganizeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      oldWidget.controller.removeListener(_syncOverlayActive);
      widget.controller.addListener(_syncOverlayActive);
      _syncOverlayActive();
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_syncOverlayActive);
    if (_reportedOverlayActive) {
      widget.onOverlayActiveChanged?.call(false);
    }
    super.dispose();
  }

  bool _computeOverlayActive(OrganizeState state) {
    return _fullScreenItem != null || state.activeOverlay != OrganizeOverlay.none;
  }

  void _syncOverlayActive() {
    final nextActive = _computeOverlayActive(widget.controller.state);
    if (nextActive != _reportedOverlayActive) {
      _reportedOverlayActive = nextActive;
      widget.onOverlayActiveChanged?.call(nextActive);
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
    if (mounted) {
      final l10n = context.l10n;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok ? l10n.organizeMoveTo(targetId) : l10n.organizeCancel,
          ),
        ),
      );
    }
    return ok;
  }

  Future<bool> _promptNewFolderAndMove(MediaItem item) async {
    final l10n = context.l10n;
    final semantic = context.semanticColors;
    final textController = TextEditingController();
    final folderName = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.organizeNewFolder),
        content: TextField(
          controller: textController,
          autofocus: true,
          decoration: InputDecoration(
            hintText: l10n.organizeFolderNameHint,
            border: const OutlineInputBorder(borderRadius: AppRadius.smAll),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(
              l10n.organizeCancel,
              style: TextStyle(color: semantic.textSecondary),
            ),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(textController.text.trim()),
            style: FilledButton.styleFrom(
              backgroundColor: semantic.accent,
              foregroundColor: semantic.onAccent,
            ),
            child: Text(l10n.organizeCreate),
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
    if (mounted && ok) {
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
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final topPadding = MediaQuery.paddingOf(context).top;
    final bottomPadding = MediaQuery.paddingOf(context).bottom;
    final bottomClearance = ReliveLayoutMetrics.bottomNavClearance(context);

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final state = widget.controller.state;
        final haptics = widget.controller.isHapticsEnabled;
        final hasActiveModal = _fullScreenItem != null ||
            state.activeOverlay != OrganizeOverlay.none;
        final isMainStackActive = widget.isActiveTab &&
            state.activeOverlay == OrganizeOverlay.none &&
            _fullScreenItem == null;

        return PopScope(
          canPop: !hasActiveModal,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) {
              return;
            }
            _handleSystemBack(state);
          },
          child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            Scaffold(
              backgroundColor: semantic.canvas,
              body: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  EdgeGlowEffects(
                    offset: _dragOffset,
                    isUndoAnimating: state.undoAnimationTarget != null,
                  ),
                  if (state.isLoading && state.allMedia.isEmpty)
                    Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          CircularProgressIndicator(color: semantic.accent),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            l10n.organizeDeepScanning,
                            style: textTheme.bodyMedium?.copyWith(
                              color: semantic.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    )
                  else if (state.queue.isEmpty)
                    OrganizeEmptyState(
                      filterFolder: state.filterFolder,
                      filterType: state.filterType,
                      filterMonth: state.filterMonth,
                      remainingCount: state.remainingCount,
                      isFullAlbumDone: state.isFullAlbumDone,
                      hapticsEnabled: haptics,
                      onCelebrate: () =>
                          widget.controller.soundEffectPlayer.playLike(),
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
                      isViewportActive: isMainStackActive,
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
                        _syncOverlayActive();
                      },
                      onLongClick: (item) {
                        setState(() {
                          _fullScreenItem = item;
                        });
                        _syncOverlayActive();
                      },
                      onClearUndoAnimation:
                          widget.controller.clearUndoAnimation,
                    ),

                  Positioned(
                    top: topPadding + AppSpacing.xs,
                    left: 0,
                    right: 0,
                    child: ReliveResponsiveContainer(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                      ),
                      child: _OrganizeTopBar(
                        state: state,
                        hapticsEnabled: haptics,
                        onFilterTap: () => widget.controller
                            .openOverlay(OrganizeOverlay.filter),
                        onLikesTap: widget.onOpenLikes,
                        onMonthlyTap: () => widget.controller
                            .openOverlay(OrganizeOverlay.monthlyList),
                        onTrashTap: () => widget.controller
                            .openOverlay(OrganizeOverlay.deleteReview),
                      ),
                    ),
                  ),

                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: bottomClearance,
                    child: ReliveResponsiveContainer(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          if (state.comboCount > 1) ...<Widget>[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.md,
                                vertical: AppSpacing.xs,
                              ),
                              decoration: BoxDecoration(
                                color: semantic.accent,
                                borderRadius:
                                    BorderRadius.circular(AppRadius.pill),
                              ),
                              child: Text(
                                l10n.organizeComboCount(state.comboCount),
                                style: AppTypography.tabular(
                                  textTheme.labelLarge?.copyWith(
                                    color: semantic.onAccent,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                          ],
                          if (state.queue.isNotEmpty && !_showDropRow)
                            _OrganizeQuickActionBar(
                              canUndo: state.undoStack.isNotEmpty,
                              hapticsEnabled: haptics,
                              onDelete: () => widget.controller
                                  .triggerSwipeAction(SwipeDirection.left),
                              onUndo: widget.controller.handleUndo,
                              onKeep: () => widget.controller
                                  .triggerSwipeAction(SwipeDirection.up),
                              onLike: () => widget.controller
                                  .triggerSwipeAction(SwipeDirection.right),
                            )
                          else if (state.queue.isEmpty &&
                              state.undoStack.isNotEmpty)
                            Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: ReliveBounceTap(
                                hapticsEnabled: haptics,
                                semanticsButton: true,
                                semanticsLabel: l10n.organizeUndo,
                                focusBorderRadius: const BorderRadius.all(
                                  Radius.circular(AppRadius.pill),
                                ),
                                onTap: widget.controller.handleUndo,
                                child: Container(
                                  constraints:
                                      const BoxConstraints(minHeight: 44),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.md,
                                    vertical: AppSpacing.xs,
                                  ),
                                  decoration: BoxDecoration(
                                    color: semantic.surfaceElevated
                                        .withValues(alpha: 0.95),
                                    borderRadius:
                                        BorderRadius.circular(AppRadius.pill),
                                    border: Border.all(
                                      color: semantic.borderSubtle,
                                    ),
                                    boxShadow: <BoxShadow>[
                                      BoxShadow(
                                        color:
                                            Colors.black.withValues(alpha: 0.08),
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
                                        color: semantic.textPrimary,
                                      ),
                                      const SizedBox(width: AppSpacing.xs),
                                      Text(
                                        l10n.organizeUndo,
                                        style: textTheme.labelLarge?.copyWith(
                                          color: semantic.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),

                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 96 + bottomPadding,
                    child: ReliveResponsiveContainer(
                      applyHorizontalSafeArea: false,
                      child: FolderDropRow(
                        visible: _showDropRow && state.queue.isNotEmpty,
                        folders: state.folderList,
                        activeDropTargetId: _activeDropTargetId,
                        onFolderPositionsChanged: (rects) {
                          _dropFolderRects = rects;
                        },
                      ),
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
                isViewportActive: widget.isActiveTab &&
                    state.activeOverlay == OrganizeOverlay.monthlyReview &&
                    _fullScreenItem == null,
                onTrashClick: () =>
                    widget.controller.openOverlay(OrganizeOverlay.deleteReview),
                onBack: () =>
                    widget.controller.openOverlay(OrganizeOverlay.monthlyList),
              ),

            if (state.activeOverlay == OrganizeOverlay.deleteReview)
              DeleteReviewModal(
                key: _deleteReviewKey,
                trashItems: state.pendingTrashItems,
                controller: widget.controller,
                onDismiss: widget.controller.closeOverlay,
                onRemoveFromTrash: (selected) async {
                  final removedCount = await widget.controller
                      .removeSelectedPendingTrash(selected);
                  if (context.mounted && removedCount > 0) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(l10n.organizeRemoveFromTrashSuccess),
                      ),
                    );
                  }
                },
                onDeleteConfirmed: (selected) async {
                  final ok = await widget.controller
                      .deleteSelectedPendingTrash(selected);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          ok
                              ? l10n.organizeDeleteBatchSuccess
                              : l10n.organizeCancel,
                        ),
                      ),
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
                closeTooltip: l10n.organizeActionClose,
                onDismiss: () {
                  setState(() {
                    _fullScreenItem = null;
                  });
                  _syncOverlayActive();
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
        ),
        );
      },
    );
  }

  void _handleSystemBack(OrganizeState state) {
    if (_fullScreenItem != null) {
      setState(() {
        _fullScreenItem = null;
      });
      _syncOverlayActive();
      return;
    }
    if (state.activeOverlay == OrganizeOverlay.deleteReview &&
        (_deleteReviewKey.currentState?.dismissPreviewIfOpen() ?? false)) {
      return;
    }
    if (state.activeOverlay == OrganizeOverlay.monthlyReview) {
      widget.controller.openOverlay(OrganizeOverlay.monthlyList);
      return;
    }
    if (state.activeOverlay != OrganizeOverlay.none) {
      widget.controller.closeOverlay();
    }
  }
}

class _OrganizeTopBar extends StatelessWidget {
  const _OrganizeTopBar({
    required this.state,
    required this.hapticsEnabled,
    required this.onFilterTap,
    required this.onLikesTap,
    required this.onMonthlyTap,
    required this.onTrashTap,
  });

  final OrganizeState state;
  final bool hapticsEnabled;
  final VoidCallback onFilterTap;
  final VoidCallback onLikesTap;
  final VoidCallback onMonthlyTap;
  final VoidCallback onTrashTap;

  String _resolveFilterLabel(BuildContext context) {
    final l10n = context.l10n;
    final parts = <String>[];
    if (state.filterFolder != 'All') {
      parts.add(state.filterFolder);
    }
    if (state.filterType != 'All') {
      final typeLabel = switch (state.filterType.toLowerCase()) {
        'image' => l10n.organizeFilterImage,
        'video' => l10n.organizeFilterVideo,
        'live' => l10n.organizeFilterLive,
        _ => state.filterType,
      };
      parts.add(typeLabel);
    }
    if (state.filterMonth != 'All') {
      parts.add(state.filterMonth);
    }
    return parts.isEmpty ? l10n.organizeFilterAll : parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final hasTrash = state.pendingTrashIds.isNotEmpty;
    final isWide = context.isWideLayout;

    final filterBg =
        state.isFilterActive ? semantic.accent : semantic.surfaceElevated;
    final filterFg =
        state.isFilterActive ? semantic.onAccent : semantic.textPrimary;

    return Row(
      children: <Widget>[
        ReliveBounceTap(
          hapticsEnabled: hapticsEnabled,
          semanticsButton: true,
          semanticsLabel: l10n.organizeFilterTitle,
          focusBorderRadius:
              const BorderRadius.all(Radius.circular(AppRadius.pill)),
          onTap: onFilterTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: filterBg,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                border: Border.all(
                  color: state.isFilterActive
                      ? semantic.accent
                      : semantic.borderSubtle,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(Icons.tune_rounded, size: 16, color: filterFg),
                  const SizedBox(width: 6),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: isWide ? 180 : 96),
                    child: Text(
                      _resolveFilterLabel(context),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelLarge?.copyWith(color: filterFg),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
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
                      style: AppTypography.tabular(
                        textTheme.titleSmall?.copyWith(
                          color: semantic.textPrimary,
                        ),
                      ),
                    ),
                    Text(
                      ' / ${state.batchTotalCount}',
                      style: AppTypography.tabular(
                        textTheme.bodySmall?.copyWith(
                          color: semantic.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  child: LinearProgressIndicator(
                    value: state.batchProgressFraction,
                    minHeight: 4,
                    backgroundColor: semantic.borderSubtle,
                    valueColor: AlwaysStoppedAnimation<Color>(semantic.accent),
                  ),
                ),
              ],
            ),
          )
        else
          const Spacer(),
        const SizedBox(width: AppSpacing.xs),
        ReliveBounceTap(
          hapticsEnabled: hapticsEnabled,
          semanticsButton: true,
          semanticsLabel: '${l10n.feedLikesTitle}: ${state.likedIds.length}',
          focusBorderRadius:
              const BorderRadius.all(Radius.circular(AppRadius.pill)),
          onTap: onLikesTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 38),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: semantic.surfaceElevated,
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(color: semantic.borderSubtle),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  Icons.favorite_rounded,
                  size: 16,
                  color: semantic.danger,
                ),
                const SizedBox(width: 4),
                Text(
                  '${state.likedIds.length}',
                  style: AppTypography.tabular(
                    textTheme.labelMedium?.copyWith(
                      color: semantic.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        _TopIconButton(
          icon: Icons.calendar_month_outlined,
          iconColor: semantic.textPrimary,
          label: l10n.organizeMonthlyTitle,
          hapticsEnabled: hapticsEnabled,
          onTap: onMonthlyTap,
        ),
        if (hasTrash) ...<Widget>[
          const SizedBox(width: AppSpacing.xxs),
          ReliveBounceTap(
            hapticsEnabled: hapticsEnabled,
            semanticsButton: true,
            semanticsLabel:
                '${l10n.organizeViewTrash}: ${state.pendingTrashIds.length}',
            focusBorderRadius:
                const BorderRadius.all(Radius.circular(AppRadius.pill)),
            onTap: onTrashTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 40),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: semantic.dangerSoft,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                border: Border.all(
                  color: semantic.danger.withValues(alpha: 0.35),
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
                    '${state.pendingTrashIds.length}',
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
      ],
    );
  }
}

class _TopIconButton extends StatelessWidget {
  const _TopIconButton({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.hapticsEnabled,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final bool hapticsEnabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    return ReliveBounceTap(
      hapticsEnabled: hapticsEnabled,
      semanticsButton: true,
      semanticsLabel: label,
      focusBorderRadius:
          const BorderRadius.all(Radius.circular(AppRadius.pill)),
      onTap: onTap,
      child: SizedBox(
        width: 44,
        height: 44,
        child: Center(
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: semantic.surfaceElevated,
              shape: BoxShape.circle,
              border: Border.all(color: semantic.borderSubtle),
            ),
            child: Icon(icon, size: 18, color: iconColor),
          ),
        ),
      ),
    );
  }
}

class _OrganizeQuickActionBar extends StatelessWidget {
  const _OrganizeQuickActionBar({
    required this.canUndo,
    required this.hapticsEnabled,
    required this.onDelete,
    required this.onUndo,
    required this.onKeep,
    required this.onLike,
  });

  final bool canUndo;
  final bool hapticsEnabled;
  final VoidCallback onDelete;
  final VoidCallback onUndo;
  final VoidCallback onKeep;
  final VoidCallback onLike;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = context.semanticColors;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        _QuickActionCircleButton(
          icon: Icons.close_rounded,
          color: semantic.danger,
          backgroundColor: semantic.surfaceElevated,
          borderColor: semantic.danger.withValues(alpha: 0.25),
          label: l10n.organizeTrash,
          hapticsEnabled: hapticsEnabled,
          onTap: onDelete,
        ),
        const SizedBox(width: AppSpacing.md),
        _QuickActionCircleButton(
          icon: Icons.replay_rounded,
          color: canUndo ? semantic.textPrimary : semantic.textMuted,
          backgroundColor: semantic.surfaceElevated,
          borderColor: semantic.borderSubtle,
          label: l10n.organizeUndo,
          hapticsEnabled: hapticsEnabled,
          enabled: canUndo,
          size: 46,
          iconSize: 20,
          onTap: onUndo,
        ),
        const SizedBox(width: AppSpacing.md),
        _QuickActionCircleButton(
          icon: Icons.arrow_upward_rounded,
          color: semantic.info,
          backgroundColor: semantic.surfaceElevated,
          borderColor: semantic.info.withValues(alpha: 0.28),
          label: l10n.organizeKeep,
          hapticsEnabled: hapticsEnabled,
          size: 46,
          iconSize: 20,
          onTap: onKeep,
        ),
        const SizedBox(width: AppSpacing.md),
        _QuickActionCircleButton(
          icon: Icons.favorite_rounded,
          color: semantic.accent,
          backgroundColor: semantic.surfaceElevated,
          borderColor: semantic.accent.withValues(alpha: 0.28),
          label: l10n.organizeLike,
          hapticsEnabled: hapticsEnabled,
          onTap: onLike,
        ),
      ],
    );
  }
}

class _QuickActionCircleButton extends StatelessWidget {
  const _QuickActionCircleButton({
    required this.icon,
    required this.color,
    required this.backgroundColor,
    required this.borderColor,
    required this.label,
    required this.hapticsEnabled,
    required this.onTap,
    this.enabled = true,
    this.size = 54,
    this.iconSize = 24,
  });

  final IconData icon;
  final Color color;
  final Color backgroundColor;
  final Color borderColor;
  final String label;
  final bool hapticsEnabled;
  final VoidCallback onTap;
  final bool enabled;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1.0 : 0.45,
      child: ReliveBounceTap(
        hapticsEnabled: hapticsEnabled && enabled,
        semanticsButton: true,
        semanticsLabel: label,
        focusBorderRadius:
            const BorderRadius.all(Radius.circular(AppRadius.pill)),
        onTap: enabled ? onTap : () {},
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: backgroundColor.withValues(alpha: 0.96),
            shape: BoxShape.circle,
            border: Border.all(color: borderColor),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Icon(icon, size: iconSize, color: color),
        ),
      ),
    );
  }
}
