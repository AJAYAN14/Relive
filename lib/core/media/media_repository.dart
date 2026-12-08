import 'package:flutter/foundation.dart';

import '../model/media_item.dart';
import '../model/relive_result.dart';
import '../platform/media_library_channel.dart';

/// 全局共享媒体资产数据仓库。
class MediaRepository extends ChangeNotifier {
  /// 创建媒体仓库实例。
  MediaRepository(this._libraryService);

  final MediaLibraryPlatformService _libraryService;

  List<MediaItem> _items = const <MediaItem>[];
  bool _isInitialLoaded = false;
  bool _isLoading = false;
  ReliveException? _lastError;

  /// 当前已加载的不可变媒体列表视图。
  List<MediaItem> get items => List<MediaItem>.unmodifiable(_items);

  /// 是否已完成首次图库扫描加载。
  bool get isInitialLoaded => _isInitialLoaded;

  /// 当前是否正在刷新图库。
  bool get isLoading => _isLoading;

  /// 最近一次加载失败时的异常信息。
  ReliveException? get lastError => _lastError;

  /// 从平台媒体库异步刷新全部媒体数据。
  Future<ReliveResult<List<MediaItem>>> refresh() async {
    if (_isLoading) {
      return ReliveSuccess<List<MediaItem>>(items);
    }
    _isLoading = true;
    _lastError = null;
    notifyListeners();

    final result = await _libraryService.fetchAllMedia();
    _isLoading = false;
    _isInitialLoaded = true;

    switch (result) {
      case ReliveSuccess<List<MediaItem>>(:final value):
        _items = List<MediaItem>.unmodifiable(value);
        notifyListeners();
        return ReliveSuccess<List<MediaItem>>(items);
      case ReliveFailure<List<MediaItem>>(:final exception):
        _lastError = exception;
        notifyListeners();
        return ReliveFailure<List<MediaItem>>(exception);
    }
  }

  /// 按需加载并回填指定媒体的 EXIF 拍摄元数据。
  Future<ReliveResult<MediaItem>> loadExif(MediaItem item) async {
    if (!item.isPhoto) {
      return ReliveSuccess<MediaItem>(item);
    }
    final result = await _libraryService.loadExif(item);
    if (result case ReliveSuccess<MediaItem>(:final value)) {
      final index = _items.indexWhere((element) => element.id == value.id);
      if (index != -1 && _items[index] != value) {
        final updated = List<MediaItem>.of(_items);
        updated[index] = value;
        _items = List<MediaItem>.unmodifiable(updated);
        notifyListeners();
      }
    }
    return result;
  }

  /// 全量替换内存媒体列表状态。
  void updateMediaList(List<MediaItem> newList) {
    _items = List<MediaItem>.unmodifiable(newList);
    notifyListeners();
  }

  /// 从内存列表中移除指定标识符集合的媒体。
  void removeMediaItems(Set<int> ids) {
    if (ids.isEmpty) {
      return;
    }
    final filtered =
        _items.where((item) => !ids.contains(item.id)).toList(growable: false);
    if (filtered.length != _items.length) {
      _items = List<MediaItem>.unmodifiable(filtered);
      notifyListeners();
    }
  }

  /// 根据媒体标识检索实体，未命中返回 null。
  MediaItem? findMediaItem(int id) {
    for (final item in _items) {
      if (item.id == id) {
        return item;
      }
    }
    return null;
  }
}
