import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/common/media_format_extensions.dart';
import '../../../core/model/media_item.dart';
import '../../../core/model/relive_result.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/ui/relive_bounce_tap.dart';
import '../../../core/ui/relive_thumbnail.dart';
import '../../../core/ui/relive_video_player.dart';
import '../organize_controller.dart';

/// 单张相册整理卡片组件，封装图片/视频/实况渲染、静音切换及 EXIF 详情面板。
class PhotoCard extends StatefulWidget {
  /// 创建一个整理媒体卡片组件。
  const PhotoCard({
    required this.item,
    required this.controller,
    super.key,
    this.isTopCard = true,
    this.isViewportActive = true,
    this.isExpanded = false,
    this.showActions = true,
    this.onToggleExpand,
  });

  /// 媒体数据项。
  final MediaItem item;

  /// 整理模块控制器，用于读取缩略图、EXIF 与解析视频流。
  final OrganizeController controller;

  /// 是否为当前卡片堆最顶层卡片。
  final bool isTopCard;

  /// 当前整理视口是否处于可见激活状态（非切页、无浮层遮挡）。
  final bool isViewportActive;

  /// EXIF 信息覆盖层是否处于展开状态。
  final bool isExpanded;

  /// 是否显示 Info 与静音辅助按钮。
  final bool showActions;

  /// 点击切换 EXIF 详情面板回调。
  final VoidCallback? onToggleExpand;

  @override
  State<PhotoCard> createState() => _PhotoCardState();
}

class _PhotoCardState extends State<PhotoCard> {
  late bool _isMuted;
  MediaItem? _exifItem;
  bool _exifLoading = false;

  @override
  void initState() {
    super.initState();
    _isMuted = widget.controller.muteVideos;
    _loadExifIfNeeded();
  }

  @override
  void didUpdateWidget(covariant PhotoCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.item.id != oldWidget.item.id) {
      _exifItem = null;
      _exifLoading = false;
      _isMuted = widget.controller.muteVideos;
      _loadExifIfNeeded();
    } else if (widget.isExpanded && !oldWidget.isExpanded) {
      _loadExifIfNeeded();
    }
  }

  void _loadExifIfNeeded() {
    if (!widget.item.isPhoto || _exifLoading || _exifItem != null) {
      return;
    }
    if (!widget.isTopCard && !widget.isExpanded) {
      return;
    }
    _exifLoading = true;
    widget.controller.loadExif(widget.item).then((updated) {
      if (mounted && updated.id == widget.item.id) {
        setState(() {
          _exifItem = updated;
          _exifLoading = false;
        });
      }
    });
  }

  Future<Uint8List?> _loadCardThumbnail() async {
    final result = await widget.controller.fileOperationService.loadThumbnail(
      item: widget.item,
      width: 1080,
      height: 1680,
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
    final item = _exifItem ?? widget.item;
    final canMountMotion = widget.isTopCard && !widget.isExpanded;
    final shouldPlayMotion = canMountMotion && widget.isViewportActive;
    final switchDuration = AppMotion.resolveDuration(context, AppMotion.medium);
    final iconSwitchDuration =
        AppMotion.resolveDuration(context, AppMotion.fast);

    final staticThumbnail = ReliveThumbnail(
      cacheKey: 'organize_card_${item.id}',
      cacheWidth: 1080,
      cacheHeight: 1680,
      fit: item.isVideo ? BoxFit.cover : BoxFit.contain,
      placeholderColor: semantic.surfaceMuted,
      loader: _loadCardThumbnail,
    );

    return ClipRRect(
      borderRadius: AppRadius.mdAll,
      child: ColoredBox(
        color: semantic.surfaceMuted,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            if (item.isVideo) ...<Widget>[
              if (canMountMotion)
                ReliveVideoPlayer(
                  sourceKey: 'organize_video_${item.id}',
                  resolvePlayableUri: () =>
                      widget.controller.resolvePlayableVideo(item),
                  isMuted: _isMuted,
                  shouldPlay: shouldPlayMotion,
                  fit: BoxFit.cover,
                  placeholder: staticThumbnail,
                )
              else ...<Widget>[
                staticThumbnail,
                Center(
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: semantic.scrim,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.play_arrow_rounded,
                      size: 36,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ] else if (item.isLivePhoto) ...<Widget>[
              if (canMountMotion)
                ReliveVideoPlayer(
                  sourceKey: 'organize_live_${item.id}',
                  resolvePlayableUri: () =>
                      widget.controller.resolvePlayableVideo(item),
                  isMuted: _isMuted,
                  shouldPlay: shouldPlayMotion,
                  fit: BoxFit.contain,
                  placeholder: staticThumbnail,
                )
              else
                staticThumbnail,
            ] else
              staticThumbnail,

            if (item.isLivePhoto && !widget.isExpanded)
              PositionedDirectional(
                top: AppSpacing.md,
                start: widget.showActions ? 62 : AppSpacing.md,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: AppSpacing.xxs,
                  ),
                  decoration: BoxDecoration(
                    color: semantic.scrim,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    l10n.organizeLiveBadge,
                    style: textTheme.labelMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),

            if (widget.showActions &&
                !widget.isExpanded &&
                shouldPlayMotion &&
                (item.isVideo || item.isLivePhoto))
              PositionedDirectional(
                top: AppSpacing.sm,
                end: AppSpacing.sm,
                child: Semantics(
                  label: l10n.organizeActionMute,
                  button: true,
                  toggled: _isMuted,
                  child: ReliveBounceTap(
                    hapticsEnabled: widget.controller.isHapticsEnabled,
                    focusBorderRadius:
                        const BorderRadius.all(Radius.circular(AppRadius.pill)),
                    onTap: () {
                      setState(() {
                        _isMuted = !_isMuted;
                      });
                    },
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: Center(
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: semantic.scrim,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.22),
                            ),
                          ),
                          child: AnimatedSwitcher(
                            duration: iconSwitchDuration,
                            transitionBuilder: (child, anim) => ScaleTransition(
                              scale: anim,
                              child: child,
                            ),
                            child: Icon(
                              _isMuted
                                  ? Icons.volume_off_outlined
                                  : Icons.volume_up_outlined,
                              key: ValueKey<bool>(_isMuted),
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

            if (widget.showActions && !widget.isExpanded)
              PositionedDirectional(
                top: AppSpacing.sm,
                end: (shouldPlayMotion && (item.isVideo || item.isLivePhoto))
                    ? AppSpacing.sm + 44
                    : AppSpacing.sm,
                child: Semantics(
                  label: l10n.organizeActionShare,
                  button: true,
                  child: ReliveBounceTap(
                    hapticsEnabled: widget.controller.isHapticsEnabled,
                    focusBorderRadius:
                        const BorderRadius.all(Radius.circular(AppRadius.pill)),
                    onTap: () => widget.controller.shareMedia(item),
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: Center(
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: semantic.scrim,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.22),
                            ),
                          ),
                          child: const Icon(
                            Icons.share_outlined,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

            if (widget.showActions && !widget.isExpanded)
              PositionedDirectional(
                top: AppSpacing.sm,
                start: AppSpacing.sm,
                child: Semantics(
                  label: l10n.organizeActionInfo,
                  button: true,
                  child: ReliveBounceTap(
                    hapticsEnabled: widget.controller.isHapticsEnabled,
                    focusBorderRadius:
                        const BorderRadius.all(Radius.circular(AppRadius.pill)),
                    onTap: () {
                      _loadExifIfNeeded();
                      widget.onToggleExpand?.call();
                    },
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: Center(
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: semantic.scrim,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.22),
                            ),
                          ),
                          child: const Icon(
                            Icons.info_outline_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

            AnimatedSwitcher(
              duration: switchDuration,
              transitionBuilder: (child, animation) {
                if (switchDuration == Duration.zero) {
                  return child;
                }
                return SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 1),
                    end: Offset.zero,
                  ).animate(
                    CurvedAnimation(
                      parent: animation,
                      curve: AppMotion.standardCurve,
                    ),
                  ),
                  child: FadeTransition(opacity: animation, child: child),
                );
              },
              child: widget.isExpanded
                  ? _ExifDetailOverlay(
                      key: ValueKey<String>('exif_${item.id}'),
                      item: item,
                      onClose: widget.onToggleExpand ?? () {},
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExifDetailOverlay extends StatelessWidget {
  const _ExifDetailOverlay({
    required this.item,
    required this.onClose,
    super.key,
  });

  final MediaItem item;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final localeName = Localizations.localeOf(context).toLanguageTag();
    final dateText = DateFormat.yMMMd(localeName).format(
      DateTime.fromMillisecondsSinceEpoch(item.dateAdded * 1000),
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {},
      child: ColoredBox(
        color: semantic.surfaceElevated.withValues(alpha: 0.97),
        child: Column(
          children: <Widget>[
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.xl,
                      AppSpacing.xl,
                      AppSpacing.xl,
                      AppSpacing.sm,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight - AppSpacing.xl,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Text(
                            dateText,
                            style: AppTypography.tabular(
                              textTheme.bodySmall?.copyWith(
                                color: semantic.textSecondary,
                                letterSpacing: 1,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Tooltip(
                            message: item.displayName,
                            child: Text(
                              item.displayName,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.titleMedium?.copyWith(
                                color: semantic.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xxs),
                          Text(
                            l10n.organizeExifFilename,
                            style: textTheme.labelMedium?.copyWith(
                              color: semantic.textSecondary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xl),
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: _ExifItemBox(
                                  icon: Icons.image_outlined,
                                  value: item.resolution.isNotEmpty
                                      ? item.resolution
                                      : '--',
                                  label: l10n.organizeExifResolution,
                                ),
                              ),
                              Expanded(
                                child: _ExifItemBox(
                                  icon: Icons.save_outlined,
                                  value: item.size.toFormattedFileSize(),
                                  label: l10n.organizeExifSize,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: _ExifItemBox(
                                  icon: Icons.photo_camera_outlined,
                                  value: item.camera.isNotEmpty
                                      ? item.camera
                                      : '--',
                                  label: l10n.organizeExifCamera,
                                ),
                              ),
                              Expanded(
                                child: _ExifItemBox(
                                  icon: Icons.location_on_outlined,
                                  value: item.location.isNotEmpty
                                      ? item.location
                                      : l10n.organizeExifUnknownLocation,
                                  label: l10n.organizeExifLocation,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: _ExifItemBox(
                                  icon: Icons.iso_outlined,
                                  value: item.iso.isNotEmpty ? item.iso : '--',
                                  label: l10n.organizeExifIso,
                                ),
                              ),
                              Expanded(
                                child: _ExifItemBox(
                                  icon: Icons.timer_outlined,
                                  value: item.shutter.isNotEmpty
                                      ? item.shutter
                                      : '--',
                                  label: l10n.organizeExifShutter,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: _ExifItemBox(
                                  icon: Icons.camera_outlined,
                                  value: item.focalLength.isNotEmpty
                                      ? item.focalLength
                                      : '--',
                                  label: l10n.organizeExifFocal,
                                ),
                              ),
                              Expanded(
                                child: _ExifItemBox(
                                  icon: Icons.camera_alt_outlined,
                                  value: item.aperture.isNotEmpty
                                      ? item.aperture
                                      : '--',
                                  label: l10n.organizeExifAperture,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                0,
                AppSpacing.md,
                AppSpacing.md,
              ),
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: ReliveBounceTap(
                  semanticsButton: true,
                  semanticsLabel: l10n.organizeActionClose,
                  focusBorderRadius:
                      const BorderRadius.all(Radius.circular(AppRadius.pill)),
                  onTap: onClose,
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: Center(
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: semantic.surfaceMuted,
                          shape: BoxShape.circle,
                          border: Border.all(color: semantic.borderSubtle),
                        ),
                        child: Icon(
                          Icons.close_rounded,
                          size: 20,
                          color: semantic.textPrimary,
                        ),
                      ),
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

class _ExifItemBox extends StatelessWidget {
  const _ExifItemBox({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    return Tooltip(
      message: value,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 20, color: semantic.textSecondary),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppTypography.tabular(
              textTheme.bodySmall?.copyWith(
                color: semantic.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.labelMedium?.copyWith(
              color: semantic.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
