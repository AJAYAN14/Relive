import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/model/media_item.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/relive_bounce_tap.dart';
import 'feed_controller.dart';
import 'model/feed_models.dart';
import 'widgets/feed_media_stage.dart';

/// 沉浸式实况与视频回顾流主页面。
class FeedScreen extends StatefulWidget {
  /// 创建一个回顾流主页面。
  const FeedScreen({
    required this.controller,
    required this.onOpenLikes,
    super.key,
    this.isActiveTab = true,
  });

  /// 回顾控制器。
  final FeedController controller;

  /// 点击喜欢入口时的路由回调。
  final VoidCallback onOpenLikes;

  /// 当前是否处于底部导航激活页签，非激活时暂停视频。
  final bool isActiveTab;

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool _showSoundToast = false;
  bool _showLikeHeartBurst = false;
  Timer? _soundToastTimer;
  Timer? _heartBurstTimer;

  @override
  void dispose() {
    _soundToastTimer?.cancel();
    _heartBurstTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _handleToggleMute() async {
    await widget.controller.toggleMute();
    if (widget.controller.isHapticsEnabled) {
      await HapticFeedback.lightImpact();
    }
    _soundToastTimer?.cancel();
    if (!mounted) {
      return;
    }
    setState(() {
      _showSoundToast = true;
    });
    _soundToastTimer = Timer(const Duration(milliseconds: 1400), () {
      if (mounted) {
        setState(() {
          _showSoundToast = false;
        });
      }
    });
  }

  Future<void> _handleDoubleTapLike(MediaItem item) async {
    if (!widget.controller.state.likedIds.contains(item.id)) {
      await widget.controller.toggleLike(item.id);
    } else if (widget.controller.isHapticsEnabled) {
      await HapticFeedback.lightImpact();
    }
    _heartBurstTimer?.cancel();
    if (!mounted) {
      return;
    }
    setState(() {
      _showLikeHeartBurst = true;
    });
    _heartBurstTimer = Timer(const Duration(milliseconds: 650), () {
      if (mounted) {
        setState(() {
          _showLikeHeartBurst = false;
        });
      }
    });
  }

  Future<void> _confirmTrashItem(MediaItem item) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(l10n.feedDeleteConfirmTitle),
          content: Text(l10n.feedDeleteConfirmMsg),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.feedCancelButton),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(
                l10n.feedDeleteButton,
                style: const TextStyle(color: AppColors.reliveRed500),
              ),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) {
      return;
    }
    await widget.controller.moveToPendingTrash(item);
    messenger.showSnackBar(
      SnackBar(content: Text(l10n.feedDeleteSuccess)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final topPadding = MediaQuery.paddingOf(context).top;

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final state = widget.controller.state;
        final items = state.feedItems;
        final safePage =
            items.isEmpty ? 0 : _currentPage.clamp(0, items.length - 1);

        return Scaffold(
          backgroundColor: AppColors.reliveBlack,
          body: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              if (state.isLoading && items.isEmpty)
                const Center(
                  child: CircularProgressIndicator(
                    color: AppColors.reliveWhite,
                  ),
                )
              else if (items.isEmpty)
                _FeedEmptyView(
                  title: l10n.feedEmptyTitle,
                  subtitle: l10n.feedEmptySubtitle,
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
                  },
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final isLiked = state.likedIds.contains(item.id);
                    final isActivePage = widget.isActiveTab && index == safePage;

                    return Stack(
                      key: ValueKey<int>(item.id),
                      fit: StackFit.expand,
                      children: <Widget>[
                        FeedMediaStage(
                          item: item,
                          controller: widget.controller,
                          isActivePage: isActivePage,
                          isMuted: state.isMuted,
                          onDoubleTap: () => _handleDoubleTapLike(item),
                        ),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: _FeedBottomOverlay(
                            item: item,
                            isLiked: isLiked,
                            onToggleLike: () =>
                                widget.controller.toggleLike(item.id),
                            onShare: () => widget.controller.shareMedia(item),
                            onDelete: () => _confirmTrashItem(item),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              Positioned(
                top: topPadding + 12,
                left: 16,
                right: 16,
                child: Row(
                  children: <Widget>[
                    _FilterCapsuleBar(
                      selectedFilter: state.filterType,
                      onSelect: (type) {
                        widget.controller.setFilter(type);
                        if (_pageController.hasClients) {
                          _pageController.jumpToPage(0);
                        }
                        setState(() {
                          _currentPage = 0;
                        });
                      },
                    ),
                    const Spacer(),
                    ReliveBounceTap(
                      hapticsEnabled: widget.controller.isHapticsEnabled,
                      onTap: widget.onOpenLikes,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.reliveBlack.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppColors.reliveWhite.withValues(alpha: 0.2),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            const Icon(
                              Icons.favorite_rounded,
                              color: AppColors.reliveRed500,
                              size: 16,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${state.likedIds.length}',
                              style: const TextStyle(
                                color: AppColors.reliveWhite,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ReliveBounceTap(
                      hapticsEnabled: widget.controller.isHapticsEnabled,
                      onTap: _handleToggleMute,
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: AppColors.reliveBlack.withValues(alpha: 0.45),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.reliveWhite.withValues(alpha: 0.2),
                          ),
                        ),
                        child: Icon(
                          state.isMuted
                              ? Icons.volume_off_rounded
                              : Icons.volume_up_rounded,
                          color: AppColors.reliveWhite,
                          size: 19,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              IgnorePointer(
                child: AnimatedOpacity(
                  opacity: _showSoundToast ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 220),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Container(
                      margin: EdgeInsets.only(top: topPadding + 68),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.reliveBlack.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        state.isMuted
                            ? l10n.feedSoundMuted
                            : l10n.feedSoundUnmuted,
                        style: const TextStyle(
                          color: AppColors.reliveWhite,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              IgnorePointer(
                child: Center(
                  child: AnimatedScale(
                    scale: _showLikeHeartBurst ? 1.25 : 0.0,
                    duration: const Duration(milliseconds: 240),
                    curve: Curves.easeOutBack,
                    child: AnimatedOpacity(
                      opacity: _showLikeHeartBurst ? 0.92 : 0.0,
                      duration: const Duration(milliseconds: 220),
                      child: const Icon(
                        Icons.favorite_rounded,
                        color: AppColors.reliveRed500,
                        size: 92,
                      ),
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

class _FilterCapsuleBar extends StatelessWidget {
  const _FilterCapsuleBar({
    required this.selectedFilter,
    required this.onSelect,
  });

  final FeedFilterType selectedFilter;
  final ValueChanged<FeedFilterType> onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final options = <(FeedFilterType, String)>[
      (FeedFilterType.all, l10n.feedFilterAll),
      (FeedFilterType.live, l10n.feedFilterLive),
      (FeedFilterType.video, l10n.feedFilterVideo),
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.reliveBlack.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppColors.reliveWhite.withValues(alpha: 0.18),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: options.map((entry) {
          final isSelected = selectedFilter == entry.$1;
          return GestureDetector(
            onTap: () => onSelect(entry.$1),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.reliveWhite : Colors.transparent,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Text(
                entry.$2,
                style: TextStyle(
                  color: isSelected
                      ? AppColors.reliveBlack
                      : AppColors.reliveWhite.withValues(alpha: 0.85),
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                ),
              ),
            ),
          );
        }).toList(growable: false),
      ),
    );
  }
}

class _FeedBottomOverlay extends StatelessWidget {
  const _FeedBottomOverlay({
    required this.item,
    required this.isLiked,
    required this.onToggleLike,
    required this.onShare,
    required this.onDelete,
  });

  final MediaItem item;
  final bool isLiked;
  final VoidCallback onToggleLike;
  final VoidCallback onShare;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final dateText = DateFormat('yyyy.MM.dd').format(
      DateTime.fromMillisecondsSinceEpoch(item.dateAdded * 1000),
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 48, 16, 112),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            Colors.transparent,
            AppColors.reliveBlack.withValues(alpha: 0.78),
          ],
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.reliveWhite.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    item.isLivePhoto ? l10n.feedTagLive : l10n.feedTagVideo,
                    style: const TextStyle(
                      color: AppColors.reliveWhite,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  dateText,
                  style: const TextStyle(
                    color: AppColors.reliveWhite,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (item.bucketName.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 4),
                  Text(
                    item.bucketName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.reliveWhite.withValues(alpha: 0.72),
                      fontSize: 13,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              _FeedSideActionButton(
                icon: isLiked
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                iconColor:
                    isLiked ? AppColors.reliveRed500 : AppColors.reliveWhite,
                semanticsLabel: l10n.feedLike,
                onTap: onToggleLike,
              ),
              const SizedBox(height: 16),
              _FeedSideActionButton(
                icon: Icons.share_outlined,
                iconColor: AppColors.reliveWhite,
                semanticsLabel: l10n.feedShare,
                onTap: onShare,
              ),
              const SizedBox(height: 16),
              _FeedSideActionButton(
                icon: Icons.delete_outline_rounded,
                iconColor: AppColors.reliveWhite,
                semanticsLabel: l10n.feedDeleteButton,
                onTap: onDelete,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FeedSideActionButton extends StatelessWidget {
  const _FeedSideActionButton({
    required this.icon,
    required this.iconColor,
    required this.semanticsLabel,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String semanticsLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticsLabel,
      button: true,
      child: ReliveBounceTap(
        onTap: onTap,
        child: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: AppColors.reliveBlack.withValues(alpha: 0.42),
            shape: BoxShape.circle,
            border: Border.all(
              color: AppColors.reliveWhite.withValues(alpha: 0.2),
            ),
          ),
          child: Icon(icon, color: iconColor, size: 22),
        ),
      ),
    );
  }
}

class _FeedEmptyView extends StatelessWidget {
  const _FeedEmptyView({
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.slow_motion_video_rounded,
              color: AppColors.reliveWhite.withValues(alpha: 0.4),
              size: 56,
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(
                color: AppColors.reliveWhite,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: TextStyle(
                color: AppColors.reliveWhite.withValues(alpha: 0.65),
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
