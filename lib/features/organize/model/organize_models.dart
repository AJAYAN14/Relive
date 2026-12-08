import '../../../core/model/media_item.dart';
import '../../../core/model/undo_action.dart';
import '../../../core/model/undo_animation_target.dart';

/// 整理页面叠加全屏/半屏浮层类型。
enum OrganizeOverlay {
  /// 无浮层，正常卡片堆叠整理界面。
  none,

  /// 多维媒体与相册过滤面板。
  filter,

  /// 月度相册聚合列表。
  monthlyList,

  /// 选定月份专场滑卡整理视图。
  monthlyReview,

  /// 待清理废纸篓确认清单弹窗。
  deleteReview,

  /// 深度整理扫描与清理/压缩快捷入口。
  deepOrganize,
}

/// 过滤器中的相册文件夹与微缩预览条目。
class FilterFolderData {
  /// 创建一个过滤器相册预览数据项。
  const FilterFolderData({
    required this.name,
    required this.count,
    this.previews = const <MediaItem>[],
  });

  /// 相册文件夹显示名称（"All" 表示全部）。
  final String name;

  /// 该相册内的媒体总数。
  final int count;

  /// 最多用于网格槽位展示的预览媒体列表。
  final List<MediaItem> previews;
}

/// 底部相册拖放目标项模型。
class FolderDropData {
  /// 创建一个相册拖放目标模型。
  const FolderDropData({
    required this.id,
    required this.name,
    required this.count,
    this.path,
  });

  /// 唯一标识符（"new_folder" 为新建相册特殊项）。
  final String id;

  /// 相册名称。
  final String name;

  /// 物理相对目录或路径。
  final String? path;

  /// 相册内现有媒体数。
  final int count;
}

/// 滑卡整理主界面的不可变状态快照。
class OrganizeState {
  /// 创建整理状态实例。
  const OrganizeState({
    this.isLoading = true,
    this.allMedia = const <MediaItem>[],
    this.queue = const <MediaItem>[],
    this.batchTotalCount = 0,
    this.remainingCount = 0,
    this.processedIds = const <int>{},
    this.pendingTrashIds = const <int>{},
    this.likedIds = const <int>{},
    this.movedIds = const <int>{},
    this.folderList = const <FolderDropData>[],
    this.filterFolderList = const <FilterFolderData>[],
    this.filterFolder = 'All',
    this.filterType = 'All',
    this.filterMonth = 'All',
    this.undoStack = const <UndoAction>[],
    this.undoAnimationTarget,
    this.isFullAlbumDone = false,
    this.activeOverlay = OrganizeOverlay.none,
    this.selectedMonthlyKey = 'All',
    this.selectedMonthlyItems = const <MediaItem>[],
    this.comboCount = 0,
    this.isScanning = false,
    this.scanProgress = 0.0,
    this.scanRatePerMinute = 0.0,
    this.lowQualityCount = 0,
    this.similarCount = 0,
    this.batchAnimationToken = 0,
  });

  /// 是否处于初始图库加载状态。
  final bool isLoading;

  /// 全局全部媒体资产列表。
  final List<MediaItem> allMedia;

  /// 当前整理批次队列。
  final List<MediaItem> queue;

  /// 本批次总卡片数。
  final int batchTotalCount;

  /// 除本批次外尚未整理处理的剩余卡片数。
  final int remainingCount;

  /// 已整理处理的媒体 ID 集合。
  final Set<int> processedIds;

  /// 待移入系统废纸篓的媒体 ID 集合。
  final Set<int> pendingTrashIds;

  /// 已喜欢收藏的媒体 ID 集合。
  final Set<int> likedIds;

  /// 已移动归类至相册的媒体 ID 集合。
  final Set<int> movedIds;

  /// 底部可拖拽归类相册列表。
  final List<FolderDropData> folderList;

  /// 过滤器可选相册列表（首项为全量）。
  final List<FilterFolderData> filterFolderList;

  /// 当前激活的相册过滤条件。
  final String filterFolder;

  /// 当前激活的媒体类型过滤条件（All / Image / Video / Live）。
  final String filterType;

  /// 当前激活的月份过滤条件（All 或 yyyy-MM）。
  final String filterMonth;

  /// 当前批次可撤销操作历史栈。
  final List<UndoAction> undoStack;

  /// 最近一次撤销触发的飞回动画目标。
  final UndoAnimationTarget? undoAnimationTarget;

  /// 整个相册是否已全部整理完成。
  final bool isFullAlbumDone;

  /// 当前展示的浮层视图。
  final OrganizeOverlay activeOverlay;

  /// 选中的月份专场标识（yyyy-MM）。
  final String selectedMonthlyKey;

  /// 选中的月份专场全量媒体列表。
  final List<MediaItem> selectedMonthlyItems;

  /// 当前连续滑卡连击计数。
  final int comboCount;

  /// 后台端侧视觉分析是否正在执行。
  final bool isScanning;

  /// 后台扫描总体进度（0.0–1.0）。
  final double scanProgress;

  /// 后台扫描速率（张/分钟）。
  final double scanRatePerMinute;

  /// 已发现的低质量照片数目。
  final int lowQualityCount;

  /// 已发现的相似照片数目。
  final int similarCount;

  /// 批次卡片堆重新入场动画令牌。
  final int batchAnimationToken;

  /// 是否处于任意过滤条件生效状态。
  bool get isFilterActive =>
      filterFolder != 'All' || filterType != 'All' || filterMonth != 'All';

  /// 当前批次中正在整理的序号（从 1 开始，队列空时等于批次总数）。
  int get currentBatchPosition {
    if (batchTotalCount <= 0) {
      return 0;
    }
    final completed = (batchTotalCount - queue.length).clamp(0, batchTotalCount);
    return (completed + (queue.isNotEmpty ? 1 : 0)).clamp(1, batchTotalCount);
  }

  /// 当前批次进度条比例（0.0–1.0）。
  double get batchProgressFraction {
    if (batchTotalCount <= 0) {
      return 0.0;
    }
    return ((batchTotalCount - queue.length) / batchTotalCount).clamp(0.0, 1.0);
  }

  /// 待删除列表中的实际媒体条目集合（过滤已被主实况照片关联隐藏的配对视频）。
  List<MediaItem> get pendingTrashItems {
    if (pendingTrashIds.isEmpty) {
      return const <MediaItem>[];
    }
    final pairedVideoIds = <int>{};
    for (final item in allMedia) {
      if (pendingTrashIds.contains(item.id) && item.livePhotoVideoId != null) {
        pairedVideoIds.add(item.livePhotoVideoId!);
      }
    }
    return allMedia
        .where(
          (item) =>
              pendingTrashIds.contains(item.id) &&
              !pairedVideoIds.contains(item.id),
        )
        .toList(growable: false);
  }

  /// 复制并局部更新整理状态。
  OrganizeState copyWith({
    bool? isLoading,
    List<MediaItem>? allMedia,
    List<MediaItem>? queue,
    int? batchTotalCount,
    int? remainingCount,
    Set<int>? processedIds,
    Set<int>? pendingTrashIds,
    Set<int>? likedIds,
    Set<int>? movedIds,
    List<FolderDropData>? folderList,
    List<FilterFolderData>? filterFolderList,
    String? filterFolder,
    String? filterType,
    String? filterMonth,
    List<UndoAction>? undoStack,
    UndoAnimationTarget? undoAnimationTarget,
    bool clearUndoAnimationTarget = false,
    bool? isFullAlbumDone,
    OrganizeOverlay? activeOverlay,
    String? selectedMonthlyKey,
    List<MediaItem>? selectedMonthlyItems,
    int? comboCount,
    bool? isScanning,
    double? scanProgress,
    double? scanRatePerMinute,
    int? lowQualityCount,
    int? similarCount,
    int? batchAnimationToken,
  }) {
    return OrganizeState(
      isLoading: isLoading ?? this.isLoading,
      allMedia: allMedia ?? this.allMedia,
      queue: queue ?? this.queue,
      batchTotalCount: batchTotalCount ?? this.batchTotalCount,
      remainingCount: remainingCount ?? this.remainingCount,
      processedIds: processedIds ?? this.processedIds,
      pendingTrashIds: pendingTrashIds ?? this.pendingTrashIds,
      likedIds: likedIds ?? this.likedIds,
      movedIds: movedIds ?? this.movedIds,
      folderList: folderList ?? this.folderList,
      filterFolderList: filterFolderList ?? this.filterFolderList,
      filterFolder: filterFolder ?? this.filterFolder,
      filterType: filterType ?? this.filterType,
      filterMonth: filterMonth ?? this.filterMonth,
      undoStack: undoStack ?? this.undoStack,
      undoAnimationTarget: clearUndoAnimationTarget
          ? null
          : (undoAnimationTarget ?? this.undoAnimationTarget),
      isFullAlbumDone: isFullAlbumDone ?? this.isFullAlbumDone,
      activeOverlay: activeOverlay ?? this.activeOverlay,
      selectedMonthlyKey: selectedMonthlyKey ?? this.selectedMonthlyKey,
      selectedMonthlyItems: selectedMonthlyItems ?? this.selectedMonthlyItems,
      comboCount: comboCount ?? this.comboCount,
      isScanning: isScanning ?? this.isScanning,
      scanProgress: scanProgress ?? this.scanProgress,
      scanRatePerMinute: scanRatePerMinute ?? this.scanRatePerMinute,
      lowQualityCount: lowQualityCount ?? this.lowQualityCount,
      similarCount: similarCount ?? this.similarCount,
      batchAnimationToken: batchAnimationToken ?? this.batchAnimationToken,
    );
  }
}
