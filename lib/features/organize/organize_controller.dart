import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

import '../../../core/media/file_operation_service.dart';
import '../../../core/media/media_analysis_service.dart';
import '../../../core/media/media_repository.dart';
import '../../../core/model/media_item.dart';
import '../../../core/model/relive_result.dart';
import '../../../core/model/swipe_direction.dart';
import '../../../core/model/undo_action.dart';
import '../../../core/model/undo_animation_target.dart';
import '../../../core/platform/sound_effect_channel.dart';
import '../../../core/preferences/preferences_service.dart';
import '../../../core/ui/relive_thumbnail.dart';
import 'model/organize_models.dart';

/// 相册滑卡整理主流程状态控制器。
class OrganizeController extends ChangeNotifier {
  /// 创建整理控制器实例。
  OrganizeController({
    required this.mediaRepository,
    required this.fileOperationService,
    required this.analysisService,
    required this.preferences,
    required this.soundEffectPlayer,
  }) {
    _state = OrganizeState(
      isLoading: !mediaRepository.isInitialLoaded || mediaRepository.isLoading,
      allMedia: mediaRepository.items,
      processedIds: Set<int>.unmodifiable(preferences.processedIds),
      pendingTrashIds: Set<int>.unmodifiable(preferences.pendingTrashIds),
      likedIds: Set<int>.unmodifiable(preferences.likedIds),
      movedIds: Set<int>.unmodifiable(preferences.movedIds),
      filterFolder: preferences.filterFolder,
      filterType: preferences.filterType,
      filterMonth: preferences.filterMonth,
      isScanning: analysisService.isScanning,
      scanProgress: analysisService.progress,
      scanRatePerMinute: analysisService.scanRatePerMinute,
      lowQualityCount: analysisService.countLowQualityPhotos(
        mediaRepository.items,
        ignoredIds: preferences.pendingTrashIds,
      ),
      similarCount: analysisService.countSimilarPhotos(
        mediaRepository.items,
        ignoredIds: preferences.pendingTrashIds,
      ),
    );

    mediaRepository.addListener(_onRepositoryChanged);
    analysisService.addListener(_onAnalysisChanged);
    preferences.addListener(_onPreferencesChanged);

    if (mediaRepository.isInitialLoaded) {
      loadNewBatch(incrementToken: true);
    } else if (!mediaRepository.isLoading) {
      unawaited(mediaRepository.refresh());
    }
  }

  /// 全局共享媒体仓库。
  final MediaRepository mediaRepository;

  /// 文件移动、删除、缩略图读取与分享服务。
  final FileOperationService fileOperationService;

  /// 端侧视觉分析服务。
  final MediaAnalysisService analysisService;

  /// 本地偏好与持久状态服务。
  final PreferencesService preferences;

  /// 交互音效播放器。
  final SoundEffectPlayer soundEffectPlayer;

  final math.Random _random = math.Random();
  final DateFormat _monthFormat = DateFormat('yyyy-MM');

  OrganizeState _state = const OrganizeState();
  Timer? _comboResetTimer;
  int _lastUndoTimeMs = 0;
  bool _hasLoadedInitialBatch = false;
  bool _isDisposed = false;

  /// 当前只读界面状态。
  OrganizeState get state => _state;

  /// 当前偏好设置是否允许触觉反馈。
  bool get isHapticsEnabled => preferences.isHapticsEnabled;

  /// 当前视频卡片是否默认静音。
  bool get muteVideos => preferences.muteVideos;

  /// 当前卡片堆深度排序/扫描状态同步监听。
  void _onRepositoryChanged() {
    if (_isDisposed) {
      return;
    }
    final items = mediaRepository.items;
    final itemById = <int, MediaItem>{
      for (final item in items) item.id: item,
    };
    final pendingTrash = preferences.pendingTrashIds;
    final filteredQueue = <MediaItem>[];
    for (final item in _state.queue) {
      final latest = itemById[item.id];
      if (latest == null || pendingTrash.contains(latest.id)) {
        continue;
      }
      if (latest.livePhotoVideoId != null &&
          pendingTrash.contains(latest.livePhotoVideoId)) {
        continue;
      }
      filteredQueue.add(latest);
    }
    final filteredUndo = _state.undoStack
        .where((action) => itemById.containsKey(action.item.id))
        .toList(growable: false);
    final filteredMonthly = <MediaItem>[
      for (final item in _state.selectedMonthlyItems) ?itemById[item.id],
    ];
    final similarCount = analysisService.countSimilarPhotos(
      items,
      ignoredIds: pendingTrash,
    );

    _state = _state.copyWith(
      isLoading: !mediaRepository.isInitialLoaded || mediaRepository.isLoading,
      allMedia: items,
      queue: List<MediaItem>.unmodifiable(filteredQueue),
      undoStack: List<UndoAction>.unmodifiable(filteredUndo),
      selectedMonthlyItems: List<MediaItem>.unmodifiable(filteredMonthly),
      similarCount: similarCount,
    );

    if (!_hasLoadedInitialBatch && mediaRepository.isInitialLoaded) {
      _hasLoadedInitialBatch = true;
      loadNewBatch(incrementToken: true);
      return;
    }

    _refreshFolderOptionsAndRemaining();
    notifyListeners();
  }

  void _onAnalysisChanged() {
    if (_isDisposed) {
      return;
    }
    final items = mediaRepository.items;
    final pendingTrash = preferences.pendingTrashIds;
    final similarCount = analysisService.countSimilarPhotos(
      items,
      ignoredIds: pendingTrash,
    );
    _state = _state.copyWith(
      isScanning: analysisService.isScanning,
      scanProgress: analysisService.progress,
      scanRatePerMinute: analysisService.scanRatePerMinute,
      lowQualityCount: analysisService.countLowQualityPhotos(
        items,
        ignoredIds: pendingTrash,
      ),
      similarCount: similarCount,
    );
    notifyListeners();
  }

  void _onPreferencesChanged() {
    if (_isDisposed) {
      return;
    }
    final processed = preferences.processedIds;
    final pendingTrash = preferences.pendingTrashIds;
    final filteredQueue = _state.queue
        .where(
          (item) =>
              !processed.contains(item.id) &&
              !pendingTrash.contains(item.id) &&
              (item.livePhotoVideoId == null ||
                  (!processed.contains(item.livePhotoVideoId) &&
                      !pendingTrash.contains(item.livePhotoVideoId))),
        )
        .toList(growable: false);

    _state = _state.copyWith(
      queue: List<MediaItem>.unmodifiable(filteredQueue),
      processedIds: Set<int>.unmodifiable(processed),
      pendingTrashIds: Set<int>.unmodifiable(pendingTrash),
      likedIds: Set<int>.unmodifiable(preferences.likedIds),
      movedIds: Set<int>.unmodifiable(preferences.movedIds),
      filterFolder: preferences.filterFolder,
      filterType: preferences.filterType,
      filterMonth: preferences.filterMonth,
    );
    _refreshFolderOptionsAndRemaining();
    notifyListeners();
  }

  /// 切换浮层界面（过滤器 / 月度列表 / 月度专场 / 待删核对 / 深度整理）。
  void openOverlay(OrganizeOverlay overlay) {
    if (_isDisposed) {
      return;
    }
    _state = _state.copyWith(activeOverlay: overlay);
    notifyListeners();
  }

  /// 关闭当前浮层并返回主卡片堆。
  void closeOverlay() {
    openOverlay(OrganizeOverlay.none);
  }

  /// 进入特定月份专场滑卡整理视图。
  void openMonthlyReview(String monthKey, List<MediaItem> monthItems) {
    if (_isDisposed) {
      return;
    }
    _state = _state.copyWith(
      selectedMonthlyKey: monthKey,
      selectedMonthlyItems: List<MediaItem>.unmodifiable(monthItems),
      activeOverlay: OrganizeOverlay.monthlyReview,
    );
    notifyListeners();
  }

  /// 依据当前偏好筛选与排序策略加载下一批整理队列。
  void loadNewBatch({bool incrementToken = true}) {
    if (_isDisposed) {
      return;
    }

    final allItems = mediaRepository.items;
    final processed = preferences.processedIds;
    final pendingTrash = preferences.pendingTrashIds;
    final folder = preferences.filterFolder;
    final type = preferences.filterType;
    final month = preferences.filterMonth;

    final filtered = _filterItems(
      allItems: allItems,
      folder: folder,
      type: type,
      month: month,
      pendingTrash: pendingTrash,
    );

    final unprocessed = filtered
        .where((item) => !processed.contains(item.id))
        .toList(growable: true);

    final isFullAlbumDone = allItems.isNotEmpty &&
        folder == 'All' &&
        type == 'All' &&
        month == 'All' &&
        unprocessed.isEmpty;

    if (preferences.queueOrder == 'time') {
      unprocessed.sort((a, b) => b.dateAdded.compareTo(a.dateAdded));
    } else {
      unprocessed.shuffle(_random);
    }

    final batchLimit = preferences.batchSize.clamp(4, 100);
    final batch = unprocessed.take(batchLimit).toList(growable: false);
    final remaining = math.max(0, unprocessed.length - batch.length);

    final folderOptions = _buildDropFolders(
      allItems: allItems,
      pendingTrash: pendingTrash,
      currentFilterFolder: folder,
    );
    final filterFolders = _buildFilterFolders(
      allItems: allItems,
      pendingTrash: pendingTrash,
    );

    _hasLoadedInitialBatch = true;
    _state = _state.copyWith(
      isLoading: false,
      allMedia: allItems,
      queue: List<MediaItem>.unmodifiable(batch),
      batchTotalCount: batch.length,
      remainingCount: remaining,
      processedIds: Set<int>.unmodifiable(processed),
      pendingTrashIds: Set<int>.unmodifiable(pendingTrash),
      likedIds: Set<int>.unmodifiable(preferences.likedIds),
      movedIds: Set<int>.unmodifiable(preferences.movedIds),
      folderList: folderOptions,
      filterFolderList: filterFolders,
      filterFolder: folder,
      filterType: type,
      filterMonth: month,
      undoStack: const <UndoAction>[],
      clearUndoAnimationTarget: true,
      isFullAlbumDone: isFullAlbumDone,
      batchAnimationToken: incrementToken
          ? _state.batchAnimationToken + 1
          : _state.batchAnimationToken,
    );
    notifyListeners();
  }

  /// 应用新的筛选维度并刷新整理队列。
  Future<void> applyFilters({
    required String folder,
    required String type,
    required String month,
  }) async {
    await preferences.batchUpdate(() async {
      await preferences.setFilterFolder(folder);
      await preferences.setFilterType(type);
      await preferences.setFilterMonth(month);
    });
    if (_isDisposed) {
      return;
    }
    _state = _state.copyWith(activeOverlay: OrganizeOverlay.none);
    loadNewBatch(incrementToken: true);
  }

  /// 仅按月份快速切换筛选（来自月度列表直接点选全量或月份筛选）。
  Future<void> applyMonthFilter(String month) async {
    await preferences.setFilterMonth(month);
    if (_isDisposed) {
      return;
    }
    _state = _state.copyWith(activeOverlay: OrganizeOverlay.none);
    loadNewBatch(incrementToken: true);
  }

  /// 调起系统原生分享当前媒体。
  Future<void> shareMedia(MediaItem item) {
    return fileOperationService.shareMedia(item);
  }

  /// 对当前队列首张卡片触发指定方向的整理动作。
  Future<void> triggerSwipeAction(SwipeDirection direction) async {
    if (_isDisposed || _state.queue.isEmpty) {
      return;
    }
    await handleSwipe(_state.queue.first, direction);
  }

  /// 处理卡片左滑删除、右滑喜欢或上滑保留手势动作。
  Future<void> handleSwipe(MediaItem item, SwipeDirection direction) async {
    if (_isDisposed) {
      return;
    }

    final processed = Set<int>.of(preferences.processedIds)..add(item.id);
    if (item.livePhotoVideoId != null) {
      processed.add(item.livePhotoVideoId!);
    }

    final pendingTrash = Set<int>.of(preferences.pendingTrashIds);
    final liked = Set<int>.of(preferences.likedIds);
    var stats = preferences.stats;
    late final UndoAction undoAction;

    switch (direction) {
      case SwipeDirection.left:
        pendingTrash.add(item.id);
        if (item.livePhotoVideoId != null) {
          pendingTrash.add(item.livePhotoVideoId!);
        }
        stats = stats.copyWith(
          processed: stats.processed + 1,
          trashed: stats.trashed + 1,
          savedSize: stats.savedSize + item.size,
        );
        undoAction = UndoTrash(item: item);
        unawaited(soundEffectPlayer.playDelete());
      case SwipeDirection.right:
        liked.add(item.id);
        stats = stats.copyWith(processed: stats.processed + 1);
        undoAction = UndoLike(item: item);
        unawaited(soundEffectPlayer.playLike());
      case SwipeDirection.up:
        stats = stats.copyWith(
          processed: stats.processed + 1,
          skipped: stats.skipped + 1,
        );
        undoAction = UndoKeep(item: item);
        unawaited(soundEffectPlayer.playSwipe());
      case SwipeDirection.down:
        return;
    }

    final nextQueue =
        _state.queue.where((element) => element.id != item.id).toList();
    final nextUndoStack = List<UndoAction>.of(_state.undoStack)..add(undoAction);

    _bumpCombo();

    _state = _state.copyWith(
      queue: List<MediaItem>.unmodifiable(nextQueue),
      processedIds: Set<int>.unmodifiable(processed),
      pendingTrashIds: Set<int>.unmodifiable(pendingTrash),
      likedIds: Set<int>.unmodifiable(liked),
      undoStack: List<UndoAction>.unmodifiable(nextUndoStack),
    );
    notifyListeners();

    await preferences.batchUpdate(() async {
      await preferences.setProcessedIds(processed);
      await preferences.setPendingTrashIds(pendingTrash);
      await preferences.setLikedIds(liked);
      await preferences.setStats(stats);
    });

    if (!_isDisposed && nextQueue.isEmpty) {
      if (preferences.autoAdvanceBatch && _state.remainingCount > 0) {
        loadNewBatch(incrementToken: true);
      } else {
        _refreshIsFullAlbumDone();
      }
    }
  }

  /// 将当前顶部卡片拖拽移动归类至指定或新建的相册目录。
  Future<bool> moveToFolder(
    MediaItem item,
    String destinationFolder, {
    bool isNewFolder = false,
  }) async {
    if (_isDisposed) {
      return false;
    }

    final cleanFolder = destinationFolder.trim();
    if (cleanFolder.isEmpty ||
        cleanFolder.toLowerCase() == item.bucketName.toLowerCase()) {
      return false;
    }

    unawaited(soundEffectPlayer.playSwipe());
    final moveResult = await fileOperationService.moveMedia(
      items: <MediaItem>[item],
      destinationFolder: cleanFolder,
    );
    final succeeded = switch (moveResult) {
      ReliveSuccess<bool>(:final value) => value,
      ReliveFailure<bool>() => false,
    };

    if (!succeeded || _isDisposed) {
      return false;
    }

    final processed = Set<int>.of(preferences.processedIds)..add(item.id);
    final moved = Set<int>.of(preferences.movedIds)..add(item.id);
    if (item.livePhotoVideoId != null) {
      processed.add(item.livePhotoVideoId!);
      moved.add(item.livePhotoVideoId!);
    }
    final userCreated = Set<String>.of(preferences.userCreatedFolders);
    if (isNewFolder) {
      userCreated.add(cleanFolder);
    }

    final usage = Map<String, int>.of(preferences.folderUsage);
    usage[cleanFolder] = (usage[cleanFolder] ?? 0) + 1;
    final lastUsed = Map<String, int>.of(preferences.folderLastUsed);
    lastUsed[cleanFolder] = DateTime.now().millisecondsSinceEpoch;

    final stats = preferences.stats;
    final updatedStats = stats.copyWith(processed: stats.processed + 1);

    final nextQueue =
        _state.queue.where((element) => element.id != item.id).toList();
    final undoAction = UndoMove(
      item: item,
      sourceParentPath: item.bucketName,
      targetFolder: cleanFolder,
      isNewFolder: isNewFolder,
    );
    final nextUndoStack = List<UndoAction>.of(_state.undoStack)..add(undoAction);

    _bumpCombo();

    _state = _state.copyWith(
      queue: List<MediaItem>.unmodifiable(nextQueue),
      processedIds: Set<int>.unmodifiable(processed),
      movedIds: Set<int>.unmodifiable(moved),
      undoStack: List<UndoAction>.unmodifiable(nextUndoStack),
    );
    notifyListeners();

    await preferences.batchUpdate(() async {
      await preferences.setProcessedIds(processed);
      await preferences.setMovedIds(moved);
      if (isNewFolder) {
        await preferences.setUserCreatedFolders(userCreated);
      }
      await preferences.setFolderUsage(usage);
      await preferences.setFolderLastUsed(lastUsed);
      await preferences.setStats(updatedStats);
    });

    if (!_isDisposed) {
      _refreshFolderOptionsAndRemaining();
      if (nextQueue.isEmpty &&
          preferences.autoAdvanceBatch &&
          _state.remainingCount > 0) {
        loadNewBatch(incrementToken: true);
      } else {
        notifyListeners();
      }
    }
    return true;
  }

  /// 撤销最近一次滑动操作（带 300ms 防连点节流）并触发卡片飞回动画。
  Future<void> handleUndo() async {
    if (_isDisposed || _state.undoStack.isEmpty) {
      return;
    }
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (nowMs - _lastUndoTimeMs < 300) {
      return;
    }
    _lastUndoTimeMs = nowMs;

    final nextStack = List<UndoAction>.of(_state.undoStack);
    final last = nextStack.removeLast();

    final revert = await _revertUndoAction(last);

    if (_isDisposed || !revert.ok) {
      return;
    }
    final restoredQueue = <MediaItem>[
      revert.restoredItem,
      ..._state.queue.where((e) => e.id != revert.restoredItem.id),
    ];
    _state = _state.copyWith(
      queue: List<MediaItem>.unmodifiable(restoredQueue),
      undoStack: List<UndoAction>.unmodifiable(nextStack),
      undoAnimationTarget: UndoAnimationTarget(
        itemId: revert.restoredItem.id,
        direction: last.direction,
        token: nowMs,
      ),
      isFullAlbumDone: false,
    );
    _refreshFolderOptionsAndRemaining();
    notifyListeners();
  }

  /// 清除撤销飞回动画令牌。
  void clearUndoAnimation() {
    if (_isDisposed || _state.undoAnimationTarget == null) {
      return;
    }
    _state = _state.copyWith(clearUndoAnimationTarget: true);
    notifyListeners();
  }

  /// 月度专场复查内处理滑卡手势并实时同步全局偏好和统计。
  Future<void> handleMonthlySwipe(MediaItem item, SwipeDirection direction) async {
    if (_isDisposed) {
      return;
    }
    final processed = Set<int>.of(preferences.processedIds)..add(item.id);
    if (item.livePhotoVideoId != null) {
      processed.add(item.livePhotoVideoId!);
    }
    final pendingTrash = Set<int>.of(preferences.pendingTrashIds);
    final liked = Set<int>.of(preferences.likedIds);
    var stats = preferences.stats;

    switch (direction) {
      case SwipeDirection.left:
        pendingTrash.add(item.id);
        if (item.livePhotoVideoId != null) {
          pendingTrash.add(item.livePhotoVideoId!);
        }
        stats = stats.copyWith(
          processed: stats.processed + 1,
          trashed: stats.trashed + 1,
          savedSize: stats.savedSize + item.size,
        );
        unawaited(soundEffectPlayer.playDelete());
      case SwipeDirection.right:
        liked.add(item.id);
        stats = stats.copyWith(processed: stats.processed + 1);
        unawaited(soundEffectPlayer.playLike());
      case SwipeDirection.up:
        stats = stats.copyWith(
          processed: stats.processed + 1,
          skipped: stats.skipped + 1,
        );
        unawaited(soundEffectPlayer.playSwipe());
      case SwipeDirection.down:
        return;
    }

    await preferences.batchUpdate(() async {
      await preferences.setProcessedIds(processed);
      await preferences.setPendingTrashIds(pendingTrash);
      await preferences.setLikedIds(liked);
      await preferences.setStats(stats);
    });
    _refreshFolderOptionsAndRemaining();
    notifyListeners();
  }

  /// 月度专场复查内撤销最近一步动作。
  Future<bool> handleMonthlyUndo(UndoAction action) async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (nowMs - _lastUndoTimeMs < 300) {
      return false;
    }
    _lastUndoTimeMs = nowMs;
    final revert = await _revertUndoAction(action);
    if (_isDisposed || !revert.ok) {
      return false;
    }
    _refreshFolderOptionsAndRemaining();
    notifyListeners();
    return true;
  }

  /// 释放当前过滤范围内仅保留过（未喜欢/未删/未移动）的媒体以便再次整理。
  Future<void> releaseKeptMedia() async {
    if (_isDisposed) {
      return;
    }
    final allItems = mediaRepository.items;
    final processed = Set<int>.of(preferences.processedIds);
    final pendingTrash = preferences.pendingTrashIds;
    final liked = preferences.likedIds;
    final moved = preferences.movedIds;

    final scoped = _filterItems(
      allItems: allItems,
      folder: _state.filterFolder,
      type: _state.filterType,
      month: _state.filterMonth,
      pendingTrash: pendingTrash,
    );

    final toReleaseItems = scoped
        .where(
          (item) =>
              processed.contains(item.id) &&
              !liked.contains(item.id) &&
              !pendingTrash.contains(item.id) &&
              !moved.contains(item.id),
        )
        .toList(growable: false);

    if (toReleaseItems.isNotEmpty) {
      for (final item in toReleaseItems) {
        processed.remove(item.id);
        final pairedVideoId = item.livePhotoVideoId;
        if (pairedVideoId != null &&
            !liked.contains(pairedVideoId) &&
            !pendingTrash.contains(pairedVideoId) &&
            !moved.contains(pairedVideoId)) {
          processed.remove(pairedVideoId);
        }
      }
      final stats = preferences.stats;
      await preferences.batchUpdate(() async {
        await preferences.setProcessedIds(processed);
        await preferences.setStats(
          stats.copyWith(
            processed: (stats.processed - toReleaseItems.length)
                .clamp(0, stats.processed),
            skipped: (stats.skipped - toReleaseItems.length)
                .clamp(0, stats.skipped),
          ),
        );
      });
    }
    loadNewBatch(incrementToken: true);
  }

  /// 批量提交待删废纸篓项至系统回收站。
  Future<bool> deleteSelectedPendingTrash(List<MediaItem> selectedItems) async {
    if (selectedItems.isEmpty) {
      closeOverlay();
      return true;
    }
    final result = await fileOperationService.deleteMedia(
      items: selectedItems,
      moveToTrash: true,
    );
    final succeeded = switch (result) {
      ReliveSuccess<bool>(:final value) => value,
      ReliveFailure<bool>() => false,
    };

    if (!succeeded || _isDisposed) {
      return false;
    }

    final pendingTrash = Set<int>.of(preferences.pendingTrashIds);
    for (final item in selectedItems) {
      pendingTrash.remove(item.id);
      if (item.livePhotoVideoId != null) {
        pendingTrash.remove(item.livePhotoVideoId);
      }
    }
    await preferences.setPendingTrashIds(pendingTrash);
    ReliveThumbnail.clearMemoryCache();

    _state = _state.copyWith(
      pendingTrashIds: Set<int>.unmodifiable(pendingTrash),
      activeOverlay: OrganizeOverlay.none,
    );
    loadNewBatch(incrementToken: false);
    return true;
  }

  /// 将指定的待删项移出废纸篓队列并标记为保留。
  Future<int> removeSelectedPendingTrash(List<MediaItem> selectedItems) async {
    if (_isDisposed || selectedItems.isEmpty) {
      return 0;
    }
    final pendingTrash = Set<int>.of(preferences.pendingTrashIds);
    var removedCount = 0;
    var removedBytes = 0;

    for (final item in selectedItems) {
      if (pendingTrash.remove(item.id)) {
        removedCount++;
        removedBytes += item.size;
      }
      if (item.livePhotoVideoId != null) {
        pendingTrash.remove(item.livePhotoVideoId);
      }
    }

    if (removedCount == 0) {
      return 0;
    }

    final currentStats = preferences.stats;
    final updatedStats = currentStats.copyWith(
      trashed: (currentStats.trashed - removedCount).clamp(
        0,
        currentStats.trashed,
      ),
      savedSize: (currentStats.savedSize - removedBytes).clamp(
        0,
        currentStats.savedSize,
      ),
      skipped: currentStats.skipped + removedCount,
    );

    await preferences.batchUpdate(() async {
      await preferences.setPendingTrashIds(pendingTrash);
      await preferences.setStats(updatedStats);
    });

    if (_isDisposed) {
      return removedCount;
    }

    final nextState = _state.copyWith(
      pendingTrashIds: Set<int>.unmodifiable(pendingTrash),
    );
    _state = nextState.copyWith(
      activeOverlay:
          nextState.pendingTrashItems.isEmpty || pendingTrash.isEmpty
              ? OrganizeOverlay.none
              : nextState.activeOverlay,
    );
    _refreshFolderOptionsAndRemaining();
    notifyListeners();
    return removedCount;
  }

  /// 按需读取卡片完整 EXIF 参数，并同步回全局仓库。
  Future<MediaItem> loadExif(MediaItem item) async {
    final result = await mediaRepository.loadExif(item);
    return switch (result) {
      ReliveSuccess<MediaItem>(:final value) => value,
      ReliveFailure<MediaItem>() => item,
    };
  }

  /// 提取或解析可供 `PhotoCard` 直接播放的视频地址。
  Future<String?> resolvePlayableVideo(MediaItem item) {
    return fileOperationService.resolvePlayableVideo(item);
  }

  /// 启动端侧视觉分析深整理后台扫描。
  Future<void> triggerDeepScan() async {
    if (analysisService.isScanning || mediaRepository.items.isEmpty) {
      return;
    }
    await analysisService.startScan(mediaRepository.items);
  }

  /// 通知外部组件释放当前播放音效等。
  Future<void> playStartSound() => soundEffectPlayer.playStart();

  /// 从仓库和偏好刷新状态（常用于页签切换回 `Organize` 时同步清理/压缩造成的变动）。
  void syncFromDependencies() {
    if (_isDisposed) {
      return;
    }
    final allItems = mediaRepository.items;
    final pendingTrash = preferences.pendingTrashIds;
    final validQueueIds = allItems.map((e) => e.id).toSet();
    final filteredQueue = _state.queue
        .where(
          (item) =>
              validQueueIds.contains(item.id) && !pendingTrash.contains(item.id),
        )
        .toList(growable: false);

    if (filteredQueue.length != _state.queue.length ||
        preferences.batchSize != _state.batchTotalCount && _state.queue.isEmpty) {
      _state = _state.copyWith(
        allMedia: allItems,
        queue: List<MediaItem>.unmodifiable(filteredQueue),
        pendingTrashIds: Set<int>.unmodifiable(pendingTrash),
      );
      _refreshFolderOptionsAndRemaining();
      notifyListeners();
    } else {
      _refreshFolderOptionsAndRemaining();
      notifyListeners();
    }
  }

  Future<({bool ok, MediaItem restoredItem})> _revertUndoAction(
    UndoAction action,
  ) async {
    final processed = Set<int>.of(preferences.processedIds)
      ..remove(action.item.id);
    if (action.item.livePhotoVideoId != null) {
      processed.remove(action.item.livePhotoVideoId);
    }

    final pendingTrash = Set<int>.of(preferences.pendingTrashIds);
    final liked = Set<int>.of(preferences.likedIds);
    final moved = Set<int>.of(preferences.movedIds);
    final usage = Map<String, int>.of(preferences.folderUsage);
    final userCreated = Set<String>.of(preferences.userCreatedFolders);
    var updateMoveFolderMeta = false;
    var restoredItem = action.item;
    var stats = preferences.stats;

    switch (action) {
      case UndoTrash(:final item):
        pendingTrash.remove(item.id);
        if (item.livePhotoVideoId != null) {
          pendingTrash.remove(item.livePhotoVideoId);
        }
        stats = stats.copyWith(
          processed: (stats.processed - 1).clamp(0, stats.processed),
          trashed: (stats.trashed - 1).clamp(0, stats.trashed),
          savedSize: (stats.savedSize - item.size).clamp(0, stats.savedSize),
        );
      case UndoLike(:final item):
        liked.remove(item.id);
        stats = stats.copyWith(
          processed: (stats.processed - 1).clamp(0, stats.processed),
        );
      case UndoKeep():
        stats = stats.copyWith(
          processed: (stats.processed - 1).clamp(0, stats.processed),
          skipped: (stats.skipped - 1).clamp(0, stats.skipped),
        );
      case UndoMove(
          :final item,
          :final sourceParentPath,
          :final targetFolder,
          :final isNewFolder,
        ):
        final cleanSource = sourceParentPath.trim();
        if (cleanSource.isEmpty) {
          return (ok: false, restoredItem: item);
        }

        final currentItem = _findLatestMovedItem(
          original: item,
          targetFolder: targetFolder,
        );
        if (currentItem == null) {
          return (ok: false, restoredItem: item);
        }

        if (currentItem.bucketName.toLowerCase() != cleanSource.toLowerCase()) {
          final revertMoveResult = await fileOperationService.moveMedia(
            items: <MediaItem>[currentItem],
            destinationFolder: cleanSource,
          );
          final moveSucceeded = switch (revertMoveResult) {
            ReliveSuccess<bool>(:final value) => value,
            ReliveFailure<bool>() => false,
          };
          if (!moveSucceeded || _isDisposed) {
            return (ok: false, restoredItem: item);
          }
        }

        moved.remove(item.id);
        moved.remove(currentItem.id);
        if (item.livePhotoVideoId != null) {
          moved.remove(item.livePhotoVideoId);
        }
        if (currentItem.livePhotoVideoId != null) {
          processed.remove(currentItem.livePhotoVideoId);
          moved.remove(currentItem.livePhotoVideoId);
        }

        final remainingUsage = (usage[targetFolder] ?? 0) - 1;
        if (remainingUsage > 0) {
          usage[targetFolder] = remainingUsage;
        } else {
          usage.remove(targetFolder);
        }
        if (isNewFolder && remainingUsage <= 0) {
          final hasRemainingInTarget = mediaRepository.items.any(
            (candidate) =>
                candidate.bucketName.toLowerCase() == targetFolder.toLowerCase(),
          );
          if (!hasRemainingInTarget) {
            userCreated.remove(targetFolder);
          }
        }
        updateMoveFolderMeta = true;
        stats = stats.copyWith(
          processed: (stats.processed - 1).clamp(0, stats.processed),
        );

        restoredItem = _findLatestMovedItem(
              original: item,
              targetFolder: cleanSource,
            ) ??
            mediaRepository.findMediaItem(currentItem.id) ??
            currentItem.copyWith(bucketName: cleanSource);
    }

    await preferences.batchUpdate(() async {
      await preferences.setProcessedIds(processed);
      await preferences.setPendingTrashIds(pendingTrash);
      await preferences.setLikedIds(liked);
      await preferences.setMovedIds(moved);
      if (updateMoveFolderMeta) {
        await preferences.setFolderUsage(usage);
        await preferences.setUserCreatedFolders(userCreated);
      }
      await preferences.setStats(stats);
    });

    if (!_isDisposed) {
      _state = _state.copyWith(
        processedIds: Set<int>.unmodifiable(processed),
        pendingTrashIds: Set<int>.unmodifiable(pendingTrash),
        likedIds: Set<int>.unmodifiable(liked),
        movedIds: Set<int>.unmodifiable(moved),
      );
    }
    return (ok: true, restoredItem: restoredItem);
  }

  MediaItem? _findLatestMovedItem({
    required MediaItem original,
    required String targetFolder,
  }) {
    final direct = mediaRepository.findMediaItem(original.id);
    if (direct != null) {
      return direct;
    }
    for (final candidate in mediaRepository.items) {
      if (candidate.displayName == original.displayName &&
          candidate.dateAdded == original.dateAdded &&
          candidate.bucketName.toLowerCase() == targetFolder.toLowerCase()) {
        return candidate;
      }
    }
    return null;
  }

  void _bumpCombo() {
    _comboResetTimer?.cancel();
    _state = _state.copyWith(comboCount: _state.comboCount + 1);
    _comboResetTimer = Timer(const Duration(seconds: 3), () {
      if (!_isDisposed) {
        _state = _state.copyWith(comboCount: 0);
        notifyListeners();
      }
    });
  }

  void _refreshFolderOptionsAndRemaining() {
    final allItems = mediaRepository.items;
    final processed = preferences.processedIds;
    final pendingTrash = preferences.pendingTrashIds;
    final filtered = _filterItems(
      allItems: allItems,
      folder: _state.filterFolder,
      type: _state.filterType,
      month: _state.filterMonth,
      pendingTrash: pendingTrash,
    );
    final queueIds = _state.queue.map((e) => e.id).toSet();
    final remaining = filtered
        .where((item) => !processed.contains(item.id) && !queueIds.contains(item.id))
        .length;

    _state = _state.copyWith(
      remainingCount: remaining,
      folderList: _buildDropFolders(
        allItems: allItems,
        pendingTrash: pendingTrash,
        currentFilterFolder: _state.filterFolder,
      ),
      filterFolderList: _buildFilterFolders(
        allItems: allItems,
        pendingTrash: pendingTrash,
      ),
      similarCount: analysisService.countSimilarPhotos(
        allItems,
        ignoredIds: pendingTrash,
      ),
      lowQualityCount: analysisService.countLowQualityPhotos(
        allItems,
        ignoredIds: pendingTrash,
      ),
    );
    _refreshIsFullAlbumDone();
  }

  void _refreshIsFullAlbumDone() {
    final allItems = mediaRepository.items;
    final processed = preferences.processedIds;
    final pendingTrash = preferences.pendingTrashIds;
    final isAllDone = allItems.isNotEmpty &&
        !_state.isFilterActive &&
        allItems
            .where((item) => !pendingTrash.contains(item.id))
            .every((item) => processed.contains(item.id));
    if (isAllDone != _state.isFullAlbumDone) {
      _state = _state.copyWith(isFullAlbumDone: isAllDone);
    }
  }

  List<MediaItem> _filterItems({
    required List<MediaItem> allItems,
    required String folder,
    required String type,
    required String month,
    required Set<int> pendingTrash,
  }) {
    return allItems.where((item) {
      if (pendingTrash.contains(item.id)) {
        return false;
      }
      if (item.livePhotoVideoId != null &&
          pendingTrash.contains(item.livePhotoVideoId)) {
        return false;
      }
      if (folder != 'All' &&
          item.bucketName.toLowerCase() != folder.toLowerCase()) {
        return false;
      }
      switch (type.toLowerCase()) {
        case 'image':
          if (!item.isPhoto) {
            return false;
          }
        case 'video':
          if (!item.isVideo) {
            return false;
          }
        case 'live':
          if (!item.isLivePhoto) {
            return false;
          }
      }
      if (month != 'All') {
        final itemMonth = _monthFormat.format(
          DateTime.fromMillisecondsSinceEpoch(item.dateAdded * 1000),
        );
        if (itemMonth != month) {
          return false;
        }
      }
      return true;
    }).toList(growable: false);
  }

  List<FolderDropData> _buildDropFolders({
    required List<MediaItem> allItems,
    required Set<int> pendingTrash,
    required String currentFilterFolder,
  }) {
    final counts = <String, int>{};
    for (final folderName in preferences.userCreatedFolders) {
      counts.putIfAbsent(folderName, () => 0);
    }
    for (final item in allItems) {
      if (pendingTrash.contains(item.id) || item.bucketName.isEmpty) {
        continue;
      }
      counts[item.bucketName] = (counts[item.bucketName] ?? 0) + 1;
    }

    final usage = preferences.folderUsage;
    final lastUsed = preferences.folderLastUsed;
    final folders = counts.entries
        .where(
          (entry) =>
              entry.key.toLowerCase() != currentFilterFolder.toLowerCase(),
        )
        .map(
          (entry) => FolderDropData(
            id: entry.key,
            name: entry.key,
            path: entry.key,
            count: entry.value,
          ),
        )
        .toList(growable: false)
      ..sort((a, b) {
        final lastUsedCompare =
            (lastUsed[b.name] ?? 0).compareTo(lastUsed[a.name] ?? 0);
        if (lastUsedCompare != 0) {
          return lastUsedCompare;
        }
        final usageCompare = (usage[b.name] ?? 0).compareTo(usage[a.name] ?? 0);
        if (usageCompare != 0) {
          return usageCompare;
        }
        return b.count.compareTo(a.count);
      });
    return List<FolderDropData>.unmodifiable(folders);
  }

  List<FilterFolderData> _buildFilterFolders({
    required List<MediaItem> allItems,
    required Set<int> pendingTrash,
  }) {
    final activeItems = allItems
        .where((item) => !pendingTrash.contains(item.id))
        .toList(growable: false)
      ..sort((a, b) => b.dateAdded.compareTo(a.dateAdded));

    final result = <FilterFolderData>[
      FilterFolderData(
        name: 'All',
        count: activeItems.length,
        previews: activeItems.take(7).toList(growable: false),
      ),
    ];

    final byFolder = <String, List<MediaItem>>{};
    for (final item in activeItems) {
      if (item.bucketName.isEmpty) {
        continue;
      }
      byFolder.putIfAbsent(item.bucketName, () => <MediaItem>[]).add(item);
    }

    final folderEntries = byFolder.entries.toList(growable: false)
      ..sort((a, b) => b.value.length.compareTo(a.value.length));
    for (final entry in folderEntries) {
      result.add(
        FilterFolderData(
          name: entry.key,
          count: entry.value.length,
          previews: entry.value.take(7).toList(growable: false),
        ),
      );
    }

    return List<FilterFolderData>.unmodifiable(result);
  }

  @override
  void dispose() {
    _isDisposed = true;
    _comboResetTimer?.cancel();
    mediaRepository.removeListener(_onRepositoryChanged);
    analysisService.removeListener(_onAnalysisChanged);
    preferences.removeListener(_onPreferencesChanged);
    super.dispose();
  }
}
