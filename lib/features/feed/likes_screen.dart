import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/model/media_item.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/relive_bounce_tap.dart';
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
  final Map<int, MediaItem> _hydratedItems = <int, MediaItem>{};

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
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.feedLikesRemoveLikeTitle),
        content: Text(l10n.feedLikesRemoveLikeMessage),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.feedCancelButton),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              l10n.feedLikesRemove,
              style: const TextStyle(color: AppColors.reliveRed500),
            ),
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
    final state = widget.controller.state;
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.reliveGray900,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ListTile(
                title: Text(
                  l10n.organizeFilterAll,
                  style: TextStyle(
                    color: AppColors.reliveWhite,
                    fontWeight: state.selectedLikedFolder == 'All'
                        ? FontWeight.bold
                        : FontWeight.normal,
                  ),
                ),
                trailing: state.selectedLikedFolder == 'All'
                    ? const Icon(Icons.check_rounded, color: AppColors.relivePrimary)
                    : null,
                onTap: () => Navigator.of(sheetContext).pop('All'),
              ),
              ...state.likedFolderOptions.map(
                (option) => ListTile(
                  title: Text(
                    '${option.name} (${option.count})',
                    style: TextStyle(
                      color: AppColors.reliveWhite,
                      fontWeight: state.selectedLikedFolder == option.name
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                  trailing: state.selectedLikedFolder == option.name
                      ? const Icon(
                          Icons.check_rounded,
                          color: AppColors.relivePrimary,
                        )
                      : null,
                  onTap: () => Navigator.of(sheetContext).pop(option.name),
                ),
              ),
            ],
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
    final topPadding = MediaQuery.paddingOf(context).top;

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final state = widget.controller.state;
        final items = state.likedItems;
        final safePage =
            items.isEmpty ? 0 : _currentPage.clamp(0, items.length - 1);
        final currentItem =
            items.isEmpty ? null : (_hydratedItems[items[safePage].id] ?? items[safePage]);
        final currentComments = currentItem == null
            ? const <String>[]
            : widget.controller.getComments(currentItem.id);

        return Scaffold(
          backgroundColor: AppColors.reliveBlack,
          body: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              if (items.isEmpty)
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        Icons.favorite_border_rounded,
                        color: AppColors.reliveWhite.withValues(alpha: 0.4),
                        size: 56,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        state.selectedLikedFolder == 'All'
                            ? l10n.feedLikesNoItems
                            : l10n.feedLikesFolderNoItems,
                        style: const TextStyle(
                          color: AppColors.reliveWhite,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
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
              if (currentItem != null)
                DanmakuOverlay(
                  mediaId: currentItem.id,
                  comments: currentComments,
                  avatarAssetPath: widget.controller.avatarAssetPath,
                  enabled: state.isDanmakuEnabled,
                ),
              Positioned(
                top: topPadding + 10,
                left: 16,
                right: 16,
                child: Row(
                  children: <Widget>[
                    ReliveBounceTap(
                      onTap: widget.onBack,
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.reliveBlack.withValues(alpha: 0.45),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.arrow_back_rounded,
                          color: AppColors.reliveWhite,
                          semanticLabel: l10n.feedLikesBack,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: GestureDetector(
                        onTap: state.likedFolderOptions.isNotEmpty
                            ? _openFolderMenu
                            : null,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Flexible(
                              child: Text(
                                state.selectedLikedFolder == 'All'
                                    ? l10n.feedLikesTitle
                                    : state.selectedLikedFolder,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.reliveWhite,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            if (state.likedFolderOptions.isNotEmpty)
                              const Icon(
                                Icons.keyboard_arrow_down_rounded,
                                color: AppColors.reliveWhite,
                              ),
                          ],
                        ),
                      ),
                    ),
                    ReliveBounceTap(
                      onTap: () => widget.controller.setDanmakuEnabled(
                        !state.isDanmakuEnabled,
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: state.isDanmakuEnabled
                              ? AppColors.relivePrimary
                              : AppColors.reliveBlack.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: AppColors.reliveWhite.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Text(
                          l10n.feedLikesDanmaku,
                          style: const TextStyle(
                            color: AppColors.reliveWhite,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ReliveBounceTap(
                      onTap: () => widget.controller.toggleMute(),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppColors.reliveBlack.withValues(alpha: 0.45),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          state.isMuted
                              ? Icons.volume_off_rounded
                              : Icons.volume_up_rounded,
                          color: AppColors.reliveWhite,
                          size: 18,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (currentItem != null)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(20, 48, 16, 36),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: <Color>[
                          Colors.transparent,
                          AppColors.reliveBlack.withValues(alpha: 0.85),
                        ],
                      ),
                    ),
                    child: SafeArea(
                      top: false,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: <Widget>[
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Text(
                                  DateFormat('yyyy.MM.dd').format(
                                    DateTime.fromMillisecondsSinceEpoch(
                                      currentItem.dateAdded * 1000,
                                    ),
                                  ),
                                  style: const TextStyle(
                                    color: AppColors.reliveWhite,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  currentItem.location.isNotEmpty
                                      ? currentItem.location
                                      : l10n.feedLikesUnknownLocation,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: AppColors.reliveWhite
                                        .withValues(alpha: 0.72),
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              ReliveBounceTap(
                                onTap: () => _confirmUnlike(currentItem),
                                child: Container(
                                  width: 46,
                                  height: 46,
                                  decoration: BoxDecoration(
                                    color: AppColors.reliveBlack
                                        .withValues(alpha: 0.45),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.favorite_rounded,
                                    color: AppColors.reliveRed500,
                                    semanticLabel: l10n.feedLikesRemoveLike,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              ReliveBounceTap(
                                onTap: () => _openCommentsSheet(currentItem),
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  children: <Widget>[
                                    Container(
                                      width: 46,
                                      height: 46,
                                      decoration: BoxDecoration(
                                        color: AppColors.reliveBlack
                                            .withValues(alpha: 0.45),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.chat_bubble_outline_rounded,
                                        color: AppColors.reliveWhite,
                                      ),
                                    ),
                                    if (currentComments.isNotEmpty)
                                      Positioned(
                                        right: -2,
                                        top: -2,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 5,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.relivePrimary,
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: Text(
                                            '${currentComments.length}',
                                            style: const TextStyle(
                                              color: AppColors.reliveWhite,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                              ReliveBounceTap(
                                onTap: () =>
                                    widget.controller.shareMedia(currentItem),
                                child: Container(
                                  width: 46,
                                  height: 46,
                                  decoration: BoxDecoration(
                                    color: AppColors.reliveBlack
                                        .withValues(alpha: 0.45),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.share_outlined,
                                    color: AppColors.reliveWhite,
                                    semanticLabel: l10n.feedShare,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
