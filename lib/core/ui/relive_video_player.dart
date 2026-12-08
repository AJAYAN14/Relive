import 'dart:developer' as developer;
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

/// 基于官方 `video_player` 封装的轻量视频与实况播放组件。
class ReliveVideoPlayer extends StatefulWidget {
  /// 创建一个视频/实况播放组件。
  const ReliveVideoPlayer({
    required this.sourceKey,
    required this.resolvePlayableUri,
    super.key,
    this.isMuted = true,
    this.shouldPlay = true,
    this.fit = BoxFit.cover,
    this.looping = true,
    this.placeholder,
  });

  /// 唯一标识当前播放源的键值，变化时将重建底层播放控制器。
  final String sourceKey;

  /// 解析当前媒体可直接播放的 URI（例如 `content://` 或 `file://`）回调。
  final Future<String?> Function() resolvePlayableUri;

  /// 是否静音播放。
  final bool isMuted;

  /// 当前是否允许播放；为 false 时自动暂停释放解码压力。
  final bool shouldPlay;

  /// 视频画面填充裁剪模式。
  final BoxFit fit;

  /// 是否开启循环播放。
  final bool looping;

  /// 视频尚未就绪时展示的底图占位组件。
  final Widget? placeholder;

  @override
  State<ReliveVideoPlayer> createState() => _ReliveVideoPlayerState();
}

class _ReliveVideoPlayerState extends State<ReliveVideoPlayer>
    with WidgetsBindingObserver {
  VideoPlayerController? _controller;
  int _initEpoch = 0;
  bool _isReady = false;
  bool _isDisposed = false;
  bool _isInitializing = false;
  late bool _isAppForeground;

  bool get _effectiveShouldPlay => widget.shouldPlay && _isAppForeground;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _isAppForeground =
        lifecycle == null || lifecycle == AppLifecycleState.resumed;
    if (_effectiveShouldPlay) {
      _initializeController();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final nextForeground = state == AppLifecycleState.resumed;
    if (nextForeground == _isAppForeground) {
      return;
    }
    _isAppForeground = nextForeground;
    _syncPlayback();
  }

  @override
  void didUpdateWidget(covariant ReliveVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.sourceKey != oldWidget.sourceKey) {
      _disposeCurrentController();
      if (_effectiveShouldPlay) {
        _initializeController();
      }
      return;
    }

    final controller = _controller;
    if (controller == null) {
      if (_effectiveShouldPlay && !_isInitializing) {
        _initializeController();
      }
      return;
    }

    if (widget.isMuted != oldWidget.isMuted && _isReady) {
      controller.setVolume(widget.isMuted ? 0.0 : 1.0);
    }

    if (widget.shouldPlay != oldWidget.shouldPlay) {
      _syncPlayback();
    }
  }

  void _syncPlayback() {
    final controller = _controller;
    if (controller == null) {
      if (_effectiveShouldPlay && !_isInitializing) {
        _initializeController();
      }
      return;
    }
    if (!_isReady) {
      return;
    }
    if (_effectiveShouldPlay) {
      controller.play();
    } else {
      controller.pause();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _isDisposed = true;
    _initEpoch++;
    _controller?.dispose();
    _controller = null;
    super.dispose();
  }

  void _disposeCurrentController() {
    _initEpoch++;
    _isReady = false;
    _isInitializing = false;
    final current = _controller;
    _controller = null;
    current?.dispose();
  }

  Future<void> _initializeController() async {
    final epoch = ++_initEpoch;
    _isInitializing = true;
    try {
      final rawUri = await widget.resolvePlayableUri();
      if (_isDisposed || !mounted || epoch != _initEpoch) {
        return;
      }
      if (rawUri == null || rawUri.trim().isEmpty) {
        return;
      }

      final controller = _buildController(rawUri.trim());
      await controller.initialize();

      if (_isDisposed || !mounted || epoch != _initEpoch) {
        await controller.dispose();
        return;
      }

      await controller.setLooping(widget.looping);
      await controller.setVolume(widget.isMuted ? 0.0 : 1.0);
      if (_effectiveShouldPlay) {
        await controller.play();
        if (!_effectiveShouldPlay) {
          await controller.pause();
        }
      }

      if (_isDisposed || !mounted || epoch != _initEpoch) {
        await controller.dispose();
        return;
      }

      setState(() {
        _controller = controller;
        _isReady = true;
      });
    } on Object catch (error, stackTrace) {
      developer.log(
        '初始化视频播放器失败: ${widget.sourceKey}',
        name: 'ReliveVideoPlayer',
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      if (epoch == _initEpoch) {
        _isInitializing = false;
      }
    }
  }

  VideoPlayerController _buildController(String rawUri) {
    final parsed = Uri.tryParse(rawUri);
    if (parsed != null && parsed.scheme == 'content') {
      return VideoPlayerController.contentUri(parsed);
    }
    if (parsed != null && parsed.scheme == 'file') {
      return VideoPlayerController.file(File.fromUri(parsed));
    }
    if (rawUri.startsWith('/')) {
      return VideoPlayerController.file(File(rawUri));
    }
    if (parsed != null && (parsed.scheme == 'http' || parsed.scheme == 'https')) {
      return VideoPlayerController.networkUrl(parsed);
    }
    return VideoPlayerController.contentUri(Uri.parse(rawUri));
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final videoSize = controller?.value.size ?? Size.zero;
    final canRenderVideo =
        _isReady &&
        controller != null &&
        controller.value.isInitialized &&
        videoSize.width > 0 &&
        videoSize.height > 0;

    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        if (widget.placeholder != null) widget.placeholder!,
        if (canRenderVideo)
          AnimatedOpacity(
            opacity: 1.0,
            duration: const Duration(milliseconds: 180),
            child: FittedBox(
              fit: widget.fit,
              clipBehavior: Clip.hardEdge,
              child: SizedBox(
                width: videoSize.width,
                height: videoSize.height,
                child: VideoPlayer(controller),
              ),
            ),
          ),
      ],
    );
  }
}
