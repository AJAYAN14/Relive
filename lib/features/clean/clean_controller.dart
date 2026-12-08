import 'dart:isolate';

import 'package:flutter/foundation.dart';

import '../../core/media/file_operation_service.dart';
import '../../core/media/media_analysis_service.dart';
import '../../core/media/media_repository.dart';
import '../../core/model/media_item.dart';
import '../../core/model/relive_result.dart';
import '../../core/platform/media_analysis_channel.dart';
import 'model/clean_models.dart';

/// 相似照片聚类与低质照片审查控制器。
class CleanController extends ChangeNotifier {
  /// 创建清理模块控制器实例。
  CleanController({
    required this.mediaRepository,
    required this.analysisService,
    required this.fileOperationService,
  }) {
    analysisService.addListener(_onAnalysisChanged);
    loadAndStartScan();
  }

  /// 全局共享媒体仓库。
  final MediaRepository mediaRepository;

  /// 端侧图像分析管理服务。
  final MediaAnalysisService analysisService;

  /// 文件删除与缩略图读取服务。
  final FileOperationService fileOperationService;

  CleanState _state = const CleanState();
  final Set<int> _ignoredIds = <int>{};
  UndoCleanAction? _lastUndoAction;
  List<MediaItem> _currentPhotos = const <MediaItem>[];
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

    if (!mediaRepository.isInitialLoaded && !mediaRepository.isLoading) {
      await mediaRepository.refresh();
    }
    if (_isDisposed || token != _scanToken) {
      return;
    }

    final photos = mediaRepository.items
        .where((item) => item.isPhoto)
        .toList(growable: false);
    _currentPhotos = photos;

    if (photos.isEmpty) {
      _state = _state.copyWith(
        isScanning: false,
        scanProgress: 1.0,
        similarGroups: const <SimilarPhotoGroup>[],
        lowQualityItems: const <LowQualityItem>[],
      );
      notifyListeners();
      return;
    }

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

    final updatedGroups = _state.similarGroups
        .where((entry) => entry.id != group.id)
        .toList(growable: false);
    final updatedTrash = <int>{..._state.pendingTrashIds, ...deletedIds};

    _state = _state.copyWith(
      similarGroups: List<SimilarPhotoGroup>.unmodifiable(updatedGroups),
      pendingTrashIds: Set<int>.unmodifiable(updatedTrash),
      canUndo: true,
    );
    notifyListeners();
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

    final updatedItems = _state.lowQualityItems
        .where((entry) => entry.item.id != item.item.id)
        .toList(growable: false);
    final updatedTrash = wasDeleted
        ? <int>{..._state.pendingTrashIds, item.item.id}
        : _state.pendingTrashIds;

    _state = _state.copyWith(
      lowQualityItems: List<LowQualityItem>.unmodifiable(updatedItems),
      pendingTrashIds: Set<int>.unmodifiable(updatedTrash),
      canUndo: true,
    );
    notifyListeners();
  }

  /// 撤销上一步相似照片选择或低质照片滑卡决策。
  void undoLastAction() {
    final action = _lastUndoAction;
    if (_isDisposed || action == null) {
      return;
    }
    _lastUndoAction = null;

    switch (action) {
      case UndoSimilarDecision(:final deletedIds, :final processedGroup):
        for (final photo in processedGroup.photos) {
          _ignoredIds.remove(photo.id);
        }
        final restoredGroups = <SimilarPhotoGroup>[
          processedGroup,
          ..._state.similarGroups,
        ];
        final restoredTrash = Set<int>.of(_state.pendingTrashIds)
          ..removeAll(deletedIds);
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
          restoredTrash.remove(item.item.id);
        }
        _state = _state.copyWith(
          lowQualityItems: List<LowQualityItem>.unmodifiable(restoredItems),
          pendingTrashIds: Set<int>.unmodifiable(restoredTrash),
          canUndo: false,
        );
    }
    notifyListeners();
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
    final trashIds = _state.pendingTrashIds;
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
        .where((item) => trashIds.contains(item.id))
        .toList(growable: false);

    if (targets.isEmpty) {
      _state = _state.copyWith(
        pendingTrashIds: const <int>{},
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
        _currentPhotos = mediaRepository.items
            .where((item) => item.isPhoto)
            .toList(growable: false);
        _state = _state.copyWith(
          pendingTrashIds: const <int>{},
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
    final ignoredSnapshot = Set<int>.of(_ignoredIds);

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
  const similarityThreshold = 7;
  const timeWindowSec = 120;
  const minFileSizeBytes = 50 * 1024;
  const minPixelsThreshold = 500000;
  const solidColorStdDevThreshold = 5.0;
  const underexposedThreshold = 40;
  const overexposedThreshold = 220;
  const blurVarianceThreshold = 100.0;

  final groups = <SimilarPhotoGroup>[];
  final visited = Set<int>.of(ignoredIds);
  final sortedPhotos = List<MediaItem>.of(photos)
    ..sort((a, b) => b.dateAdded.compareTo(a.dateAdded));

  for (var i = 0; i < sortedPhotos.length; i++) {
    final current = sortedPhotos[i];
    if (visited.contains(current.id)) {
      continue;
    }
    final currentHash = analysisMap[current.id]?.dHash;
    if (currentHash == null || currentHash == 0) {
      continue;
    }

    for (var j = i + 1; j < sortedPhotos.length; j++) {
      final next = sortedPhotos[j];
      if (visited.contains(next.id)) {
        continue;
      }
      if ((current.dateAdded - next.dateAdded).abs() > timeWindowSec) {
        break;
      }
      final nextHash = analysisMap[next.id]?.dHash;
      if (nextHash == null) {
        continue;
      }
      if (MediaAnalysisService.hammingDistance(currentHash, nextHash) <=
          similarityThreshold) {
        final isLiveVsStatic = current.isLivePhoto != next.isLivePhoto;
        final isSameMoment = (current.dateAdded - next.dateAdded).abs() <= 2;
        if (isLiveVsStatic && isSameMoment) {
          continue;
        }
        groups.add(
          SimilarPhotoGroup(
            id: current.id,
            photos: List<MediaItem>.unmodifiable(<MediaItem>[current, next]),
          ),
        );
        visited.add(current.id);
        visited.add(next.id);
        break;
      }
    }
  }

  final lowQuality = <LowQualityItem>[];
  for (final photo in photos) {
    if (ignoredIds.contains(photo.id)) {
      continue;
    }
    LowQualityReason? reason;
    if (photo.size < minFileSizeBytes) {
      reason = LowQualityReason.smallFile;
    } else if (photo.width > 0 &&
        photo.height > 0 &&
        photo.width * photo.height < minPixelsThreshold) {
      reason = LowQualityReason.lowResolution;
    }

    if (reason != null) {
      lowQuality.add(LowQualityItem(item: photo, reason: reason));
      continue;
    }

    final analysis = analysisMap[photo.id];
    if (analysis == null) {
      continue;
    }
    if (analysis.solidColorStdDev < solidColorStdDevThreshold) {
      reason = LowQualityReason.solidColor;
    } else {
      final displayLower = photo.displayName.toLowerCase();
      final bucketLower = photo.bucketName.toLowerCase();
      final isScreenshot = displayLower.contains('screenshot') ||
          photo.displayName.contains('截屏') ||
          bucketLower.contains('screenshot') ||
          photo.bucketName.contains('截屏');
      if (!isScreenshot) {
        if (analysis.exposureAvg < underexposedThreshold) {
          reason = LowQualityReason.underexposed;
        } else if (analysis.exposureAvg > overexposedThreshold) {
          reason = LowQualityReason.overexposed;
        } else if (analysis.blurVariance < blurVarianceThreshold) {
          reason = LowQualityReason.blur;
        }
      }
      if (reason == null && analysis.hasClosedEyes) {
        reason = LowQualityReason.closedEyes;
      }
    }

    if (reason != null) {
      lowQuality.add(LowQualityItem(item: photo, reason: reason));
    }
  }

  return CleanFindings(
    similarGroups: List<SimilarPhotoGroup>.unmodifiable(groups),
    lowQualityItems: List<LowQualityItem>.unmodifiable(lowQuality),
  );
}
