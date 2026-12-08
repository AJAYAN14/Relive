import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/media/file_operation_service.dart';
import '../../core/media/media_processing_service.dart';
import '../../core/media/media_repository.dart';
import '../../core/model/compression_resume_state.dart';
import '../../core/model/media_item.dart';
import '../../core/model/relive_result.dart';
import '../../core/platform/media_processing_channel.dart';
import '../../core/preferences/preferences_service.dart';
import 'model/compress_models.dart';

/// 图片与视频批量压缩及断点续传状态控制器。
class CompressController extends ChangeNotifier {
  /// 创建压缩模块控制器实例。
  CompressController({
    required this.mediaRepository,
    required this.fileOperationService,
    required this.processingService,
    required this.preferences,
  }) {
    final initialImageResume = preferences.imageCompressResume;
    final initialVideoResume = preferences.videoCompressResume;
    _state = CompressState(
      imageThresholdMb: preferences.imageCompressThresholdMb.clamp(3, 10),
      imageQualityKey: preferences.imageCompressQualityKey,
      imageSelectedIds: _restorePendingSelection(initialImageResume),
      videoBitrateKey: preferences.videoCompressBitrateKey,
      videoSelectedIds: _restorePendingSelection(initialVideoResume),
    );
    mediaRepository.addListener(_onMediaChanged);
    _progressSubscription = processingService.progressStream.listen(
      _onProgressEvent,
    );
    _initialize();
  }

  /// 全局共享媒体仓库。
  final MediaRepository mediaRepository;

  /// 文件操作与缩略图/时长读取服务。
  final FileOperationService fileOperationService;

  /// 媒体压缩处理服务。
  final MediaProcessingService processingService;

  /// 偏好与断点续传状态服务。
  final PreferencesService preferences;

  /// 可选图片压缩画质档位清单。
  static const List<ImageQualityOption> qualityOptions = <ImageQualityOption>[
    ImageQualityOption(key: 'small', maxSizePx: 1280, quality: 72),
    ImageQualityOption(key: 'balanced', maxSizePx: 1920, quality: 82),
    ImageQualityOption(key: 'sharp', maxSizePx: 2560, quality: 90),
    ImageQualityOption(key: 'original', maxSizePx: 0x7fffffff, quality: 85),
  ];

  /// 可选视频压缩码率档位清单。
  static const List<BitrateOption> bitrateOptions = <BitrateOption>[
    BitrateOption(
      key: 'low',
      ratio: 0.33,
      minVideoBitrate: 4200000,
      fallbackVideoBitrate: 5000000,
      audioBitrate: 160000,
    ),
    BitrateOption(
      key: 'balanced',
      ratio: 0.42,
      minVideoBitrate: 5200000,
      fallbackVideoBitrate: 6200000,
      audioBitrate: 160000,
    ),
    BitrateOption(
      key: 'high',
      ratio: 0.55,
      minVideoBitrate: 7000000,
      fallbackVideoBitrate: 8500000,
      audioBitrate: 192000,
    ),
  ];

  late CompressState _state;
  final Map<int, int> _videoDurationMap = <int, int>{};
  StreamSubscription<CompressionProgressEvent>? _progressSubscription;
  int _activeBatchDoneCount = 0;
  int _activeBatchTotalCount = 0;
  bool _isWarmingVideos = false;
  bool _isDisposed = false;

  /// 当前只读压缩模块状态。
  CompressState get state => _state;

  /// 当前选中的图片画质预设。
  ImageQualityOption get selectedImageQuality => qualityOptions.firstWhere(
        (option) => option.key == _state.imageQualityKey,
        orElse: () => qualityOptions[1],
      );

  /// 当前选中的视频码率预设。
  BitrateOption get selectedVideoBitrate => bitrateOptions.firstWhere(
        (option) => option.key == _state.videoBitrateKey,
        orElse: () => bitrateOptions[1],
      );

  Future<void> _initialize() async {
    if (!mediaRepository.isInitialLoaded && !mediaRepository.isLoading) {
      await mediaRepository.refresh();
    }
    if (_isDisposed) {
      return;
    }
    _rebuildDerivedLists();
    await _warmVisibleVideos();
  }

  void _onMediaChanged() {
    if (_isDisposed) {
      return;
    }
    _rebuildDerivedLists();
    _warmVisibleVideos();
  }

  /// 切换当前活跃功能页签。
  void selectTab(CompressTab tab) {
    if (_isDisposed || _state.selectedTab == tab) {
      return;
    }
    _state = _state.copyWith(selectedTab: tab);
    notifyListeners();
  }

  /// 切换图片压缩列表排序方式。
  void setImageSortMode(CompressSortMode mode) {
    if (_isDisposed || _state.imageSortMode == mode) {
      return;
    }
    _state = _state.copyWith(imageSortMode: mode);
    _rebuildDerivedLists();
  }

  /// 切换视频压缩列表排序方式。
  void setVideoSortMode(CompressSortMode mode) {
    if (_isDisposed || _state.videoSortMode == mode) {
      return;
    }
    _state = _state.copyWith(videoSortMode: mode);
    _rebuildDerivedLists();
  }

  /// 读取缩略图字节数据。
  Future<Uint8List?> loadThumbnail(
    MediaItem item, {
    int width = 320,
    int height = 320,
  }) async {
    final result = await fileOperationService.loadThumbnail(
      item: item,
      width: width,
      height: height,
    );
    return switch (result) {
      ReliveSuccess<Uint8List?>(:final value) => value,
      ReliveFailure<Uint8List?>() => null,
    };
  }

  /// 更新图片体积筛选下限（3–10 MB）并持久化。
  Future<void> setImageThresholdMb(int mb) async {
    final coerced = mb.clamp(3, 10);
    if (_isDisposed || _state.imageThresholdMb == coerced) {
      return;
    }
    _state = _state.copyWith(imageThresholdMb: coerced);
    _rebuildDerivedLists(notify: false);
    notifyListeners();
    await preferences.setImageCompressThresholdMb(coerced);
  }

  /// 更新图片压缩画质预设并持久化。
  Future<void> setImageQualityKey(String key) async {
    if (_isDisposed || _state.imageQualityKey == key) {
      return;
    }
    _state = _state.copyWith(imageQualityKey: key);
    notifyListeners();
    await preferences.setImageCompressQualityKey(key);
  }

  /// 切换单张图片选中态。
  void toggleImageSelection(int id) {
    if (_isDisposed) {
      return;
    }
    final next = Set<int>.of(_state.imageSelectedIds);
    if (!next.add(id)) {
      next.remove(id);
    }
    _state = _state.copyWith(imageSelectedIds: Set<int>.unmodifiable(next));
    notifyListeners();
  }

  /// 批量选中或取消指定月份的全部图片。
  void toggleMonthImagesSelection(List<int> monthIds, {required bool selectAll}) {
    if (_isDisposed) {
      return;
    }
    final next = Set<int>.of(_state.imageSelectedIds);
    if (selectAll) {
      next.addAll(monthIds);
    } else {
      next.removeAll(monthIds);
    }
    _state = _state.copyWith(imageSelectedIds: Set<int>.unmodifiable(next));
    notifyListeners();
  }

  /// 直接更新图片选中集（用于网格滑动连选）。
  void setImageSelection(Set<int> ids) {
    if (_isDisposed) {
      return;
    }
    _state = _state.copyWith(imageSelectedIds: Set<int>.unmodifiable(ids));
    notifyListeners();
  }

  /// 关闭图片压缩结果总结页。
  void dismissImageResultSummary() {
    if (_isDisposed) {
      return;
    }
    _state = _state.copyWith(clearImageSummary: true);
    notifyListeners();
  }

  /// 启动图片批量压缩并维护断点续传进度。
  Future<void> startImageCompression() async {
    if (_isDisposed ||
        _state.isImageCompressing ||
        _state.imageSelectedIds.isEmpty) {
      return;
    }

    _state = _state.copyWith(
      isImageCompressing: true,
      hasImageError: false,
      imageProgress: 0.0,
    );
    notifyListeners();

    final visiblePhotos = _state.visiblePhotos;
    final plan = _resolveBatchPlan(
      visibleItems: visiblePhotos,
      selectedIds: _state.imageSelectedIds,
      resumeState: preferences.imageCompressResume,
    );
    final queueIds = plan.queueIds;
    if (queueIds.isEmpty) {
      _state = _state.copyWith(isImageCompressing: false);
      notifyListeners();
      return;
    }

    final doneSet = plan.doneSet;
    await preferences.setImageCompressResume(
      CompressionResumeState(
        queueIds: queueIds,
        doneIds: doneSet.toList(growable: false),
      ),
    );

    final itemMap = <int, MediaItem>{
      for (final item in visiblePhotos) item.id: item,
    };
    final option = selectedImageQuality;
    final totalCount = queueIds.length;
    final successResults = <CompressionSummaryItem>[];

    for (final id in queueIds) {
      if (_isDisposed) {
        return;
      }
      if (doneSet.contains(id)) {
        _state = _state.copyWith(
          imageProgress: (doneSet.length / totalCount).clamp(0.0, 1.0),
        );
        notifyListeners();
        continue;
      }

      final item = itemMap[id];
      if (item == null) {
        continue;
      }

      _activeBatchDoneCount = doneSet.length;
      _activeBatchTotalCount = totalCount;
      _state = _state.copyWith(
        activeImageItem: item,
        imageProgress: (doneSet.length / totalCount).clamp(0.0, 1.0),
      );
      notifyListeners();

      final result = await processingService.compressImage(
        item: item,
        maxSizePx: option.maxSizePx,
        quality: option.quality,
      );
      if (_isDisposed) {
        return;
      }

      switch (result) {
        case ReliveFailure<CompressedMediaOutput>():
          _state = _state.copyWith(hasImageError: true);
          notifyListeners();
        case ReliveSuccess<CompressedMediaOutput>(:final value):
          doneSet.add(item.id);
          await preferences.setImageCompressResume(
            CompressionResumeState(
              queueIds: queueIds,
              doneIds: doneSet.toList(growable: false),
            ),
          );
          successResults.add(
            CompressionSummaryItem(
              id: item.id,
              displayName: item.displayName,
              originalItem: item,
              originalSize: item.size,
              outputSize: value.outputSizeBytes,
            ),
          );
          _state = _state.copyWith(
            imageProgress: (doneSet.length / totalCount).clamp(0.0, 1.0),
          );
          notifyListeners();
      }
    }

    if (_isDisposed) {
      return;
    }

    _activeBatchDoneCount = 0;
    _activeBatchTotalCount = 0;

    if (doneSet.containsAll(queueIds)) {
      await preferences.setImageCompressResume(const CompressionResumeState());
    } else {
      await preferences.setImageCompressResume(
        CompressionResumeState(
          queueIds: queueIds,
          doneIds: doneSet.where(queueIds.contains).toList(growable: false),
        ),
      );
    }

    var nextSelected = _state.imageSelectedIds;
    CompressionSummary? summary;
    if (successResults.isNotEmpty) {
      summary = await _finalizeSuccessSummary(successResults);
      final doneIds = successResults.map((e) => e.id).toSet();
      nextSelected = Set<int>.unmodifiable(
        _state.imageSelectedIds.where((id) => !doneIds.contains(id)),
      );
      unawaited(mediaRepository.refresh());
    }

    _state = _state.copyWith(
      clearActiveImage: true,
      isImageCompressing: false,
      imageResultSummary: summary,
      imageSelectedIds: nextSelected,
    );
    notifyListeners();
  }

  /// 请求将已压缩图片的原图批量移入系统废纸篓。
  Future<void> deleteOriginalImages(List<CompressionSummaryItem> items) async {
    if (_isDisposed || _state.isDeleting || items.isEmpty) {
      return;
    }
    _state = _state.copyWith(isDeleting: true);
    notifyListeners();

    final result = await fileOperationService.deleteMedia(
      items: items.map((e) => e.originalItem).toList(growable: false),
      moveToTrash: true,
    );
    if (_isDisposed) {
      return;
    }

    if (result case ReliveSuccess<bool>(value: true)) {
      final deletedIds = items.map((e) => e.id).toSet();
      await _pruneResumeAfterDeletion(deletedIds, isVideo: false);
      if (_isDisposed) {
        return;
      }
      _state = _state.copyWith(
        isDeleting: false,
        imageRemovedIds: Set<int>.unmodifiable(
          <int>{..._state.imageRemovedIds, ...deletedIds},
        ),
        imageSelectedIds: Set<int>.unmodifiable(
          _state.imageSelectedIds.where((id) => !deletedIds.contains(id)),
        ),
        clearImageSummary: true,
      );
      _rebuildDerivedLists(notify: false);
      notifyListeners();
    } else {
      _state = _state.copyWith(isDeleting: false);
      notifyListeners();
    }
  }

  /// 更新视频体积筛选下限（10–200 MB）。
  void setVideoThresholdMb(int mb) {
    final coerced = ((mb / 10).round() * 10).clamp(10, 200);
    if (_isDisposed || _state.videoThresholdMb == coerced) {
      return;
    }
    _state = _state.copyWith(videoThresholdMb: coerced);
    _rebuildDerivedLists();
    _warmVisibleVideos();
  }

  /// 更新视频目标码率预设并持久化。
  Future<void> setVideoBitrateKey(String key) async {
    if (_isDisposed || _state.videoBitrateKey == key) {
      return;
    }
    _state = _state.copyWith(videoBitrateKey: key);
    _rebuildDerivedLists(notify: false);
    notifyListeners();
    await preferences.setVideoCompressBitrateKey(key);
  }

  /// 切换单个视频选中状态。
  void toggleVideoSelection(int id) {
    if (_isDisposed) {
      return;
    }
    final next = Set<int>.of(_state.videoSelectedIds);
    if (!next.add(id)) {
      next.remove(id);
    }
    _state = _state.copyWith(videoSelectedIds: Set<int>.unmodifiable(next));
    notifyListeners();
  }

  /// 关闭视频压缩结果总结页。
  void dismissVideoResultSummary() {
    if (_isDisposed) {
      return;
    }
    _state = _state.copyWith(clearVideoSummary: true);
    notifyListeners();
  }

  /// 启动视频批量压缩并维护断点续传进度。
  Future<void> startVideoCompression() async {
    if (_isDisposed ||
        _state.isVideoCompressing ||
        _state.videoSelectedIds.isEmpty) {
      return;
    }

    _state = _state.copyWith(
      isVideoCompressing: true,
      hasVideoError: false,
      videoProgress: 0.0,
    );
    notifyListeners();

    final visibleItems =
        _state.visibleVideos.map((entry) => entry.item).toList(growable: false);
    final plan = _resolveBatchPlan(
      visibleItems: visibleItems,
      selectedIds: _state.videoSelectedIds,
      resumeState: preferences.videoCompressResume,
    );
    final queueIds = plan.queueIds;
    if (queueIds.isEmpty) {
      _state = _state.copyWith(isVideoCompressing: false);
      notifyListeners();
      return;
    }

    final doneSet = plan.doneSet;
    await preferences.setVideoCompressResume(
      CompressionResumeState(
        queueIds: queueIds,
        doneIds: doneSet.toList(growable: false),
      ),
    );

    final itemMap = <int, MediaItem>{
      for (final item in visibleItems) item.id: item,
    };
    final option = selectedVideoBitrate;
    final totalCount = queueIds.length;
    final successResults = <CompressionSummaryItem>[];

    for (final id in queueIds) {
      if (_isDisposed) {
        return;
      }
      if (doneSet.contains(id)) {
        _state = _state.copyWith(
          videoProgress: (doneSet.length / totalCount).clamp(0.0, 1.0),
        );
        notifyListeners();
        continue;
      }

      final item = itemMap[id];
      if (item == null) {
        continue;
      }

      _activeBatchDoneCount = doneSet.length;
      _activeBatchTotalCount = totalCount;
      _state = _state.copyWith(
        activeVideoItem: item,
        videoProgress: (doneSet.length / totalCount).clamp(0.0, 1.0),
      );
      notifyListeners();

      var durationMs = _videoDurationMap[item.id] ??
          (item.duration > 0 ? item.duration : null);
      if (durationMs == null) {
        final loaded = await fileOperationService.loadVideoDurationMs(item.uri);
        if (loaded case ReliveSuccess<int?>(:final value)) {
          if (value != null && value > 0) {
            durationMs = value;
            _videoDurationMap[item.id] = value;
          }
        }
      }
      if (_isDisposed) {
        return;
      }

      final targetBitrate = deriveTargetVideoBitrate(
        item.size,
        durationMs,
        option,
      );
      final result = await processingService.compressVideo(
        item: item,
        targetVideoBitrate: targetBitrate,
      );
      if (_isDisposed) {
        return;
      }

      switch (result) {
        case ReliveFailure<CompressedMediaOutput>():
          _state = _state.copyWith(hasVideoError: true);
          notifyListeners();
        case ReliveSuccess<CompressedMediaOutput>(:final value):
          doneSet.add(item.id);
          await preferences.setVideoCompressResume(
            CompressionResumeState(
              queueIds: queueIds,
              doneIds: doneSet.toList(growable: false),
            ),
          );
          successResults.add(
            CompressionSummaryItem(
              id: item.id,
              displayName: item.displayName,
              originalItem: item,
              originalSize: item.size,
              outputSize: value.outputSizeBytes,
            ),
          );
          _state = _state.copyWith(
            videoProgress: (doneSet.length / totalCount).clamp(0.0, 1.0),
          );
          notifyListeners();
      }
    }

    if (_isDisposed) {
      return;
    }

    _activeBatchDoneCount = 0;
    _activeBatchTotalCount = 0;

    if (doneSet.containsAll(queueIds)) {
      await preferences.setVideoCompressResume(const CompressionResumeState());
    } else {
      await preferences.setVideoCompressResume(
        CompressionResumeState(
          queueIds: queueIds,
          doneIds: doneSet.where(queueIds.contains).toList(growable: false),
        ),
      );
    }

    var nextSelected = _state.videoSelectedIds;
    CompressionSummary? summary;
    if (successResults.isNotEmpty) {
      summary = await _finalizeSuccessSummary(successResults);
      final doneIds = successResults.map((e) => e.id).toSet();
      nextSelected = Set<int>.unmodifiable(
        _state.videoSelectedIds.where((id) => !doneIds.contains(id)),
      );
      unawaited(mediaRepository.refresh());
    }

    _state = _state.copyWith(
      clearActiveVideo: true,
      isVideoCompressing: false,
      videoResultSummary: summary,
      videoSelectedIds: nextSelected,
    );
    notifyListeners();
  }

  /// 请求将已压缩视频的原文件批量移入系统废纸篓。
  Future<void> deleteOriginalVideos(List<CompressionSummaryItem> items) async {
    if (_isDisposed || _state.isDeleting || items.isEmpty) {
      return;
    }
    _state = _state.copyWith(isDeleting: true);
    notifyListeners();

    final result = await fileOperationService.deleteMedia(
      items: items.map((e) => e.originalItem).toList(growable: false),
      moveToTrash: true,
    );
    if (_isDisposed) {
      return;
    }

    if (result case ReliveSuccess<bool>(value: true)) {
      final deletedIds = items.map((e) => e.id).toSet();
      await _pruneResumeAfterDeletion(deletedIds, isVideo: true);
      if (_isDisposed) {
        return;
      }
      _state = _state.copyWith(
        isDeleting: false,
        videoRemovedIds: Set<int>.unmodifiable(
          <int>{..._state.videoRemovedIds, ...deletedIds},
        ),
        videoSelectedIds: Set<int>.unmodifiable(
          _state.videoSelectedIds.where((id) => !deletedIds.contains(id)),
        ),
        clearVideoSummary: true,
      );
      _rebuildDerivedLists(notify: false);
      notifyListeners();
    } else {
      _state = _state.copyWith(isDeleting: false);
      notifyListeners();
    }
  }

  /// 估算原视频码率（bps）。
  static int? estimateOriginalVideoBitrate(int sizeBytes, int? durationMs) {
    if (sizeBytes <= 0 || durationMs == null || durationMs <= 0) {
      return null;
    }
    final seconds = durationMs / 1000.0;
    if (seconds <= 0.0) {
      return null;
    }
    final bitrate = ((sizeBytes * 8.0) / seconds).toInt();
    return bitrate < 100000 ? 100000 : bitrate;
  }

  /// 根据原体积、时长与预设档位推算压缩目标码率（bps）。
  static int deriveTargetVideoBitrate(
    int sizeBytes,
    int? durationMs,
    BitrateOption option,
  ) {
    final originalBitrate = estimateOriginalVideoBitrate(sizeBytes, durationMs);
    final target = originalBitrate != null
        ? (originalBitrate * option.ratio).toInt()
        : option.fallbackVideoBitrate;
    return target < option.minVideoBitrate ? option.minVideoBitrate : target;
  }

  void _onProgressEvent(CompressionProgressEvent event) {
    if (_isDisposed || _activeBatchTotalCount <= 0) {
      return;
    }
    if (event.kind == 'image' &&
        _state.isImageCompressing &&
        _state.activeImageItem?.id == event.mediaId) {
      final nextProgress =
          ((_activeBatchDoneCount + event.progress) / _activeBatchTotalCount)
              .clamp(0.0, 1.0);
      _state = _state.copyWith(imageProgress: nextProgress);
      notifyListeners();
    } else if (event.kind == 'video' &&
        _state.isVideoCompressing &&
        _state.activeVideoItem?.id == event.mediaId) {
      final nextProgress =
          ((_activeBatchDoneCount + event.progress) / _activeBatchTotalCount)
              .clamp(0.0, 1.0);
      _state = _state.copyWith(videoProgress: nextProgress);
      notifyListeners();
    }
  }

  Future<void> _warmVisibleVideos() async {
    if (_isDisposed || _isWarmingVideos) {
      return;
    }
    final targets = _state.visibleVideos.take(40).toList(growable: false);
    if (targets.isEmpty) {
      return;
    }

    _isWarmingVideos = true;
    var changed = false;

    for (final entry in targets) {
      if (_isDisposed) {
        _isWarmingVideos = false;
        return;
      }
      final item = entry.item;
      if (_videoDurationMap.containsKey(item.id)) {
        continue;
      }
      if (item.duration > 0) {
        _videoDurationMap[item.id] = item.duration;
        changed = true;
        continue;
      }
      final result = await fileOperationService.loadVideoDurationMs(item.uri);
      if (result case ReliveSuccess<int?>(:final value)) {
        if (value != null && value > 0) {
          _videoDurationMap[item.id] = value;
          changed = true;
        }
      }
    }

    _isWarmingVideos = false;
    if (changed && !_isDisposed) {
      _rebuildDerivedLists();
    }
  }

  void _rebuildDerivedLists({bool notify = true}) {
    final allItems = mediaRepository.items;
    final minImageBytes = _state.imageThresholdMb * 1024 * 1024;
    final visiblePhotos = allItems
        .where(
          (item) =>
              !item.isVideo &&
              item.size >= minImageBytes &&
              !_state.imageRemovedIds.contains(item.id),
        )
        .toList();
    if (_state.imageSortMode == CompressSortMode.bySize) {
      visiblePhotos.sort((a, b) {
        final sizeCmp = b.size.compareTo(a.size);
        return sizeCmp != 0 ? sizeCmp : b.dateAdded.compareTo(a.dateAdded);
      });
    }

    final groupedMap = <String, List<MediaItem>>{};
    for (final photo in visiblePhotos) {
      final date = DateTime.fromMillisecondsSinceEpoch(photo.dateAdded * 1000);
      final monthKey =
          '${date.year}-${date.month.toString().padLeft(2, '0')}';
      groupedMap.putIfAbsent(monthKey, () => <MediaItem>[]).add(photo);
    }
    final sortedKeys = groupedMap.keys.toList()..sort((a, b) => b.compareTo(a));
    final imageMonthGroups = sortedKeys
        .map(
          (key) => ImageMonthGroup(
            monthKey: key,
            items: List<MediaItem>.unmodifiable(groupedMap[key]!),
          ),
        )
        .toList(growable: false);

    final minVideoBytes = _state.videoThresholdMb * 1024 * 1024;
    final selectedOption = selectedVideoBitrate;
    final candidateVideos = allItems
        .where(
          (item) =>
              item.isVideo &&
              !_state.videoRemovedIds.contains(item.id) &&
              item.size >= minVideoBytes,
        )
        .where((item) {
          final durationMs = _videoDurationMap[item.id] ??
              (item.duration > 0 ? item.duration : null);
          if (durationMs == null || durationMs <= 0) {
            return true;
          }
          final originalBitrate = estimateOriginalVideoBitrate(
            item.size,
            durationMs,
          );
          if (originalBitrate == null) {
            return true;
          }
          final targetBitrate = deriveTargetVideoBitrate(
            item.size,
            durationMs,
            selectedOption,
          );
          return targetBitrate < originalBitrate;
        })
        .toList()
      ..sort((a, b) {
        if (_state.videoSortMode == CompressSortMode.bySize) {
          final sizeCmp = b.size.compareTo(a.size);
          if (sizeCmp != 0) {
            return sizeCmp;
          }
        }
        final dateCmp = b.dateAdded.compareTo(a.dateAdded);
        return dateCmp != 0 ? dateCmp : b.id.compareTo(a.id);
      });

    final visibleVideos = candidateVideos.map((item) {
      final durationMs = _videoDurationMap[item.id] ??
          (item.duration > 0 ? item.duration : null);
      int? estimatedSize;
      if (durationMs != null && durationMs > 0) {
        final targetVideoBitrate = deriveTargetVideoBitrate(
          item.size,
          durationMs,
          selectedOption,
        );
        final totalBitrate = targetVideoBitrate + selectedOption.audioBitrate;
        final seconds = durationMs / 1000.0;
        final rawBytes = ((totalBitrate * seconds) / 8.0).toInt();
        estimatedSize = rawBytes < 1 ? 1 : rawBytes;
      }
      return VisibleVideoEntry(
        item: item,
        durationMs: durationMs,
        estimatedSize: estimatedSize,
      );
    }).toList(growable: false);

    final validMediaIds = allItems.map((e) => e.id).toSet();
    final nextImageSelected = mediaRepository.isInitialLoaded
        ? Set<int>.unmodifiable(
            _state.imageSelectedIds.where(validMediaIds.contains),
          )
        : _state.imageSelectedIds;
    final nextVideoSelected = mediaRepository.isInitialLoaded
        ? Set<int>.unmodifiable(
            _state.videoSelectedIds.where(validMediaIds.contains),
          )
        : _state.videoSelectedIds;

    _state = _state.copyWith(
      visiblePhotos: List<MediaItem>.unmodifiable(visiblePhotos),
      imageMonthGroups: List<ImageMonthGroup>.unmodifiable(imageMonthGroups),
      visibleVideos: List<VisibleVideoEntry>.unmodifiable(visibleVideos),
      imageSelectedIds: nextImageSelected,
      videoSelectedIds: nextVideoSelected,
    );
    if (notify) {
      notifyListeners();
    }
  }

  static Set<int> _restorePendingSelection(CompressionResumeState resume) {
    final doneSet = resume.doneIds.toSet();
    return Set<int>.unmodifiable(
      resume.queueIds.where((id) => !doneSet.contains(id)),
    );
  }

  ({List<int> queueIds, Set<int> doneSet}) _resolveBatchPlan({
    required List<MediaItem> visibleItems,
    required Set<int> selectedIds,
    required CompressionResumeState resumeState,
  }) {
    final visibleIdSet = visibleItems.map((item) => item.id).toSet();
    final seenSelection = <int>{};
    final selectionQueue = <int>[
      for (final item in visibleItems)
        if (selectedIds.contains(item.id) && seenSelection.add(item.id)) item.id,
    ];

    final seenSaved = <int>{};
    final savedQueue = <int>[
      for (final id in resumeState.queueIds)
        if (visibleIdSet.contains(id) && seenSaved.add(id)) id,
    ];
    final savedDoneSet = resumeState.doneIds.where(seenSaved.contains).toSet();
    final savedRemainingSet =
        savedQueue.where((id) => !savedDoneSet.contains(id)).toSet();

    final matchesPendingRemaining = savedRemainingSet.isNotEmpty &&
        selectionQueue.length == savedRemainingSet.length &&
        selectionQueue.toSet().containsAll(savedRemainingSet);

    if (matchesPendingRemaining) {
      return (queueIds: savedQueue, doneSet: savedDoneSet);
    }
    return (queueIds: selectionQueue, doneSet: <int>{});
  }

  Future<CompressionSummary> _finalizeSuccessSummary(
    List<CompressionSummaryItem> successResults,
  ) async {
    var totalOriginal = 0;
    var totalOutput = 0;
    for (final item in successResults) {
      totalOriginal += item.originalSize;
      totalOutput += item.outputSize;
    }
    final savedBytes = (totalOriginal - totalOutput).clamp(0, totalOriginal);
    if (savedBytes > 0) {
      final currentStats = preferences.stats;
      await preferences.setStats(
        currentStats.copyWith(savedSize: currentStats.savedSize + savedBytes),
      );
    }
    return CompressionSummary(
      items: List<CompressionSummaryItem>.unmodifiable(successResults),
      totalOriginal: totalOriginal,
      totalOutput: totalOutput,
    );
  }

  Future<void> _pruneResumeAfterDeletion(
    Set<int> deletedIds, {
    required bool isVideo,
  }) async {
    final current = isVideo
        ? preferences.videoCompressResume
        : preferences.imageCompressResume;
    if (current.queueIds.isEmpty) {
      return;
    }
    final nextQueue = current.queueIds
        .where((id) => !deletedIds.contains(id))
        .toList(growable: false);
    final nextDone = current.doneIds
        .where((id) => nextQueue.contains(id))
        .toList(growable: false);
    final nextState = nextQueue.isEmpty || nextDone.length >= nextQueue.length
        ? const CompressionResumeState()
        : CompressionResumeState(queueIds: nextQueue, doneIds: nextDone);
    if (isVideo) {
      await preferences.setVideoCompressResume(nextState);
    } else {
      await preferences.setImageCompressResume(nextState);
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    mediaRepository.removeListener(_onMediaChanged);
    _progressSubscription?.cancel();
    super.dispose();
  }
}
