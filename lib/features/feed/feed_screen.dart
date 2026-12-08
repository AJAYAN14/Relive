import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/model/media_item.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/ui/relive_bounce_tap.dart';
import '../../../core/ui/relive_button.dart';
import '../../../core/ui/relive_responsive_scaffold.dart';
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
    this.onOpenTrash,
  });

  /// 回顾控制器。
  final FeedController controller;

  /// 点击喜欢入口时的路由回调。
  final VoidCallback onOpenLikes;

  /// 当前是否处于底部导航激活页签，非激活时暂停视频。
  final bool isActiveTab;

  /// 点击待删废纸篓入口时的回调。
  final VoidCallback? onOpenTrash;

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
    final semantic = context.semanticColors;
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
              child: Text(l10n.feedDeleteButton),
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
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final topPadding = MediaQuery.paddingOf(context).top;
    final animDuration = AppMotion.resolveDuration(context, AppMotion.fast);

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final state = widget.controller.state;
        final items = state.feedItems;
        final safePage =
            items.isEmpty ? 0 : _currentPage.clamp(0, items.length - 1);
        final pendingTrashCount =
            widget.controller.preferences.pendingTrashIds.length;

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light.copyWith(
            statusBarColor: Colors.transparent,
          ),
          child: Scaffold(
            backgroundColor: AppColors.reliveCanvasDark,
          body: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              if (state.isLoading && items.isEmpty)
                const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                )
              else if (items.isEmpty)
                _FeedEmptyView(
                  title: l10n.feedEmptyTitle,
                  subtitle: l10n.feedEmptySubtitle,
                  canResetFilter: state.filterType != FeedFilterType.all,
                  resetLabel: l10n.feedFilterAll,
                  onResetFilter: () =>
                      widget.controller.setFilter(FeedFilterType.all),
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
                          Colors.black.withValues(alpha: 0.62),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: topPadding + AppSpacing.sm,
                left: 0,
                right: 0,
                child: ReliveResponsiveContainer(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  child: Row(
                    children: <Widget>[
                      Flexible(
                        child: _FilterCapsuleBar(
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
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      if (pendingTrashCount > 0 && widget.onOpenTrash != null)
                        Padding(
                          padding:
                              const EdgeInsetsDirectional.only(end: AppSpacing.xs),
                          child: ReliveBounceTap(
                            hapticsEnabled: widget.controller.isHapticsEnabled,
                            semanticsButton: true,
                            semanticsLabel:
                                '${l10n.organizeViewTrash}: $pendingTrashCount',
                            focusBorderRadius: const BorderRadius.all(
                              Radius.circular(AppRadius.pill),
                            ),
                            onTap: widget.onOpenTrash!,
                            child: Container(
                              constraints: const BoxConstraints(minHeight: 44),
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.sm,
                                vertical: AppSpacing.xs,
                              ),
                              decoration: BoxDecoration(
                                color: semantic.dangerSoft
                                    .withValues(alpha: 0.92),
                                borderRadius:
                                    BorderRadius.circular(AppRadius.pill),
                                border: Border.all(
                                  color: semantic.danger.withValues(alpha: 0.4),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Icon(
                                    Icons.delete_outline_rounded,
                                    color: semantic.onDangerSoft,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '$pendingTrashCount',
                                    style: AppTypography.tabular(
                                      textTheme.labelLarge?.copyWith(
                                        color: semantic.onDangerSoft,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ReliveBounceTap(
                        hapticsEnabled: widget.controller.isHapticsEnabled,
                        semanticsButton: true,
                        semanticsLabel:
                            '${l10n.feedLikesTitle}: ${state.likedIds.length}',
                        focusBorderRadius: const BorderRadius.all(
                          Radius.circular(AppRadius.pill),
                        ),
                        onTap: widget.onOpenLikes,
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 44),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: semantic.scrim,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.22),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(
                                Icons.favorite_rounded,
                                color: semantic.danger,
                                size: 16,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '${state.likedIds.length}',
                                style: AppTypography.tabular(
                                  textTheme.labelLarge?.copyWith(
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      if (pendingTrashCount > 0 && widget.onOpenTrash != null)
                        Padding(
                          padding:
                              const EdgeInsetsDirectional.only(end: AppSpacing.xs),
                          child: ReliveBounceTap(
                            hapticsEnabled: widget.controller.isHapticsEnabled,
                            semanticsButton: true,
                            semanticsLabel:
                                '${l10n.organizeViewTrash}: $pendingTrashCount',
                            focusBorderRadius: const BorderRadius.all(
                              Radius.circular(AppRadius.pill),
                            ),
                            onTap: widget.onOpenTrash!,
                            child: Container(
                              constraints: const BoxConstraints(minHeight: 44),
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.sm,
                                vertical: AppSpacing.xs,
                              ),
                              decoration: BoxDecoration(
                                color: semantic.dangerSoft
                                    .withValues(alpha: 0.92),
                                borderRadius:
                                    BorderRadius.circular(AppRadius.pill),
                                border: Border.all(
                                  color: semantic.danger.withValues(alpha: 0.4),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Icon(
                                    Icons.delete_outline_rounded,
                                    color: semantic.onDangerSoft,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '$pendingTrashCount',
                                    style: AppTypography.tabular(
                                      textTheme.labelLarge?.copyWith(
                                        color: semantic.onDangerSoft,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ReliveBounceTap(
                        hapticsEnabled: widget.controller.isHapticsEnabled,
                        semanticsButton: true,
                        semanticsLabel: state.isMuted
                            ? l10n.feedSoundMuted
                            : l10n.feedSoundUnmuted,
                        focusBorderRadius: const BorderRadius.all(
                          Radius.circular(AppRadius.pill),
                        ),
                        onTap: _handleToggleMute,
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
                  ),
                ),
              ),
              IgnorePointer(
                child: AnimatedOpacity(
                  opacity: _showSoundToast ? 1.0 : 0.0,
                  duration: animDuration,
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Container(
                      margin: EdgeInsets.only(top: topPadding + 68),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        color: semantic.scrim,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.16),
                        ),
                      ),
                      child: Text(
                        state.isMuted
                            ? l10n.feedSoundMuted
                            : l10n.feedSoundUnmuted,
                        style: textTheme.labelLarge?.copyWith(
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              IgnorePointer(
                child: Center(
                  child: AnimatedScale(
                    scale: (_showLikeHeartBurst && !AppMotion.isReduced(context))
                        ? 1.2
                        : (_showLikeHeartBurst ? 1.0 : 0.0),
                    duration: animDuration,
                    curve: AppMotion.emphasizeCurve,
                    child: AnimatedOpacity(
                      opacity: _showLikeHeartBurst ? 0.92 : 0.0,
                      duration: animDuration,
                      child: Icon(
                        Icons.favorite_rounded,
                        color: semantic.danger,
                        size: 92,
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
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final animDuration = AppMotion.resolveDuration(context, AppMotion.fast);

    final options = <(FeedFilterType, String)>[
      (FeedFilterType.all, l10n.feedFilterAll),
      (FeedFilterType.live, l10n.feedFilterLive),
      (FeedFilterType.video, l10n.feedFilterVideo),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.xxs),
        decoration: BoxDecoration(
          color: semantic.scrim,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: options.map((entry) {
            final isSelected = selectedFilter == entry.$1;
            return ReliveBounceTap(
              semanticsButton: true,
              semanticsSelected: isSelected,
              semanticsLabel: entry.$2,
              focusBorderRadius:
                  const BorderRadius.all(Radius.circular(AppRadius.pill)),
              onTap: () => onSelect(entry.$1),
              child: AnimatedContainer(
                duration: animDuration,
                curve: AppMotion.standardCurve,
                constraints: const BoxConstraints(minHeight: 36),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                alignment: Alignment.center,
                child: Text(
                  entry.$2,
                  style: textTheme.labelLarge?.copyWith(
                    color: isSelected ? AppColors.reliveInkLight : Colors.white,
                    fontWeight:
                        isSelected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            );
          }).toList(growable: false),
        ),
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
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final localeName = Localizations.localeOf(context).toLanguageTag();
    final dateText = DateFormat.yMMMd(localeName).format(
      DateTime.fromMillisecondsSinceEpoch(item.dateAdded * 1000),
    );
    final bottomClearance = ReliveLayoutMetrics.bottomNavClearance(context);

    return Container(
      padding: EdgeInsets.only(top: AppSpacing.xxl, bottom: bottomClearance),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            Colors.transparent,
            Colors.black.withValues(alpha: 0.78),
          ],
        ),
      ),
      child: ReliveResponsiveContainer(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      item.isLivePhoto ? l10n.feedTagLive : l10n.feedTagVideo,
                      style: textTheme.labelMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    dateText,
                    style: AppTypography.tabular(
                      textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (item.bucketName.isNotEmpty) ...<Widget>[
                    const SizedBox(height: AppSpacing.xxs),
                    Tooltip(
                      message: item.bucketName,
                      child: Text(
                        item.bucketName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.78),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                _FeedSideActionButton(
                  icon: isLiked
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  iconColor: isLiked ? semantic.danger : Colors.white,
                  semanticsLabel: l10n.feedLike,
                  onTap: onToggleLike,
                ),
                const SizedBox(height: AppSpacing.md),
                _FeedSideActionButton(
                  icon: Icons.share_outlined,
                  iconColor: Colors.white,
                  semanticsLabel: l10n.feedShare,
                  onTap: onShare,
                ),
                const SizedBox(height: AppSpacing.md),
                _FeedSideActionButton(
                  icon: Icons.delete_outline_rounded,
                  iconColor: Colors.white,
                  semanticsLabel: l10n.feedDeleteButton,
                  onTap: onDelete,
                ),
              ],
            ),
          ],
        ),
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
    final semantic = context.semanticColors;
    return ReliveBounceTap(
      semanticsButton: true,
      semanticsLabel: semanticsLabel,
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
        child: Icon(icon, color: iconColor, size: 22),
      ),
    );
  }
}

class _FeedEmptyView extends StatelessWidget {
  const _FeedEmptyView({
    required this.title,
    required this.subtitle,
    required this.canResetFilter,
    required this.resetLabel,
    required this.onResetFilter,
  });

  final String title;
  final String subtitle;
  final bool canResetFilter;
  final String resetLabel;
  final VoidCallback onResetFilter;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;
    return Center(
      child: ReliveResponsiveContainer(
        maxWidth: AppBreakpoints.modalMaxWidth,
        alignment: Alignment.center,
        heightFactor: 1.0,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.slow_motion_video_rounded,
              color: Colors.white.withValues(alpha: 0.45),
              size: 56,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              title,
              style: textTheme.titleLarge?.copyWith(color: Colors.white),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              subtitle,
              style: textTheme.bodyMedium?.copyWith(
                color: Colors.white.withValues(alpha: 0.72),
              ),
              textAlign: TextAlign.center,
            ),
            if (canResetFilter) ...<Widget>[
              const SizedBox(height: AppSpacing.lg),
              ReliveButton(
                isPrimary: true,
                onTap: onResetFilter,
                child: Text(resetLabel),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
