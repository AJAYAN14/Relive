import 'dart:async';

import 'package:flutter/foundation.dart';

import '../model/media_item.dart';
import '../model/relive_result.dart';
import '../platform/media_library_channel.dart';

/// 全局共享媒体资产数据仓库。
class MediaRepository extends ChangeNotifier {
  /// 创建媒体仓库实例。
  MediaRepository(
    this._libraryService, {
    Stream<List<int>>? motionPhotoUpdates,
  }) {
    final libraryService = _libraryService;
    final updates = motionPhotoUpdates ??
        (libraryService is MotionPhotoScanSource
            ? libraryService.motionPhotoUpdates
            : null);
    _motionPhotoSubscription = updates?.listen(markLivePhotos);
  }

  final MediaLibraryPlatformService _libraryService;
  StreamSubscription<List<int>>? _motionPhotoSubscription;
  final Set<int> _discoveredLiveIds = <int>{};

  List<MediaItem> _items = const <MediaItem>[];
  bool _isInitialLoaded = false;
  bool _isLoading = false;
  bool _isDisposed = false;
  ReliveException? _lastError;
  Future<ReliveResult<List<MediaItem>>>? _inFlightRefresh;

  /// 当前已加载的不可变媒体列表视图。
  List<MediaItem> get items => List<MediaItem>.unmodifiable(_items);

  /// 是否已完成首次图库扫描加载。
  bool get isInitialLoaded => _isInitialLoaded;

  /// 当前是否正在刷新图库。
  bool get isLoading => _isLoading;

  /// 最近一次加载失败时的异常信息。
  ReliveException? get lastError => _lastError;

  /// 从平台媒体库异步刷新全部媒体数据；并发调用时复用进行中的刷新任务。
  Future<ReliveResult<List<MediaItem>>> refresh() {
    final inFlight = _inFlightRefresh;
    if (inFlight != null) {
      return inFlight;
    }
    final future = _performRefresh();
    _inFlightRefresh = future;
    return future;
  }

  Future<ReliveResult<List<MediaItem>>> _performRefresh() async {
    _isLoading = true;
    _lastError = null;
    if (!_isDisposed) {
      notifyListeners();
    }

    try {
      final result = await _libraryService.fetchAllMedia();
      _isLoading = false;
      _isInitialLoaded = true;

      switch (result) {
        case ReliveSuccess<List<MediaItem>>(:final value):
          _items = List<MediaItem>.unmodifiable(_applyDiscoveredLiveIds(value));
          if (!_isDisposed) {
            notifyListeners();
          }
          return ReliveSuccess<List<MediaItem>>(items);
        case ReliveFailure<List<MediaItem>>(:final exception):
          _lastError = exception;
          if (!_isDisposed) {
            notifyListeners();
          }
          return ReliveFailure<List<MediaItem>>(exception);
      }
    } finally {
      _inFlightRefresh = null;
      _isLoading = false;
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

  /// 增量标记已识别为实况/动态照片的媒体条目。
  void markLivePhotos(Iterable<int> mediaIds) {
    final targetIds = mediaIds.toSet();
    if (targetIds.isEmpty) {
      return;
    }
    _discoveredLiveIds.addAll(targetIds);
    var changed = false;
    final updated = _items.map((item) {
      if (item.isPhoto && !item.isLivePhoto && targetIds.contains(item.id)) {
        changed = true;
        return item.copyWith(isLivePhoto: true);
      }
      return item;
    }).toList(growable: false);
    if (changed) {
      _items = List<MediaItem>.unmodifiable(updated);
      notifyListeners();
    }
  }

  /// 全量替换内存媒体列表状态。
  void updateMediaList(List<MediaItem> newList) {
    _items = List<MediaItem>.unmodifiable(_applyDiscoveredLiveIds(newList));
    notifyListeners();
  }

  List<MediaItem> _applyDiscoveredLiveIds(List<MediaItem> source) {
    if (_discoveredLiveIds.isEmpty) {
      return source;
    }
    return source.map((item) {
      if (item.isPhoto &&
          !item.isLivePhoto &&
          _discoveredLiveIds.contains(item.id)) {
        return item.copyWith(isLivePhoto: true);
      }
      return item;
    }).toList(growable: false);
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

  @override
  void dispose() {
    _isDisposed = true;
    unawaited(_motionPhotoSubscription?.cancel());
    super.dispose();
  }
}
