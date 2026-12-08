import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/model/media_item.dart';
import '../../../core/model/relive_result.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/ui/relive_back_button.dart';
import '../../../core/ui/relive_bounce_tap.dart';
import '../../../core/ui/relive_button.dart';
import '../../../core/ui/relive_responsive_scaffold.dart';
import '../../../core/ui/relive_thumbnail.dart';
import 'feed_controller.dart';
import 'widgets/danmaku_overlay.dart';
import 'widgets/feed_media_stage.dart';
import 'widgets/likes_comments_sheet.dart';

/// 喜欢列表全屏沉浸浏览与随记弹幕页面。
class LikesScreen extends StatefulWidget {
  /// 创建一个喜欢列表沉浸详情页。
  const LikesScreen({
    required this.controller,
    required this.onBack,
    super.key,
  });

  /// 回顾与喜欢列表控制器。
  final FeedController controller;

  /// 返回上一级页面回调。
  final VoidCallback onBack;

  @override
  State<LikesScreen> createState() => _LikesScreenState();
}

class _LikesScreenState extends State<LikesScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool _isGridView = false;
  final Map<int, MediaItem> _hydratedItems = <int, MediaItem>{};

  Future<Uint8List?> _loadGridThumb(MediaItem item) async {
    final result = await widget.controller.fileOperationService.loadThumbnail(
      item: item,
      width: 320,
      height: 320,
    );
    return switch (result) {
      ReliveSuccess<Uint8List?>(:final value) => value,
      ReliveFailure<Uint8List?>() => null,
    };
  }

  void _openItemFromGrid(int index) {
    setState(() {
      _currentPage = index;
      _isGridView = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_pageController.hasClients) {
        _pageController.jumpToPage(index);
      }
      _hydrateCurrentItem();
    });
  }

  @override
  void initState() {
    super.initState();
    _hydrateCurrentItem();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _hydrateCurrentItem() {
    final items = widget.controller.state.likedItems;
    if (items.isEmpty) {
      return;
    }
    final safeIndex = _currentPage.clamp(0, items.length - 1);
    final item = items[safeIndex];
    if (_hydratedItems.containsKey(item.id) || item.location.isNotEmpty) {
      return;
    }
    widget.controller.loadExif(item).then((updated) {
      if (mounted) {
        setState(() {
          _hydratedItems[updated.id] = updated;
        });
      }
    });
  }

  Future<void> _confirmUnlike(MediaItem item) async {
    final l10n = context.l10n;
    final semantic = context.semanticColors;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.feedLikesRemoveLikeTitle),
        content: Text(l10n.feedLikesRemoveLikeMessage),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              l10n.feedCancelButton,
              style: TextStyle(color: semantic.textSecondary),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: semantic.danger,
              foregroundColor: Colors.white,
            ),
            child: Text(l10n.feedLikesRemove),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await widget.controller.unlikeItem(item.id);
    }
  }

  Future<void> _openCommentsSheet(MediaItem item) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => LikesCommentsSheet(
        mediaId: item.id,
        controller: widget.controller,
      ),
    );
  }

  Future<void> _openFolderMenu() async {
    final l10n = context.l10n;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final state = widget.controller.state;
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(maxWidth: AppBreakpoints.modalMaxWidth),
            child: Container(
              decoration: BoxDecoration(
                color: semantic.surfaceElevated,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppRadius.md),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    ListTile(
                      title: Text(
                        l10n.organizeFilterAll,
                        style: textTheme.bodyLarge?.copyWith(
                          color: semantic.textPrimary,
                          fontWeight: state.selectedLikedFolder == 'All'
                              ? FontWeight.w700
                              : FontWeight.w400,
                        ),
                      ),
                      trailing: state.selectedLikedFolder == 'All'
                          ? Icon(Icons.check_rounded, color: semantic.accent)
                          : null,
                      onTap: () => Navigator.of(sheetContext).pop('All'),
                    ),
                    ...state.likedFolderOptions.map(
                      (option) => ListTile(
                        title: Text(
                          '${option.name} (${option.count})',
                          style: textTheme.bodyLarge?.copyWith(
                            color: semantic.textPrimary,
                            fontWeight:
                                state.selectedLikedFolder == option.name
                                    ? FontWeight.w700
                                    : FontWeight.w400,
                          ),
                        ),
                        trailing: state.selectedLikedFolder == option.name
                            ? Icon(Icons.check_rounded, color: semantic.accent)
                            : null,
                        onTap: () => Navigator.of(sheetContext).pop(option.name),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
    if (selected != null) {
      await widget.controller.selectLikedFolder(selected);
      if (_pageController.hasClients) {
        _pageController.jumpToPage(0);
      }
      if (mounted) {
        setState(() {
          _currentPage = 0;
        });
        _hydrateCurrentItem();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final topPadding = MediaQuery.paddingOf(context).top;
    final localeName = Localizations.localeOf(context).toLanguageTag();

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final state = widget.controller.state;
        final items = state.likedItems;
        final safePage =
            items.isEmpty ? 0 : _currentPage.clamp(0, items.length - 1);
        final currentItem = items.isEmpty
            ? null
            : (_hydratedItems[items[safePage].id] ?? items[safePage]);
        final currentComments = currentItem == null
            ? const <String>[]
            : widget.controller.getComments(currentItem.id);

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light.copyWith(
            statusBarColor: Colors.transparent,
          ),
          child: Scaffold(
            backgroundColor: AppColors.reliveCanvasDark,
          body: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              if (items.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xl,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          Icons.favorite_border_rounded,
                          color: Colors.white.withValues(alpha: 0.45),
                          size: 56,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          state.selectedLikedFolder == 'All'
                              ? l10n.feedLikesNoItems
                              : l10n.feedLikesFolderNoItems,
                          textAlign: TextAlign.center,
                          style: textTheme.titleMedium?.copyWith(
                            color: Colors.white,
                          ),
                        ),
                        if (state.selectedLikedFolder != 'All') ...<Widget>[
                          const SizedBox(height: AppSpacing.lg),
                          ReliveButton(
                            isPrimary: true,
                            onTap: () =>
                                widget.controller.selectLikedFolder('All'),
                            child: Text(l10n.organizeFilterAll),
                          ),
                        ],
                      ],
                    ),
                  ),
                )
              else if (_isGridView)
                Positioned.fill(
                  child: SafeArea(
                    bottom: true,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 64),
                      child: ReliveResponsiveContainer(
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
                              padding: const EdgeInsets.only(
                                top: AppSpacing.xs,
                                bottom: AppSpacing.xl,
                              ),
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: columns,
                                mainAxisSpacing: AppSpacing.xs,
                                crossAxisSpacing: AppSpacing.xs,
                              ),
                              itemCount: items.length,
                              itemBuilder: (context, index) {
                                final item = items[index];
                                return _LikesGridTile(
                                  key: ValueKey<int>(item.id),
                                  item: item,
                                  hapticsEnabled:
                                      widget.controller.isHapticsEnabled,
                                  loadThumb: () => _loadGridThumb(item),
                                  onTap: () => _openItemFromGrid(index),
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                )
              else
                PageView.builder(
                  controller: _pageController,
                  scrollDirection: Axis.vertical,
                  itemCount: items.length,
                  onPageChanged: (index) {
                    setState(() {
                      _currentPage = index;
                    });
                    _hydrateCurrentItem();
                  },
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return FeedMediaStage(
                      key: ValueKey<int>(item.id),
                      item: item,
                      controller: widget.controller,
                      isActivePage: index == safePage,
                      isMuted: state.isMuted,
                    );
                  },
                ),
              if (currentItem != null && !_isGridView)
                DanmakuOverlay(
                  mediaId: currentItem.id,
                  comments: currentComments,
                  avatarAssetPath: widget.controller.avatarAssetPath,
                  enabled: state.isDanmakuEnabled,
                ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: IgnorePointer(
                  child: Container(
                    height: topPadding + 96,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: <Color>[
                          Colors.black.withValues(alpha: 0.65),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: topPadding + AppSpacing.xs,
                left: 0,
                right: 0,
                child: ReliveResponsiveContainer(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  child: Row(
                    children: <Widget>[
                      ReliveBackButton(
                        overlayStyle: true,
                        tooltip: l10n.feedLikesBack,
                        onTap: widget.onBack,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: ReliveBounceTap(
                          enabled: state.likedFolderOptions.isNotEmpty,
                          semanticsButton: state.likedFolderOptions.isNotEmpty,
                          semanticsLabel: state.selectedLikedFolder == 'All'
                              ? l10n.feedLikesTitle
                              : state.selectedLikedFolder,
                          focusBorderRadius: AppRadius.smAll,
                          onTap: _openFolderMenu,
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 44),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.xs,
                            ),
                            alignment: AlignmentDirectional.centerStart,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Flexible(
                                  child: Tooltip(
                                    message: state.selectedLikedFolder == 'All'
                                        ? l10n.feedLikesTitle
                                        : state.selectedLikedFolder,
                                    child: Text(
                                      state.selectedLikedFolder == 'All'
                                          ? l10n.feedLikesTitle
                                          : state.selectedLikedFolder,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.titleMedium?.copyWith(
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                                if (state.likedFolderOptions.isNotEmpty)
                                  const Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    color: Colors.white,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      if (items.isNotEmpty) ...<Widget>[
                        ReliveBounceTap(
                          hapticsEnabled: widget.controller.isHapticsEnabled,
                          semanticsButton: true,
                          semanticsLabel: _isGridView
                              ? l10n.likesViewImmersive
                              : l10n.likesViewGrid,
                          focusBorderRadius: const BorderRadius.all(
                            Radius.circular(AppRadius.pill),
                          ),
                          onTap: () {
                            setState(() {
                              _isGridView = !_isGridView;
                            });
                            if (!_isGridView) {
                              WidgetsBinding.instance
                                  .addPostFrameCallback((_) {
                                if (_pageController.hasClients) {
                                  _pageController.jumpToPage(safePage);
                                }
                              });
                            }
                          },
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: semantic.scrim,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.22),
                              ),
                            ),
                            child: Icon(
                              _isGridView
                                  ? Icons.view_carousel_rounded
                                  : Icons.grid_view_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                      ],
                      if (!_isGridView) ...<Widget>[
                        ReliveBounceTap(
                          semanticsButton: true,
                          semanticsSelected: state.isDanmakuEnabled,
                        semanticsLabel: l10n.feedLikesDanmaku,
                        focusBorderRadius: const BorderRadius.all(
                          Radius.circular(AppRadius.pill),
                        ),
                        onTap: () => widget.controller.setDanmakuEnabled(
                          !state.isDanmakuEnabled,
                        ),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 44),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: state.isDanmakuEnabled
                                ? semantic.accent
                                : semantic.scrim,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            border: Border.all(
                              color: state.isDanmakuEnabled
                                  ? semantic.accent
                                  : Colors.white.withValues(alpha: 0.25),
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            l10n.feedLikesDanmaku,
                            style: textTheme.labelMedium?.copyWith(
                              color: state.isDanmakuEnabled
                                  ? semantic.onAccent
                                  : Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      ReliveBounceTap(
                        semanticsButton: true,
                        semanticsLabel: state.isMuted
                            ? l10n.feedSoundMuted
                            : l10n.feedSoundUnmuted,
                        focusBorderRadius: const BorderRadius.all(
                          Radius.circular(AppRadius.pill),
                        ),
                        onTap: () => widget.controller.toggleMute(),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: semantic.scrim,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.22),
                            ),
                          ),
                          child: Icon(
                            state.isMuted
                                ? Icons.volume_off_rounded
                                : Icons.volume_up_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                      ],
                    ],
                  ),
                ),
              ),
              if (currentItem != null && !_isGridView)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.only(
                      top: AppSpacing.xxl,
                      bottom: AppSpacing.xl,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: <Color>[
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.85),
                        ],
                      ),
                    ),
                    child: SafeArea(
                      top: false,
                      child: ReliveResponsiveContainer(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: <Widget>[
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Text(
                                    DateFormat.yMMMd(localeName).format(
                                      DateTime.fromMillisecondsSinceEpoch(
                                        currentItem.dateAdded * 1000,
                                      ),
                                    ),
                                    style: AppTypography.tabular(
                                      textTheme.titleMedium?.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.xxs),
                                  Tooltip(
                                    message: currentItem.location.isNotEmpty
                                        ? currentItem.location
                                        : l10n.feedLikesUnknownLocation,
                                    child: Text(
                                      currentItem.location.isNotEmpty
                                          ? currentItem.location
                                          : l10n.feedLikesUnknownLocation,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.bodySmall?.copyWith(
                                        color:
                                            Colors.white.withValues(alpha: 0.78),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                _LikesCircleButton(
                                  icon: Icons.favorite_rounded,
                                  iconColor: semantic.danger,
                                  label: l10n.feedLikesRemoveLike,
                                  onTap: () => _confirmUnlike(currentItem),
                                ),
                                const SizedBox(height: AppSpacing.md),
                                ReliveBounceTap(
                                  semanticsButton: true,
                                  semanticsLabel:
                                      '${l10n.feedLikesCommentsHeader} (${currentComments.length})',
                                  focusBorderRadius: const BorderRadius.all(
                                    Radius.circular(AppRadius.pill),
                                  ),
                                  onTap: () => _openCommentsSheet(currentItem),
                                  child: Stack(
                                    clipBehavior: Clip.none,
                                    children: <Widget>[
                                      Container(
                                        width: 48,
                                        height: 48,
                                        decoration: BoxDecoration(
                                          color: semantic.scrim,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: Colors.white
                                                .withValues(alpha: 0.22),
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.chat_bubble_outline_rounded,
                                          color: Colors.white,
                                        ),
                                      ),
                                      if (currentComments.isNotEmpty)
                                        PositionedDirectional(
                                          end: -2,
                                          top: -2,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: semantic.accent,
                                              borderRadius:
                                                  BorderRadius.circular(
                                                AppRadius.pill,
                                              ),
                                            ),
                                            child: Text(
                                              '${currentComments.length}',
                                              style: AppTypography.tabular(
                                                textTheme.labelSmall?.copyWith(
                                                  color: semantic.onAccent,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.md),
                                _LikesCircleButton(
                                  icon: Icons.share_outlined,
                                  iconColor: Colors.white,
                                  label: l10n.feedShare,
                                  onTap: () => widget.controller
                                      .shareMedia(currentItem),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          ),
        );
      },
    );
  }
}

class _LikesCircleButton extends StatelessWidget {
  const _LikesCircleButton({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    return ReliveBounceTap(
      semanticsButton: true,
      semanticsLabel: label,
      focusBorderRadius:
          const BorderRadius.all(Radius.circular(AppRadius.pill)),
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: semantic.scrim,
          shape: BoxShape.circle,
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.22),
          ),
        ),
        child: Icon(icon, color: iconColor),
      ),
    );
  }
}

class _LikesGridTile extends StatelessWidget {
  const _LikesGridTile({
    required this.item,
    required this.hapticsEnabled,
    required this.loadThumb,
    required this.onTap,
    super.key,
  });

  final MediaItem item;
  final bool hapticsEnabled;
  final Future<Uint8List?> Function() loadThumb;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    return ReliveBounceTap(
      hapticsEnabled: hapticsEnabled,
      semanticsButton: true,
      semanticsLabel: item.displayName,
      focusBorderRadius: AppRadius.smAll,
      onTap: onTap,
      child: ClipRRect(
        borderRadius: AppRadius.smAll,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            ReliveThumbnail(
              cacheKey: 'likes_grid_${item.id}',
              cacheWidth: 320,
              cacheHeight: 320,
              loader: loadThumb,
            ),
            if (item.isVideo || item.isLivePhoto)
              PositionedDirectional(
                bottom: 6,
                end: 6,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: semantic.scrim,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(
                    item.isVideo
                        ? Icons.play_arrow_rounded
                        : Icons.motion_photos_on_rounded,
                    size: 14,
                    color: Colors.white,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
