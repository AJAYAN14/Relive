import 'dart:async';
import 'dart:isolate';

import 'package:flutter/foundation.dart';

import '../../core/media/file_operation_service.dart';
import '../../core/media/media_analysis_service.dart';
import '../../core/media/media_repository.dart';
import '../../core/model/media_item.dart';
import '../../core/model/relive_result.dart';
import '../../core/platform/media_analysis_channel.dart';
import '../../core/preferences/preferences_service.dart';
import '../../core/ui/relive_thumbnail.dart';
import 'model/clean_models.dart';

/// 相似照片聚类与低质照片审查控制器。
class CleanController extends ChangeNotifier {
  /// 创建清理模块控制器实例。
  CleanController({
    required this.mediaRepository,
    required this.analysisService,
    required this.fileOperationService,
    this.preferences,
  }) {
    if (preferences != null) {
      _state = CleanState(
        pendingTrashIds: Set<int>.unmodifiable(preferences!.pendingTrashIds),
      );
    }
    analysisService.addListener(_onAnalysisChanged);
    mediaRepository.addListener(_onMediaRepositoryChanged);
    preferences?.addListener(_onPreferencesChanged);
    loadAndStartScan();
  }

  /// 全局共享媒体仓库。
  final MediaRepository mediaRepository;

  /// 端侧图像分析管理服务。
  final MediaAnalysisService analysisService;

  /// 文件删除与缩略图读取服务。
  final FileOperationService fileOperationService;

  /// 可选全局偏好服务，传入后待删清单与全局整理/实况页保持实时同步。
  final PreferencesService? preferences;

  CleanState _state = const CleanState();
  final Set<int> _ignoredIds = <int>{};
  UndoCleanAction? _lastUndoAction;
  List<MediaItem> _lastUndoTargetItems = const <MediaItem>[];
  List<MediaItem> _currentPhotos = const <MediaItem>[];
  Set<int> _lastPhotoIds = const <int>{};
  Future<void> _prefsQueue = Future<void>.value();
  bool _isUpdatingPreferences = false;
  bool _hasStartedScan = false;
  int _scanToken = 0;
  int _computeToken = 0;
  double _lastBucketProgress = -1.0;
  bool _isDisposed = false;

  /// 当前只读界面状态。
  CleanState get state => _state;

  /// 切换当前活跃页签。
  void selectTab(CleanTab tab) {
    if (_isDisposed || _state.selectedTab == tab) {
      return;
    }
    _state = _state.copyWith(selectedTab: tab);
    notifyListeners();
  }

  /// 加载本地照片并启动端侧分析扫描。
  Future<void> loadAndStartScan() async {
    if (_isDisposed) {
      return;
    }
    final token = ++_scanToken;
    _lastBucketProgress = -1.0;
    _state = _state.copyWith(
      isScanning: true,
      scanProgress: 0.0,
      clearError: true,
    );
    notifyListeners();

    if (!mediaRepository.isInitialLoaded) {
      await mediaRepository.refresh();
    }
    if (_isDisposed || token != _scanToken) {
      return;
    }

    final photos = mediaRepository.items
        .where((item) => item.isPhoto)
        .toList(growable: false);
    _currentPhotos = photos;
    _lastPhotoIds = photos.map((item) => item.id).toSet();

    if (photos.isEmpty) {
      _hasStartedScan = false;
      _state = _state.copyWith(
        isScanning: false,
        scanProgress: 1.0,
        similarGroups: const <SimilarPhotoGroup>[],
        lowQualityItems: const <LowQualityItem>[],
      );
      notifyListeners();
      return;
    }

    _hasStartedScan = true;
    await analysisService.syncCacheFromPlatform();
    if (_isDisposed || token != _scanToken) {
      return;
    }

    await _refreshFindings(photos);
    if (_isDisposed || token != _scanToken) {
      return;
    }

    final scanResult = await analysisService.startScan(photos);
    if (_isDisposed || token != _scanToken) {
      return;
    }
    if (scanResult case ReliveFailure<void>(:final exception)) {
      _state = _state.copyWith(
        isScanning: false,
        errorMessage: exception.message,
      );
      notifyListeners();
    }
  }

  /// 停止正在进行的后台扫描。
  Future<void> stopScan() async {
    if (_isDisposed) {
      return;
    }
    _scanToken++;
    await analysisService.stopScan();
    if (!_isDisposed) {
      _state = _state.copyWith(isScanning: false);
      notifyListeners();
    }
  }

  /// 按指定像素尺寸加载缩略图字节。
  Future<Uint8List?> loadThumbnail(
    MediaItem item, {
    int width = 512,
    int height = 512,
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

  /// 记录用户在当前相似照片对比组中的保留/删除决策。
  void onSimilarDecision(Set<int> deletedIds, SimilarPhotoGroup group) {
    if (_isDisposed) {
      return;
    }
    _ignoredIds.addAll(group.photos.map((photo) => photo.id));
    _lastUndoAction = UndoSimilarDecision(
      deletedIds: Set<int>.unmodifiable(deletedIds),
      processedGroup: group,
    );

    final addedTrashIds = _collectTargetTrashIds(
      group.photos.where((photo) => deletedIds.contains(photo.id)),
    );
    final updatedGroups = _state.similarGroups
        .where((entry) => entry.id != group.id)
        .toList(growable: false);
    final updatedTrash = <int>{..._state.pendingTrashIds, ...addedTrashIds};

    _state = _state.copyWith(
      similarGroups: List<SimilarPhotoGroup>.unmodifiable(updatedGroups),
      pendingTrashIds: Set<int>.unmodifiable(updatedTrash),
      canUndo: true,
    );
    notifyListeners();

    _syncTrashAdditionToPreferences(
      group.photos.where((photo) => deletedIds.contains(photo.id)),
    );
  }

  /// 记录用户在低质卡片上的滑卡处理结果。
  void onLowQualitySwipe(LowQualityItem item, {required bool wasDeleted}) {
    if (_isDisposed) {
      return;
    }
    _ignoredIds.add(item.item.id);
    _lastUndoAction = UndoLowQualitySwipe(
      item: item,
      wasDeleted: wasDeleted,
    );

    final addedTrashIds = wasDeleted
        ? _collectTargetTrashIds(<MediaItem>[item.item])
        : const <int>{};
    final updatedItems = _state.lowQualityItems
        .where((entry) => entry.item.id != item.item.id)
        .toList(growable: false);
    final updatedTrash = wasDeleted
        ? <int>{..._state.pendingTrashIds, ...addedTrashIds}
        : _state.pendingTrashIds;

    _state = _state.copyWith(
      lowQualityItems: List<LowQualityItem>.unmodifiable(updatedItems),
      pendingTrashIds: Set<int>.unmodifiable(updatedTrash),
      canUndo: true,
    );
    notifyListeners();

    if (wasDeleted) {
      _syncTrashAdditionToPreferences(<MediaItem>[item.item]);
    } else {
      _lastUndoTargetItems = const <MediaItem>[];
    }
  }

  /// 撤销上一步相似照片选择或低质照片滑卡决策。
  void undoLastAction() {
    final action = _lastUndoAction;
    if (_isDisposed || action == null) {
      return;
    }
    _lastUndoAction = null;
    final undoTargets = _lastUndoTargetItems;
    _lastUndoTargetItems = const <MediaItem>[];

    switch (action) {
      case UndoSimilarDecision(:final deletedIds, :final processedGroup):
        for (final photo in processedGroup.photos) {
          _ignoredIds.remove(photo.id);
        }
        final restoredGroups = <SimilarPhotoGroup>[
          processedGroup,
          ..._state.similarGroups,
        ];
        final toRemove = <int>{
          ...deletedIds,
          ..._collectTargetTrashIds(
            processedGroup.photos.where((photo) => deletedIds.contains(photo.id)),
          ),
        };
        final restoredTrash = Set<int>.of(_state.pendingTrashIds)
          ..removeAll(toRemove);
        _state = _state.copyWith(
          similarGroups: List<SimilarPhotoGroup>.unmodifiable(restoredGroups),
          pendingTrashIds: Set<int>.unmodifiable(restoredTrash),
          canUndo: false,
        );
      case UndoLowQualitySwipe(:final item, :final wasDeleted):
        _ignoredIds.remove(item.item.id);
        final restoredItems = <LowQualityItem>[
          item,
          ..._state.lowQualityItems,
        ];
        final restoredTrash = Set<int>.of(_state.pendingTrashIds);
        if (wasDeleted) {
          restoredTrash.removeAll(_collectTargetTrashIds(<MediaItem>[item.item]));
        }
        _state = _state.copyWith(
          lowQualityItems: List<LowQualityItem>.unmodifiable(restoredItems),
          pendingTrashIds: Set<int>.unmodifiable(restoredTrash),
          canUndo: false,
        );
    }
    notifyListeners();

    if (undoTargets.isNotEmpty) {
      _revertTrashAdditionInPreferences(undoTargets);
    }
  }

  /// 打开或关闭移入废纸篓二次确认弹窗。
  void setConfirmingDelete(bool show) {
    if (_isDisposed || _state.isConfirmingDelete == show) {
      return;
    }
    _state = _state.copyWith(isConfirmingDelete: show);
    notifyListeners();
  }

  /// 唤起系统删除/移入废纸篓确认并在确认后同步仓库与待删状态。
  Future<void> executeTrashPending() async {
    if (_isDisposed || _state.isDeleting) {
      return;
    }
    await _prefsQueue;
    if (_isDisposed) {
      return;
    }
    final trashIds = Set<int>.of(preferences?.pendingTrashIds ?? _state.pendingTrashIds);
    if (trashIds.isEmpty) {
      _state = _state.copyWith(isConfirmingDelete: false);
      notifyListeners();
      return;
    }

    _state = _state.copyWith(
      isConfirmingDelete: false,
      isDeleting: true,
      clearError: true,
    );
    notifyListeners();

    final targets = mediaRepository.items
        .where(
          (item) =>
              trashIds.contains(item.id) ||
              (item.livePhotoVideoId != null &&
                  trashIds.contains(item.livePhotoVideoId)),
        )
        .toList(growable: false);

    if (targets.isEmpty) {
      await _clearPendingTrashInPreferences(trashIds);
      _state = _state.copyWith(
        pendingTrashIds: Set<int>.unmodifiable(
          preferences?.pendingTrashIds ?? const <int>{},
        ),
        canUndo: false,
        isDeleting: false,
      );
      notifyListeners();
      return;
    }

    final result = await fileOperationService.deleteMedia(
      items: targets,
      moveToTrash: true,
    );
    if (_isDisposed) {
      return;
    }

    switch (result) {
      case ReliveSuccess<bool>(value: true):
        _lastUndoAction = null;
        _lastUndoTargetItems = const <MediaItem>[];
        final removedIds = _collectTargetTrashIds(targets);
        await _clearPendingTrashInPreferences(removedIds);
        ReliveThumbnail.clearMemoryCache();
        _currentPhotos = mediaRepository.items
            .where((item) => item.isPhoto)
            .toList(growable: false);
        _lastPhotoIds = _currentPhotos.map((item) => item.id).toSet();
        _state = _state.copyWith(
          pendingTrashIds: Set<int>.unmodifiable(
            preferences?.pendingTrashIds ?? const <int>{},
          ),
          canUndo: false,
          isDeleting: false,
        );
        notifyListeners();
      case ReliveSuccess<bool>(value: false):
        _state = _state.copyWith(isDeleting: false);
        notifyListeners();
      case ReliveFailure<bool>(:final exception):
        _state = _state.copyWith(
          isDeleting: false,
          errorMessage: exception.message,
        );
        notifyListeners();
    }
  }

  Set<int> _collectTargetTrashIds(Iterable<MediaItem> items) {
    final ids = <int>{};
    for (final item in items) {
      ids.add(item.id);
      if (item.livePhotoVideoId != null) {
        ids.add(item.livePhotoVideoId!);
      }
    }
    return ids;
  }

  void _syncTrashAdditionToPreferences(Iterable<MediaItem> targetItems) {
    final prefs = preferences;
    if (prefs == null) {
      return;
    }
    final itemsList = targetItems.toList(growable: false);
    _lastUndoTargetItems = itemsList;
    if (itemsList.isEmpty) {
      return;
    }

    _enqueuePreferenceUpdate(() async {
      final existingTrash = prefs.pendingTrashIds;
      final existingProcessed = prefs.processedIds;
      final addedTrash = <int>{};
      final addedProcessed = <int>{};
      var addedBytes = 0;
      var itemCountDelta = 0;

      for (final item in itemsList) {
        if (!existingTrash.contains(item.id)) {
          addedTrash.add(item.id);
          addedBytes += item.size;
          itemCountDelta++;
        }
        if (item.livePhotoVideoId != null &&
            !existingTrash.contains(item.livePhotoVideoId)) {
          addedTrash.add(item.livePhotoVideoId!);
        }
        if (!existingProcessed.contains(item.id)) {
          addedProcessed.add(item.id);
        }
        if (item.livePhotoVideoId != null &&
            !existingProcessed.contains(item.livePhotoVideoId)) {
          addedProcessed.add(item.livePhotoVideoId!);
        }
      }

      if (addedTrash.isEmpty && addedProcessed.isEmpty) {
        return;
      }

      final nextTrash = <int>{...existingTrash, ...addedTrash};
      final nextProcessed = <int>{...existingProcessed, ...addedProcessed};
      final currentStats = prefs.stats;
      final nextStats = currentStats.copyWith(
        processed: currentStats.processed + itemCountDelta,
        trashed: currentStats.trashed + itemCountDelta,
        savedSize: currentStats.savedSize + addedBytes,
      );

      await prefs.batchUpdate(() async {
        await prefs.setPendingTrashIds(nextTrash);
        await prefs.setProcessedIds(nextProcessed);
        await prefs.setStats(nextStats);
      });
    });
  }

  void _revertTrashAdditionInPreferences(List<MediaItem> targetItems) {
    final prefs = preferences;
    if (prefs == null || targetItems.isEmpty) {
      return;
    }
    _enqueuePreferenceUpdate(() async {
      final existingTrash = prefs.pendingTrashIds;
      final nextTrash = Set<int>.of(existingTrash);
      final nextProcessed = Set<int>.of(prefs.processedIds);
      var removedCount = 0;
      var removedBytes = 0;

      for (final item in targetItems) {
        if (nextTrash.remove(item.id)) {
          removedCount++;
          removedBytes += item.size;
        }
        nextProcessed.remove(item.id);
        if (item.livePhotoVideoId != null) {
          nextTrash.remove(item.livePhotoVideoId);
          nextProcessed.remove(item.livePhotoVideoId);
        }
      }

      final currentStats = prefs.stats;
      final nextStats = currentStats.copyWith(
        processed: (currentStats.processed - removedCount)
            .clamp(0, currentStats.processed),
        trashed: (currentStats.trashed - removedCount)
            .clamp(0, currentStats.trashed),
        savedSize: (currentStats.savedSize - removedBytes)
            .clamp(0, currentStats.savedSize),
      );
      await prefs.batchUpdate(() async {
        await prefs.setPendingTrashIds(nextTrash);
        await prefs.setProcessedIds(nextProcessed);
        await prefs.setStats(nextStats);
      });
    });
  }

  Future<void> _clearPendingTrashInPreferences(Set<int> removedIds) async {
    final prefs = preferences;
    if (prefs == null || removedIds.isEmpty) {
      return;
    }
    _isUpdatingPreferences = true;
    try {
      final nextTrash = Set<int>.of(prefs.pendingTrashIds)
        ..removeAll(removedIds);
      await prefs.setPendingTrashIds(nextTrash);
    } finally {
      _isUpdatingPreferences = false;
    }
  }

  void _enqueuePreferenceUpdate(Future<void> Function() task) {
    _prefsQueue = _prefsQueue.then((_) async {
      if (_isDisposed) {
        return;
      }
      _isUpdatingPreferences = true;
      try {
        await task();
      } finally {
        _isUpdatingPreferences = false;
      }
    });
  }

  void _onMediaRepositoryChanged() {
    if (_isDisposed || _state.isDeleting || !mediaRepository.isInitialLoaded) {
      return;
    }
    final photos = mediaRepository.items
        .where((item) => item.isPhoto)
        .toList(growable: false);
    final nextIds = photos.map((item) => item.id).toSet();
    if (setEquals(nextIds, _lastPhotoIds)) {
      return;
    }
    _currentPhotos = photos;
    _lastPhotoIds = nextIds;
    _ignoredIds.removeWhere((id) => !nextIds.contains(id));

    if (!_hasStartedScan && photos.isNotEmpty && !_state.isScanning) {
      loadAndStartScan();
      return;
    }
    _refreshFindings(photos);
  }

  void _onPreferencesChanged() {
    final prefs = preferences;
    if (_isDisposed || _isUpdatingPreferences || prefs == null) {
      return;
    }
    final latestTrash = prefs.pendingTrashIds;
    if (!setEquals(_state.pendingTrashIds, latestTrash)) {
      _state = _state.copyWith(
        pendingTrashIds: Set<int>.unmodifiable(latestTrash),
      );
      notifyListeners();
      if (_currentPhotos.isNotEmpty) {
        _refreshFindings(_currentPhotos);
      }
    }
  }

  void _onAnalysisChanged() {
    if (_isDisposed) {
      return;
    }
    final isScanning = analysisService.isScanning;
    final progress = analysisService.progress;
    final wasScanning = _state.isScanning;

    _state = _state.copyWith(
      isScanning: isScanning,
      scanProgress: progress,
    );
    notifyListeners();

    if (_currentPhotos.isEmpty) {
      return;
    }

    if (wasScanning && !isScanning) {
      _refreshFindings(_currentPhotos);
    } else if (progress >= 0.05 &&
        progress <= 0.99 &&
        (progress - _lastBucketProgress).abs() >= 0.05) {
      _lastBucketProgress = progress;
      _refreshFindings(_currentPhotos);
    }
  }

  Future<void> _refreshFindings(List<MediaItem> photos) async {
    final token = ++_computeToken;
    final cacheSnapshot = Map<int, MediaAnalysisResult>.of(
      analysisService.cache,
    );
    final ignoredSnapshot = <int>{
      ..._ignoredIds,
      ...?preferences?.pendingTrashIds,
    };

    final findings = await Isolate.run(
      () => computeCleanFindings(
        photos: photos,
        analysisMap: cacheSnapshot,
        ignoredIds: ignoredSnapshot,
      ),
    );

    if (_isDisposed || token != _computeToken) {
      return;
    }

    _state = _state.copyWith(
      similarGroups: findings.similarGroups,
      lowQualityItems: findings.lowQualityItems,
    );
    notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    analysisService.removeListener(_onAnalysisChanged);
    mediaRepository.removeListener(_onMediaRepositoryChanged);
    preferences?.removeListener(_onPreferencesChanged);
    super.dispose();
  }
}

/// 后台 Isolate 聚合后的清理列表结果。
class CleanFindings {
  /// 创建一个清理发现结果对象。
  const CleanFindings({
    required this.similarGroups,
    required this.lowQualityItems,
  });

  /// 相似照片分组。
  final List<SimilarPhotoGroup> similarGroups;

  /// 低质量照片列表。
  final List<LowQualityItem> lowQualityItems;
}

/// 纯函数计算相似照片聚类与低质照片列表，可在后台 Isolate 执行。
CleanFindings computeCleanFindings({
  required List<MediaItem> photos,
  required Map<int, MediaAnalysisResult> analysisMap,
  required Set<int> ignoredIds,
}) {
  final groups = MediaAnalysisService.findSimilarPhotoPairs(
    photos,
    analysisMap,
    ignoredIds: ignoredIds,
  )
      .map(
        (pair) => SimilarPhotoGroup(
          id: pair.first.id,
          photos: List<MediaItem>.unmodifiable(pair),
        ),
      )
      .toList(growable: false);

  final lowQuality = <LowQualityItem>[];
  for (final photo in photos) {
    if (ignoredIds.contains(photo.id)) {
      continue;
    }
    final category = MediaAnalysisService.evaluateLowQuality(
      photo,
      analysisMap[photo.id],
    );
    if (category == null) {
      continue;
    }
    final reason = switch (category) {
      MediaLowQualityCategory.smallFile => LowQualityReason.smallFile,
      MediaLowQualityCategory.lowResolution => LowQualityReason.lowResolution,
      MediaLowQualityCategory.solidColor => LowQualityReason.solidColor,
      MediaLowQualityCategory.underexposed => LowQualityReason.underexposed,
      MediaLowQualityCategory.overexposed => LowQualityReason.overexposed,
      MediaLowQualityCategory.blur => LowQualityReason.blur,
      MediaLowQualityCategory.closedEyes => LowQualityReason.closedEyes,
    };
    lowQuality.add(LowQualityItem(item: photo, reason: reason));
  }

  return CleanFindings(
    similarGroups: List<SimilarPhotoGroup>.unmodifiable(groups),
    lowQualityItems: List<LowQualityItem>.unmodifiable(lowQuality),
  );
}
