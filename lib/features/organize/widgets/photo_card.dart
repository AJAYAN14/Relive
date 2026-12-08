import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/common/media_format_extensions.dart';
import '../../../core/model/media_item.dart';
import '../../../core/model/relive_result.dart';
import '../../../core/theme/app_colors.dart';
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
    final item = _exifItem ?? widget.item;
    final shouldPlayMotion = widget.isTopCard && !widget.isExpanded;

    final staticThumbnail = ReliveThumbnail(
      cacheKey: 'organize_card_${item.id}',
      cacheWidth: 1080,
      cacheHeight: 1680,
      fit: item.isVideo ? BoxFit.cover : BoxFit.contain,
      placeholderColor: AppColors.reliveGray100,
      loader: _loadCardThumbnail,
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: ColoredBox(
        color: AppColors.reliveGray100,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            if (item.isVideo) ...<Widget>[
              if (shouldPlayMotion)
                ReliveVideoPlayer(
                  sourceKey: 'organize_video_${item.id}',
                  resolvePlayableUri: () =>
                      widget.controller.resolvePlayableVideo(item),
                  isMuted: _isMuted,
                  shouldPlay: true,
                  fit: BoxFit.cover,
                  placeholder: staticThumbnail,
                )
              else ...<Widget>[
                staticThumbnail,
                Center(
                  child: Icon(
                    Icons.play_circle_outline_rounded,
                    size: 48,
                    color: AppColors.reliveBlack.withValues(alpha: 0.5),
                  ),
                ),
              ],
            ] else if (item.isLivePhoto) ...<Widget>[
              if (shouldPlayMotion)
                ReliveVideoPlayer(
                  sourceKey: 'organize_live_${item.id}',
                  resolvePlayableUri: () =>
                      widget.controller.resolvePlayableVideo(item),
                  isMuted: _isMuted,
                  shouldPlay: true,
                  fit: BoxFit.contain,
                  placeholder: staticThumbnail,
                )
              else
                staticThumbnail,
            ] else
              staticThumbnail,

            if (item.isLivePhoto && !widget.isExpanded)
              Positioned(
                top: 16,
                left: widget.showActions ? 58 : 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.reliveWhite.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    l10n.organizeLiveBadge,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: AppColors.reliveBlack,
                    ),
                  ),
                ),
              ),

            if (widget.showActions &&
                !widget.isExpanded &&
                shouldPlayMotion &&
                (item.isVideo || item.isLivePhoto))
              Positioned(
                top: 16,
                right: 16,
                child: Semantics(
                  label: l10n.organizeActionMute,
                  button: true,
                  child: ReliveBounceTap(
                    hapticsEnabled: widget.controller.isHapticsEnabled,
                    onTap: () {
                      setState(() {
                        _isMuted = !_isMuted;
                      });
                    },
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.reliveBlack.withValues(alpha: 0.25),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.reliveWhite.withValues(alpha: 0.2),
                        ),
                      ),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),
                        transitionBuilder: (child, anim) => ScaleTransition(
                          scale: anim,
                          child: child,
                        ),
                        child: Icon(
                          _isMuted
                              ? Icons.volume_off_outlined
                              : Icons.volume_up_outlined,
                          key: ValueKey<bool>(_isMuted),
                          color: AppColors.reliveWhite,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

            if (widget.showActions && !widget.isExpanded)
              Positioned(
                top: 16,
                left: 16,
                child: Semantics(
                  label: l10n.organizeActionInfo,
                  button: true,
                  child: ReliveBounceTap(
                    hapticsEnabled: widget.controller.isHapticsEnabled,
                    onTap: () {
                      _loadExifIfNeeded();
                      widget.onToggleExpand?.call();
                    },
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: AppColors.reliveBlack.withValues(alpha: 0.25),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.reliveWhite.withValues(alpha: 0.2),
                        ),
                      ),
                      child: const Icon(
                        Icons.info_outline_rounded,
                        color: AppColors.reliveWhite,
                        size: 18,
                      ),
                    ),
                  ),
                ),
              ),

            AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              transitionBuilder: (child, animation) => SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 1),
                  end: Offset.zero,
                ).animate(
                  CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOutCubic,
                  ),
                ),
                child: FadeTransition(opacity: animation, child: child),
              ),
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
    final dateText = DateFormat('yyyy.MM.dd').format(
      DateTime.fromMillisecondsSinceEpoch(item.dateAdded * 1000),
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {},
      child: ColoredBox(
        color: AppColors.reliveWhite.withValues(alpha: 0.96),
        child: Stack(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 44),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Text(
                    dateText,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 13,
                      color: AppColors.reliveBlack.withValues(alpha: 0.45),
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 18),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 260),
                    child: Text(
                      item.displayName,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'serif',
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: AppColors.reliveBlack,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.organizeExifFilename,
                    style: TextStyle(
                      fontSize: 10,
                      color: AppColors.reliveBlack.withValues(alpha: 0.4),
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 24),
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
                  const SizedBox(height: 18),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: _ExifItemBox(
                          icon: Icons.photo_camera_outlined,
                          value: item.camera.isNotEmpty ? item.camera : '--',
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
                  const SizedBox(height: 18),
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
                          value: item.shutter.isNotEmpty ? item.shutter : '--',
                          label: l10n.organizeExifShutter,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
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
                          value:
                              item.aperture.isNotEmpty ? item.aperture : '--',
                          label: l10n.organizeExifAperture,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Positioned(
              bottom: 20,
              right: 20,
              child: Semantics(
                label: l10n.organizeActionClose,
                button: true,
                child: ReliveBounceTap(
                  onTap: onClose,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.reliveBlack.withValues(alpha: 0.05),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.close_rounded,
                      color: AppColors.reliveBlack.withValues(alpha: 0.6),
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
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(
          icon,
          size: 22,
          color: AppColors.reliveBlack.withValues(alpha: 0.75),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontFamily: 'serif',
            fontSize: 13,
            color: AppColors.reliveBlack,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: AppColors.reliveBlack.withValues(alpha: 0.4),
            letterSpacing: 1,
          ),
        ),
      ],
    );
  }
}
