import 'dart:collection';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'relive_skeleton_loader.dart';

/// 带有限容量 LRU 内存缓存的异步媒体缩略图组件。
class ReliveThumbnail extends StatefulWidget {
  /// 创建一个媒体缩略图组件。
  const ReliveThumbnail({
    required this.cacheKey,
    required this.loader,
    super.key,
    this.cacheWidth,
    this.cacheHeight,
    this.borderRadius,
    this.fit = BoxFit.cover,
    this.placeholderColor,
    this.semanticsLabel,
  });

  /// 全局内存缓存键值，须唯一对应资源与尺寸。
  final String cacheKey;

  /// 异步读取压缩后缩略图字节数据的回调。
  final Future<Uint8List?> Function() loader;

  /// 图像解码目标宽度（逻辑/像素约束）。
  final int? cacheWidth;

  /// 图像解码目标高度（逻辑/像素约束）。
  final int? cacheHeight;

  /// 圆角裁剪半径。
  final BorderRadiusGeometry? borderRadius;

  /// 图片填充裁剪模式。
  final BoxFit fit;

  /// 占位底色。
  final Color? placeholderColor;

  /// 无障碍语义标签。
  final String? semanticsLabel;

  /// 清空全局缩略图内存缓存。
  static void clearMemoryCache() {
    _ThumbnailMemoryCache.clear();
  }

  @override
  State<ReliveThumbnail> createState() => _ReliveThumbnailState();
}

class _ReliveThumbnailState extends State<ReliveThumbnail> {
  Uint8List? _bytes;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadThumbnail();
  }

  @override
  void didUpdateWidget(covariant ReliveThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.cacheKey != oldWidget.cacheKey) {
      _loadThumbnail();
    }
  }

  Future<void> _loadThumbnail() async {
    final targetKey = widget.cacheKey;
    final cached = _ThumbnailMemoryCache.get(targetKey);
    if (cached != null) {
      if (mounted) {
        setState(() {
          _bytes = cached;
          _isLoading = false;
        });
      }
      return;
    }

    if (mounted) {
      setState(() {
        _bytes = null;
        _isLoading = true;
      });
    }

    final loaded = await widget.loader();
    if (!mounted || targetKey != widget.cacheKey) {
      return;
    }

    if (loaded != null && loaded.isNotEmpty) {
      _ThumbnailMemoryCache.put(targetKey, loaded);
    }

    setState(() {
      _bytes = (loaded != null && loaded.isNotEmpty) ? loaded : null;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final fallbackColor = widget.placeholderColor ?? AppColors.reliveGray200;
    Widget content;

    if (_bytes != null) {
      content = Image.memory(
        _bytes!,
        fit: widget.fit,
        cacheWidth: widget.cacheWidth,
        cacheHeight: widget.cacheHeight,
        semanticLabel: widget.semanticsLabel,
        gaplessPlayback: true,
      );
    } else if (_isLoading) {
      content = ReliveSkeletonLoader(
        baseColor: fallbackColor.withValues(alpha: 0.45),
      );
    } else {
      content = ColoredBox(color: fallbackColor);
    }

    if (widget.borderRadius != null) {
      return ClipRRect(
        borderRadius: widget.borderRadius!,
        child: content,
      );
    }
    return content;
  }
}

abstract final class _ThumbnailMemoryCache {
  static const int _maxEntries = 120;
  static final LinkedHashMap<String, Uint8List> _entries =
      LinkedHashMap<String, Uint8List>();

  static Uint8List? get(String key) {
    final value = _entries.remove(key);
    if (value != null) {
      _entries[key] = value;
    }
    return value;
  }

  static void put(String key, Uint8List value) {
    _entries.remove(key);
    _entries[key] = value;
    while (_entries.length > _maxEntries) {
      _entries.remove(_entries.keys.first);
    }
  }

  static void clear() {
    _entries.clear();
  }
}
