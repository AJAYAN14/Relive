import 'package:flutter/foundation.dart';

import '../../../core/model/media_item.dart';

/// 压缩功能页签枚举。
enum CompressTab {
  image,
  video,
}

/// 压缩候选列表排序方式。
enum CompressSortMode {
  byDate,
  bySize,
}

/// 图片压缩画质预设档位。
@immutable
class ImageQualityOption {
  /// 创建一个图片画质预设档位。
  const ImageQualityOption({
    required this.key,
    required this.maxSizePx,
    required this.quality,
  });

  /// 档位唯一键（`small` / `balanced` / `sharp` / `original`）。
  final String key;

  /// 目标长边最大像素上限。
  final int maxSizePx;

  /// JPEG 编码质量（1–100）。
  final int quality;
}

/// 视频压缩码率预设档位。
@immutable
class BitrateOption {
  /// 创建一个视频码率预设档位。
  const BitrateOption({
    required this.key,
    required this.ratio,
    required this.minVideoBitrate,
    required this.fallbackVideoBitrate,
    required this.audioBitrate,
  });

  /// 档位唯一键（`low` / `balanced` / `high`）。
  final String key;

  /// 相对原视频码率的目标缩放比例。
  final double ratio;

  /// 最低保护视频码率（bps）。
  final int minVideoBitrate;

  /// 无法估算原码率时的兜底目标码率（bps）。
  final int fallbackVideoBitrate;

  /// 音频轨道目标码率（bps）。
  final int audioBitrate;
}

/// 单项媒体压缩完成结果明细。
@immutable
class CompressionSummaryItem {
  /// 创建一个压缩结果明细项。
  const CompressionSummaryItem({
    required this.id,
    required this.displayName,
    required this.originalItem,
    required this.originalSize,
    required this.outputSize,
  });

  /// 原媒体唯一标识符。
  final int id;

  /// 原媒体展示名称。
  final String displayName;

  /// 原媒体实体，用于缩略图展示与原文件删除。
  final MediaItem originalItem;

  /// 压缩前体积（字节）。
  final int originalSize;

  /// 压缩后体积（字节）。
  final int outputSize;
}

/// 批量压缩任务完成汇总。
@immutable
class CompressionSummary {
  /// 创建一个批量压缩汇总。
  const CompressionSummary({
    required this.items,
    required this.totalOriginal,
    required this.totalOutput,
  });

  /// 成功压缩的明细条目。
  final List<CompressionSummaryItem> items;

  /// 压缩前总体积（字节）。
  final int totalOriginal;

  /// 压缩后总体积（字节）。
  final int totalOutput;

  /// 本次累计节省空间（字节）。
  int get savedBytes =>
      (totalOriginal - totalOutput).clamp(0, totalOriginal);
}

/// 按月份聚合的可压缩图片分组。
@immutable
class ImageMonthGroup {
  /// 创建一个月份分组。
  const ImageMonthGroup({
    required this.monthKey,
    required this.items,
  });

  /// 月份键（`yyyy-MM`）。
  final String monthKey;

  /// 该月符合阈值条件的图片列表。
  final List<MediaItem> items;
}

/// 可压缩视频及其预估大小条目。
@immutable
class VisibleVideoEntry {
  /// 创建一个可见视频条目。
  const VisibleVideoEntry({
    required this.item,
    this.durationMs,
    this.estimatedSize,
  });

  /// 视频媒体实体。
  final MediaItem item;

  /// 已知视频时长（毫秒）。
  final int? durationMs;

  /// 当前码率档位下预估压缩后大小（字节）。
  final int? estimatedSize;
}

/// 压缩模块不可变整体状态。
@immutable
class CompressState {
  /// 创建一个压缩模块状态快照。
  const CompressState({
    this.selectedTab = CompressTab.image,
    this.imageSelectedIds = const <int>{},
    this.imageThresholdMb = 3,
    this.imageQualityKey = 'balanced',
    this.isImageCompressing = false,
    this.imageProgress = 0.0,
    this.activeImageItem,
    this.hasImageError = false,
    this.imageResultSummary,
    this.imageRemovedIds = const <int>{},
    this.visiblePhotos = const <MediaItem>[],
    this.imageMonthGroups = const <ImageMonthGroup>[],
    this.imageSortMode = CompressSortMode.byDate,
    this.videoSelectedIds = const <int>{},
    this.videoThresholdMb = 50,
    this.videoBitrateKey = 'balanced',
    this.isVideoCompressing = false,
    this.videoProgress = 0.0,
    this.activeVideoItem,
    this.hasVideoError = false,
    this.videoResultSummary,
    this.videoRemovedIds = const <int>{},
    this.visibleVideos = const <VisibleVideoEntry>[],
    this.videoSortMode = CompressSortMode.byDate,
    this.isDeleting = false,
  });

  /// 当前选中的功能页签。
  final CompressTab selectedTab;

  /// 已勾选待压缩的图片 ID 集合。
  final Set<int> imageSelectedIds;

  /// 图片体积筛选下限（MB，范围 3–10）。
  final int imageThresholdMb;

  /// 当前选中的图片压缩画质预设键。
  final String imageQualityKey;

  /// 是否正在执行图片批量压缩。
  final bool isImageCompressing;

  /// 当前图片批量压缩整体进度（0.0–1.0）。
  final double imageProgress;

  /// 当前正在处理的图片条目。
  final MediaItem? activeImageItem;

  /// 图片压缩是否出现失败项。
  final bool hasImageError;

  /// 图片压缩完成后的汇总结果页数据。
  final CompressionSummary? imageResultSummary;

  /// 本次会话已确认删除的图片原图 ID 集合。
  final Set<int> imageRemovedIds;

  /// 当前满足阈值条件的图片列表。
  final List<MediaItem> visiblePhotos;

  /// 按月份倒序聚合的图片分组列表。
  final List<ImageMonthGroup> imageMonthGroups;

  /// 图片压缩列表排序方式。
  final CompressSortMode imageSortMode;

  /// 已勾选待压缩的视频 ID 集合。
  final Set<int> videoSelectedIds;

  /// 视频体积筛选下限（MB，范围 10–200）。
  final int videoThresholdMb;

  /// 当前选中的视频目标码率预设键。
  final String videoBitrateKey;

  /// 是否正在执行视频批量压缩。
  final bool isVideoCompressing;

  /// 当前视频批量压缩整体进度（0.0–1.0）。
  final double videoProgress;

  /// 当前正在处理的视频条目。
  final MediaItem? activeVideoItem;

  /// 视频压缩是否出现失败项。
  final bool hasVideoError;

  /// 视频压缩完成后的汇总结果页数据。
  final CompressionSummary? videoResultSummary;

  /// 本次会话已确认删除的视频原文件 ID 集合。
  final Set<int> videoRemovedIds;

  /// 当前符合阈值与码率收益条件的视频列表。
  final List<VisibleVideoEntry> visibleVideos;

  /// 视频压缩列表排序方式。
  final CompressSortMode videoSortMode;

  /// 是否正在执行系统废纸篓删除确认请求。
  final bool isDeleting;

  /// 返回修改部分字段后的新状态实例。
  CompressState copyWith({
    CompressTab? selectedTab,
    Set<int>? imageSelectedIds,
    int? imageThresholdMb,
    String? imageQualityKey,
    bool? isImageCompressing,
    double? imageProgress,
    MediaItem? activeImageItem,
    bool clearActiveImage = false,
    bool? hasImageError,
    CompressionSummary? imageResultSummary,
    bool clearImageSummary = false,
    Set<int>? imageRemovedIds,
    List<MediaItem>? visiblePhotos,
    List<ImageMonthGroup>? imageMonthGroups,
    CompressSortMode? imageSortMode,
    Set<int>? videoSelectedIds,
    int? videoThresholdMb,
    String? videoBitrateKey,
    bool? isVideoCompressing,
    double? videoProgress,
    MediaItem? activeVideoItem,
    bool clearActiveVideo = false,
    bool? hasVideoError,
    CompressionSummary? videoResultSummary,
    bool clearVideoSummary = false,
    Set<int>? videoRemovedIds,
    List<VisibleVideoEntry>? visibleVideos,
    CompressSortMode? videoSortMode,
    bool? isDeleting,
  }) {
    return CompressState(
      selectedTab: selectedTab ?? this.selectedTab,
      imageSelectedIds: imageSelectedIds ?? this.imageSelectedIds,
      imageThresholdMb: imageThresholdMb ?? this.imageThresholdMb,
      imageQualityKey: imageQualityKey ?? this.imageQualityKey,
      isImageCompressing: isImageCompressing ?? this.isImageCompressing,
      imageProgress: imageProgress ?? this.imageProgress,
      activeImageItem:
          clearActiveImage ? null : (activeImageItem ?? this.activeImageItem),
      hasImageError: hasImageError ?? this.hasImageError,
      imageResultSummary: clearImageSummary
          ? null
          : (imageResultSummary ?? this.imageResultSummary),
      imageRemovedIds: imageRemovedIds ?? this.imageRemovedIds,
      visiblePhotos: visiblePhotos ?? this.visiblePhotos,
      imageMonthGroups: imageMonthGroups ?? this.imageMonthGroups,
      imageSortMode: imageSortMode ?? this.imageSortMode,
      videoSelectedIds: videoSelectedIds ?? this.videoSelectedIds,
      videoThresholdMb: videoThresholdMb ?? this.videoThresholdMb,
      videoBitrateKey: videoBitrateKey ?? this.videoBitrateKey,
      isVideoCompressing: isVideoCompressing ?? this.isVideoCompressing,
      videoProgress: videoProgress ?? this.videoProgress,
      activeVideoItem:
          clearActiveVideo ? null : (activeVideoItem ?? this.activeVideoItem),
      hasVideoError: hasVideoError ?? this.hasVideoError,
      videoResultSummary: clearVideoSummary
          ? null
          : (videoResultSummary ?? this.videoResultSummary),
      videoRemovedIds: videoRemovedIds ?? this.videoRemovedIds,
      visibleVideos: visibleVideos ?? this.visibleVideos,
      videoSortMode: videoSortMode ?? this.videoSortMode,
      isDeleting: isDeleting ?? this.isDeleting,
    );
  }
}
