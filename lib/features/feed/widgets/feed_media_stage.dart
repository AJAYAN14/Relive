import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/model/media_item.dart';
import '../../../core/model/relive_result.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/relive_thumbnail.dart';
import '../../../core/ui/relive_video_player.dart';
import '../feed_controller.dart';

/// 沉浸式单页媒体舞台，提供低开销弥散底图、300ms 防卡顿延迟启播与点击暂停交互。
class FeedMediaStage extends StatefulWidget {
  /// 创建一个沉浸式媒体展示舞台。
  const FeedMediaStage({
    required this.item,
    required this.controller,
    required this.isActivePage,
    required this.isMuted,
    super.key,
    this.onTap,
    this.onDoubleTap,
  });

  /// 当前要展示的媒体项。
  final MediaItem item;

  /// 回顾控制器，用于按需读取缩略图和解析视频地址。
  final FeedController controller;

  /// 当前是否处于用户可见的活跃页面。
  final bool isActivePage;

  /// 是否处于静音状态。
  final bool isMuted;

  /// 单击屏幕回调。
  final VoidCallback? onTap;

  /// 双击屏幕回调（通常用于快速点赞）。
  final VoidCallback? onDoubleTap;

  @override
  State<FeedMediaStage> createState() => _FeedMediaStageState();
}

class _FeedMediaStageState extends State<FeedMediaStage> {
  Timer? _playDelayTimer;
  bool _allowDelayedPlay = false;
  bool _isManuallyPaused = false;

  @override
  void initState() {
    super.initState();
    _schedulePlaybackIfActive();
  }

  @override
  void didUpdateWidget(covariant FeedMediaStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.item.id != oldWidget.item.id) {
      _isManuallyPaused = false;
      _allowDelayedPlay = false;
      _schedulePlaybackIfActive();
      return;
    }
    if (widget.isActivePage != oldWidget.isActivePage) {
      if (widget.isActivePage) {
        _schedulePlaybackIfActive();
      } else {
        _playDelayTimer?.cancel();
        _allowDelayedPlay = false;
        _isManuallyPaused = false;
      }
    }
  }

  @override
  void dispose() {
    _playDelayTimer?.cancel();
    super.dispose();
  }

  void _schedulePlaybackIfActive() {
    _playDelayTimer?.cancel();
    if (!widget.isActivePage) {
      return;
    }
    _playDelayTimer = Timer(const Duration(milliseconds: 300), () {
      if (mounted && widget.isActivePage) {
        setState(() {
          _allowDelayedPlay = true;
        });
      }
    });
  }

  void _handleTap() {
    if (widget.item.isVideo || widget.item.isLivePhoto) {
      setState(() {
        _isManuallyPaused = !_isManuallyPaused;
      });
    }
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final item = widget.item;
    final shouldPlay =
        widget.isActivePage && _allowDelayedPlay && !_isManuallyPaused;

    final ambientBackdrop = Stack(
      fit: StackFit.expand,
      children: <Widget>[
        ReliveThumbnail(
          cacheKey: 'feed_bg_${item.id}',
          cacheWidth: 96,
          cacheHeight: 160,
          fit: BoxFit.cover,
          placeholderColor: AppColors.reliveCanvasDark,
          loader: () async {
            final result = await widget.controller.fileOperationService
                .loadThumbnail(item: item, width: 96, height: 160);
            return switch (result) {
              ReliveSuccess<dynamic>(:final value) => value,
              ReliveFailure<dynamic>() => null,
            };
          },
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[
                Colors.black.withValues(alpha: 0.72),
                Colors.black.withValues(alpha: 0.54),
                Colors.black.withValues(alpha: 0.85),
              ],
            ),
          ),
        ),
      ],
    );

    final mainThumbnail = ReliveThumbnail(
      cacheKey: 'feed_fg_${item.id}',
      cacheWidth: 1080,
      cacheHeight: 1920,
      fit: BoxFit.contain,
      placeholderColor: Colors.transparent,
      loader: () async {
        final result = await widget.controller.fileOperationService
            .loadThumbnail(item: item, width: 1080, height: 1920);
        return switch (result) {
          ReliveSuccess<dynamic>(:final value) => value,
          ReliveFailure<dynamic>() => null,
        };
      },
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _handleTap,
      onDoubleTap: widget.onDoubleTap,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          ambientBackdrop,
          if (item.isVideo || item.isLivePhoto)
            ReliveVideoPlayer(
              sourceKey: 'feed_video_${item.id}',
              resolvePlayableUri: () =>
                  widget.controller.resolvePlayableVideo(item),
              isMuted: widget.isMuted,
              shouldPlay: shouldPlay,
              fit: BoxFit.contain,
              placeholder: mainThumbnail,
            )
          else
            mainThumbnail,
          if (_isManuallyPaused && (item.isVideo || item.isLivePhoto))
            Center(
              child: Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: semantic.scrim,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.25),
                  ),
                ),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  color: Colors.white,
                  size: 40,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
