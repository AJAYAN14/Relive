import 'package:flutter/foundation.dart';

import '../../core/media/file_operation_service.dart';
import '../../core/media/media_repository.dart';
import '../../core/model/media_item.dart';
import '../../core/model/relive_result.dart';
import '../../core/platform/sound_effect_channel.dart';
import '../../core/preferences/preferences_service.dart';
import '../../core/ui/relive_thumbnail.dart';
import 'model/feed_models.dart';

/// 沉浸式回顾流与喜欢收藏列表控制器。
class FeedController extends ChangeNotifier {
  /// 创建回顾控制器实例。
  FeedController({
    required this.mediaRepository,
    required this.fileOperationService,
    required this.preferences,
    required this.soundEffectPlayer,
  }) {
    mediaRepository.addListener(_rebuildState);
    preferences.addListener(_rebuildState);
    _rebuildState();
  }

  /// 全局共享媒体仓库。
  final MediaRepository mediaRepository;

  /// 文件读取、提取与系统分享服务。
  final FileOperationService fileOperationService;

  /// 用户偏好持久化服务。
  final PreferencesService preferences;

  /// 交互音效播放器。
  final SoundEffectPlayer soundEffectPlayer;

  FeedState _state = const FeedState();
  bool _isDisposed = false;

  /// 当前只读界面状态。
  FeedState get state => _state;

  /// 是否允许触发触觉反馈。
  bool get isHapticsEnabled => preferences.isHapticsEnabled;

  /// 当前头像资产路径（"girl" 或 "boy"）。
  String get avatarAssetPath => preferences.avatarType == 'boy'
      ? 'assets/images/boy.png'
      : 'assets/images/girl.png';

  /// 切换回顾流筛选类型（全部 / 实况 / 视频）。
  void setFilter(FeedFilterType type) {
    if (_isDisposed || _state.filterType == type) {
      return;
    }
    _state = _state.copyWith(filterType: type);
    _rebuildState();
  }

  /// 切换视频静音状态并持久化至偏好设置。
  Future<void> toggleMute() async {
    final nextMuted = !_state.isMuted;
    await preferences.setMuteVideos(nextMuted);
    if (_isDisposed) {
      return;
    }
    _state = _state.copyWith(isMuted: nextMuted);
    notifyListeners();
  }

  /// 切换单条媒体的喜欢状态，同步收藏集。
  Future<void> toggleLike(int mediaId) async {
    final currentLiked = Set<int>.of(preferences.likedIds);
    final added = !currentLiked.contains(mediaId);
    if (added) {
      currentLiked.add(mediaId);
      await preferences.setLikedIds(currentLiked);
      await soundEffectPlayer.playLike();
    } else {
      currentLiked.remove(mediaId);
      await preferences.setLikedIds(currentLiked);
    }
    _rebuildState();
  }

  /// 显式取消对指定媒体的喜欢状态。
  Future<void> unlikeItem(int mediaId) async {
    final currentLiked = Set<int>.of(preferences.likedIds);
    if (!currentLiked.remove(mediaId)) {
      return;
    }
    await preferences.setLikedIds(currentLiked);
    _rebuildState();
  }

  /// 将当前回顾媒体移入待清理废纸篓队列并同步释放体积统计。
  Future<void> moveToPendingTrash(MediaItem item) async {
    final pendingTrash = Set<int>.of(preferences.pendingTrashIds)..add(item.id);
    if (item.livePhotoVideoId != null) {
      pendingTrash.add(item.livePhotoVideoId!);
    }
    await preferences.setPendingTrashIds(pendingTrash);

    final processedIds = Set<int>.of(preferences.processedIds)..add(item.id);
    if (item.livePhotoVideoId != null) {
      processedIds.add(item.livePhotoVideoId!);
    }
    await preferences.setProcessedIds(processedIds);

    final stats = preferences.stats;
    await preferences.setStats(
      stats.copyWith(
        processed: stats.processed + 1,
        trashed: stats.trashed + 1,
        savedSize: stats.savedSize + item.size,
      ),
    );
    await soundEffectPlayer.playDelete();
    ReliveThumbnail.clearMemoryCache();
    _rebuildState();
  }

  /// 选择喜欢页面的相册过滤条件，并记录常用权重。
  Future<void> selectLikedFolder(String folderName) async {
    if (folderName != 'All') {
      final counts = Map<String, int>.of(preferences.likesFolderSelectionCounts);
      counts[folderName] = (counts[folderName] ?? 0) + 1;
      await preferences.setLikesFolderSelectionCounts(counts);
    }
    if (_isDisposed) {
      return;
    }
    _state = _state.copyWith(selectedLikedFolder: folderName);
    _rebuildState();
  }

  /// 切换随记弹幕开关并持久化。
  Future<void> setDanmakuEnabled(bool enabled) async {
    await preferences.setDanmakuEnabled(enabled);
    _rebuildState();
  }

  /// 读取指定媒体的随记评论列表。
  List<String> getComments(int mediaId) {
    return List<String>.unmodifiable(
      preferences.comments[mediaId] ?? const <String>[],
    );
  }

  /// 为指定媒体追加一条随记。
  Future<void> addComment(int mediaId, String rawText) async {
    final text = rawText.trim();
    if (text.isEmpty) {
      return;
    }
    final allComments = Map<int, List<String>>.fromEntries(
      preferences.comments.entries.map(
        (entry) => MapEntry<int, List<String>>(entry.key, List<String>.of(entry.value)),
      ),
    );
    final targetList = allComments.putIfAbsent(mediaId, () => <String>[]);
    targetList.add(text);
    await preferences.setComments(allComments);
    notifyListeners();
  }

  /// 删除指定媒体下某一条随记。
  Future<void> deleteComment(int mediaId, int index) async {
    final allComments = Map<int, List<String>>.fromEntries(
      preferences.comments.entries.map(
        (entry) => MapEntry<int, List<String>>(entry.key, List<String>.of(entry.value)),
      ),
    );
    final list = allComments[mediaId];
    if (list == null || index < 0 || index >= list.length) {
      return;
    }
    list.removeAt(index);
    if (list.isEmpty) {
      allComments.remove(mediaId);
    }
    await preferences.setComments(allComments);
    notifyListeners();
  }

  /// 按需加载并读取单条媒体的完整 EXIF 元数据（如地理位置等）。
  Future<MediaItem> loadExif(MediaItem item) async {
    final result = await mediaRepository.loadExif(item);
    return switch (result) {
      ReliveSuccess<MediaItem>(:final value) => value,
      ReliveFailure<MediaItem>() => item,
    };
  }

  /// 调起系统原生分享表单。
  Future<void> shareMedia(MediaItem item) {
    return fileOperationService.shareMedia(item);
  }

  /// 解析当前媒体可直接用于播放器渲染的视频路径（实况提取动图流，视频解析实际地址）。
  Future<String?> resolvePlayableVideo(MediaItem item) async {
    if (item.isLivePhoto) {
      final extracted = await fileOperationService.extractMotionPhotoVideo(item);
      if (extracted case ReliveSuccess<String?>(:final value)) {
        if (value != null && value.isNotEmpty) {
          return value;
        }
      }
      if (item.livePhotoVideoUri != null) {
        final fallback = await fileOperationService.resolvePlayableVideoUri(
          item.livePhotoVideoUri!,
        );
        if (fallback case ReliveSuccess<String?>(:final value)) {
          return value;
        }
      }
      return null;
    }

    if (item.isVideo) {
      final resolved = await fileOperationService.resolvePlayableVideoUri(item.uri);
      return switch (resolved) {
        ReliveSuccess<String?>(:final value) => value,
        ReliveFailure<String?>() => null,
      };
    }
    return null;
  }

  /// 显式刷新当前状态（常用于从其它标签切换回时同步最新偏好集合）。
  void syncFromDependencies() {
    _rebuildState();
  }

  void _rebuildState() {
    if (_isDisposed) {
      return;
    }

    final allMedia = mediaRepository.items;
    final pendingTrash = preferences.pendingTrashIds;
    final likedIds = preferences.likedIds;

    final feedCandidates = allMedia.where((item) {
      if (pendingTrash.contains(item.id)) {
        return false;
      }
      if (item.livePhotoVideoId != null &&
          pendingTrash.contains(item.livePhotoVideoId)) {
        return false;
      }
      return switch (_state.filterType) {
        FeedFilterType.all => item.isVideo || (item.isPhoto && item.isLivePhoto),
        FeedFilterType.live => item.isPhoto && item.isLivePhoto,
        FeedFilterType.video => item.isVideo,
      };
    }).toList(growable: false)
      ..sort((a, b) => b.dateAdded.compareTo(a.dateAdded));

    final allLiked = allMedia
        .where((item) => likedIds.contains(item.id) && !pendingTrash.contains(item.id))
        .toList(growable: false)
      ..sort((a, b) => b.dateAdded.compareTo(a.dateAdded));

    final folderCounts = <String, int>{};
    for (final item in allLiked) {
      if (item.bucketName.isNotEmpty) {
        folderCounts[item.bucketName] = (folderCounts[item.bucketName] ?? 0) + 1;
      }
    }
    final selectionWeights = preferences.likesFolderSelectionCounts;
    final folderOptions = folderCounts.entries
        .map(
          (entry) => FeedFolderOption(name: entry.key, count: entry.value),
        )
        .toList(growable: false)
      ..sort((a, b) {
        final weightCompare = (selectionWeights[b.name] ?? 0)
            .compareTo(selectionWeights[a.name] ?? 0);
        if (weightCompare != 0) {
          return weightCompare;
        }
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });

    var effectiveLikedFolder = _state.selectedLikedFolder;
    if (effectiveLikedFolder != 'All' &&
        !folderCounts.containsKey(effectiveLikedFolder)) {
      effectiveLikedFolder = 'All';
    }

    final filteredLiked = effectiveLikedFolder == 'All'
        ? allLiked
        : allLiked
            .where((item) => item.bucketName == effectiveLikedFolder)
            .toList(growable: false);

    _state = _state.copyWith(
      isLoading: !mediaRepository.isInitialLoaded || mediaRepository.isLoading,
      feedItems: List<MediaItem>.unmodifiable(feedCandidates),
      likedItems: List<MediaItem>.unmodifiable(filteredLiked),
      isMuted: preferences.muteVideos,
      likedIds: Set<int>.unmodifiable(likedIds),
      selectedLikedFolder: effectiveLikedFolder,
      likedFolderOptions: List<FeedFolderOption>.unmodifiable(folderOptions),
      isDanmakuEnabled: preferences.isDanmakuEnabled,
    );
    notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    mediaRepository.removeListener(_rebuildState);
    preferences.removeListener(_rebuildState);
    super.dispose();
  }
}
