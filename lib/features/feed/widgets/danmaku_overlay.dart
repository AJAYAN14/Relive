import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/theme/app_design_tokens.dart';

/// 喜欢详情页随记弹幕飘过层组件，遵循系统减弱动态效果设置并限制轨道安全区。
class DanmakuOverlay extends StatefulWidget {
  /// 创建弹幕展示层。
  const DanmakuOverlay({
    required this.mediaId,
    required this.comments,
    required this.avatarAssetPath,
    super.key,
    this.enabled = false,
  });

  /// 当前展示的媒体标识符，变更时重置轨道。
  final int mediaId;

  /// 该媒体对应的随记评论文本列表。
  final List<String> comments;

  /// 头像图片资产路径。
  final String avatarAssetPath;

  /// 是否允许播发弹幕。
  final bool enabled;

  @override
  State<DanmakuOverlay> createState() => _DanmakuOverlayState();
}

class _ActiveDanmaku {
  _ActiveDanmaku({
    required this.key,
    required this.text,
    required this.trackIndex,
    required this.durationMs,
  });

  final int key;
  final String text;
  final int trackIndex;
  final int durationMs;
}

class _DanmakuOverlayState extends State<DanmakuOverlay> {
  static const int _maxTrackCount = 5;

  final List<_ActiveDanmaku> _activeItems = <_ActiveDanmaku>[];
  final math.Random _random = math.Random();
  Timer? _dispatchTimer;
  int _seedCounter = 0;
  int _nextCommentIndex = 0;
  int _lastTrack = -1;
  bool _hasInit = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_hasInit) {
      _hasInit = true;
      _restartSchedule();
    }
  }

  @override
  void didUpdateWidget(covariant DanmakuOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.mediaId != oldWidget.mediaId ||
        widget.enabled != oldWidget.enabled ||
        widget.comments.length != oldWidget.comments.length) {
      _restartSchedule();
    }
  }

  @override
  void dispose() {
    _dispatchTimer?.cancel();
    super.dispose();
  }

  void _restartSchedule() {
    _dispatchTimer?.cancel();
    _activeItems.clear();
    _nextCommentIndex = 0;
    _lastTrack = -1;

    if (!widget.enabled ||
        widget.comments.isEmpty ||
        AppMotion.isReduced(context)) {
      if (mounted) {
        setState(() {});
      }
      return;
    }

    _spawnNext();

    final commentsCount = widget.comments.length;
    if (commentsCount == 1) {
      return;
    }

    _dispatchTimer = Timer.periodic(
      const Duration(milliseconds: 1600),
      (timer) {
        if (!mounted ||
            !widget.enabled ||
            widget.comments.isEmpty ||
            AppMotion.isReduced(context)) {
          timer.cancel();
          return;
        }
        if (commentsCount <= 3 && _nextCommentIndex >= commentsCount) {
          timer.cancel();
          return;
        }
        _spawnNext();
      },
    );
  }

  void _spawnNext() {
    if (widget.comments.isEmpty) {
      return;
    }
    final text = widget.comments[_nextCommentIndex % widget.comments.length];
    _nextCommentIndex++;

    var track = _random.nextInt(_maxTrackCount);
    if (track == _lastTrack) {
      track = (track + 1) % _maxTrackCount;
    }
    _lastTrack = track;

    final durationMs = 8000 + _random.nextInt(7001);
    final entry = _ActiveDanmaku(
      key: ++_seedCounter,
      text: text,
      trackIndex: track,
      durationMs: durationMs,
    );

    if (!mounted) {
      return;
    }
    setState(() {
      _activeItems.add(entry);
    });
  }

  void _removeCompleted(int itemKey) {
    if (!mounted) {
      return;
    }
    setState(() {
      _activeItems.removeWhere((item) => item.key == itemKey);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled ||
        _activeItems.isEmpty ||
        AppMotion.isReduced(context)) {
      return const SizedBox.shrink();
    }

    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final containerWidth = constraints.maxWidth;
          final containerHeight = constraints.maxHeight;
          final topBase = MediaQuery.paddingOf(context).top + 76;
          final safeBottomLimit = containerHeight - 220;
          final maxTracks = ((safeBottomLimit - topBase) / 44)
              .floor()
              .clamp(1, _maxTrackCount);

          return Stack(
            children: _activeItems.map((entry) {
              final safeTrack = entry.trackIndex % maxTracks;
              final topOffset = topBase + safeTrack * 44.0;
              return _DanmakuPillRunner(
                key: ValueKey<int>(entry.key),
                text: entry.text,
                avatarAssetPath: widget.avatarAssetPath,
                topOffset: topOffset,
                containerWidth: containerWidth,
                durationMs: entry.durationMs,
                onComplete: () => _removeCompleted(entry.key),
              );
            }).toList(growable: false),
          );
        },
      ),
    );
  }
}

class _DanmakuPillRunner extends StatefulWidget {
  const _DanmakuPillRunner({
    required this.text,
    required this.avatarAssetPath,
    required this.topOffset,
    required this.containerWidth,
    required this.durationMs,
    required this.onComplete,
    super.key,
  });

  final String text;
  final String avatarAssetPath;
  final double topOffset;
  final double containerWidth;
  final int durationMs;
  final VoidCallback onComplete;

  @override
  State<_DanmakuPillRunner> createState() => _DanmakuPillRunnerState();
}

class _DanmakuPillRunnerState extends State<_DanmakuPillRunner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: widget.durationMs),
    )
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          widget.onComplete();
        }
      })
      ..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    return Positioned(
      top: widget.topOffset,
      left: 0,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final startX = widget.containerWidth + 24;
          final endX = -(widget.containerWidth + 260);
          final dx = startX + (endX - startX) * _controller.value;
          return Transform.translate(
            offset: Offset(dx, 0),
            child: child,
          );
        },
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: 6,
          ),
          decoration: BoxDecoration(
            color: semantic.scrim,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.18),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ClipOval(
                child: Image.asset(
                  widget.avatarAssetPath,
                  width: 22,
                  height: 22,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: math.min(widget.containerWidth * 0.7, 360.0),
                ),
                child: Text(
                  widget.text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
