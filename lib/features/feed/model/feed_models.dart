import '../../../core/model/media_item.dart';

/// 沉浸式回顾流筛选类型。
enum FeedFilterType {
  /// 显示全部实况照片与视频。
  all,

  /// 仅显示实况/动态照片。
  live,

  /// 仅显示视频。
  video,
}

/// 喜欢列表中的相册筛选选项。
class FeedFolderOption {
  /// 创建相册筛选选项。
  const FeedFolderOption({
    required this.name,
    required this.count,
  });

  /// 相册名称。
  final String name;

  /// 该相册内已喜欢且未待删除的媒体数量。
  final int count;
}

/// 沉浸式回顾与喜欢列表界面状态快照。
class FeedState {
  /// 创建回顾模块只读状态实例。
  const FeedState({
    this.isLoading = true,
    this.filterType = FeedFilterType.all,
    this.feedItems = const <MediaItem>[],
    this.likedItems = const <MediaItem>[],
    this.isMuted = true,
    this.likedIds = const <int>{},
    this.selectedLikedFolder = 'All',
    this.likedFolderOptions = const <FeedFolderOption>[],
    this.isDanmakuEnabled = false,
  });

  /// 是否正在等待仓库首次扫描加载。
  final bool isLoading;

  /// 当前回顾流筛选模式。
  final FeedFilterType filterType;

  /// 当前匹配筛选条件的可播放媒体列表（按时间倒序）。
  final List<MediaItem> feedItems;

  /// 当前喜欢列表媒体项（应用当前文件夹筛选，按时间倒序）。
  final List<MediaItem> likedItems;

  /// 视频是否处于静音状态。
  final bool isMuted;

  /// 当前全部已喜欢媒体标识符集合。
  final Set<int> likedIds;

  /// 喜欢页面当前选中的相册名（默认 "All"）。
  final String selectedLikedFolder;

  /// 喜欢页面可选相册列表（按历史使用频次排序）。
  final List<FeedFolderOption> likedFolderOptions;

  /// 是否开启随记弹幕播放。
  final bool isDanmakuEnabled;

  /// 复制并局部更新状态。
  FeedState copyWith({
    bool? isLoading,
    FeedFilterType? filterType,
    List<MediaItem>? feedItems,
    List<MediaItem>? likedItems,
    bool? isMuted,
    Set<int>? likedIds,
    String? selectedLikedFolder,
    List<FeedFolderOption>? likedFolderOptions,
    bool? isDanmakuEnabled,
  }) {
    return FeedState(
      isLoading: isLoading ?? this.isLoading,
      filterType: filterType ?? this.filterType,
      feedItems: feedItems ?? this.feedItems,
      likedItems: likedItems ?? this.likedItems,
      isMuted: isMuted ?? this.isMuted,
      likedIds: likedIds ?? this.likedIds,
      selectedLikedFolder: selectedLikedFolder ?? this.selectedLikedFolder,
      likedFolderOptions: likedFolderOptions ?? this.likedFolderOptions,
      isDanmakuEnabled: isDanmakuEnabled ?? this.isDanmakuEnabled,
    );
  }
}
