import 'package:flutter/foundation.dart';

/// 统计页面时间跨度枚举。
enum StatsPeriod {
  year,
  month,
}

/// 视频总时长对应的影视片长对比类型。
enum MovieComparisonType {
  shortDrama,
  tvSeries,
  movie,
}

/// 视频总时长对应的影视片长对比结果。
@immutable
class MovieComparison {
  /// 创建一个影视片长对比数据模型。
  const MovieComparison({
    required this.type,
    required this.ratioText,
    this.movieTitleEn,
    this.movieTitleZh,
  });

  /// 对比分类类型。
  final MovieComparisonType type;

  /// 格式化后的倍数文本（保留一位小数）。
  final String ratioText;

  /// 英文影片名（仅当 [type] 为 [MovieComparisonType.movie] 时有值）。
  final String? movieTitleEn;

  /// 中文影片名（仅当 [type] 为 [MovieComparisonType.movie] 时有值）。
  final String? movieTitleZh;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is MovieComparison &&
            runtimeType == other.runtimeType &&
            type == other.type &&
            ratioText == other.ratioText &&
            movieTitleEn == other.movieTitleEn &&
            movieTitleZh == other.movieTitleZh;
  }

  @override
  int get hashCode =>
      Object.hash(type, ratioText, movieTitleEn, movieTitleZh);
}

/// 拍摄多维度指标统计结果。
@immutable
class ShootingStatsData {
  /// 创建一个拍摄统计数据模型。
  const ShootingStatsData({
    this.photoCount = 0,
    this.videoCount = 0,
    this.totalCount = 0,
    this.totalDurationMins = 0,
    this.screenshotCount = 0,
    this.likedCount = 0,
    this.cameraPhotoCount = 0,
    this.mostActiveDate,
    this.mostActiveCount = 0,
    this.locationCount = 0,
    this.heatmapData = const <String, int>{},
    this.movieComparison,
  });

  /// 照片总数（含截屏）。
  final int photoCount;

  /// 视频总数。
  final int videoCount;

  /// 照片与视频总项数。
  final int totalCount;

  /// 视频累计录制时长（分钟）。
  final int totalDurationMins;

  /// 截屏数量。
  final int screenshotCount;

  /// 被标记喜欢的总数。
  final int likedCount;

  /// 非截屏照片数量。
  final int cameraPhotoCount;

  /// 最活跃日期（格式 `MM-dd`）。
  final String? mostActiveDate;

  /// 最活跃单日拍摄项数。
  final int mostActiveCount;

  /// 涉及的目录/地点数量。
  final int locationCount;

  /// 按日期（`yyyy-MM-dd`）汇总的每日贡献热力图计数。
  final Map<String, int> heatmapData;

  /// 视频总时长对应的影视片长对比信息。
  final MovieComparison? movieComparison;
}

/// 统计页面整体不可变状态。
@immutable
class StatsState {
  /// 创建一个统计页面状态快照。
  const StatsState({
    this.period = StatsPeriod.year,
    required this.targetYear,
    required this.targetMonth,
    this.canGoNext = false,
    this.canGoPrev = true,
    this.stats = const ShootingStatsData(),
    this.isLoading = false,
    this.isHapticsEnabled = true,
    this.organizedCount = 0,
    this.trashedCount = 0,
    this.savedBytes = 0,
  });

  /// 当前统计周期（按年或按月）。
  final StatsPeriod period;

  /// 目标年份。
  final int targetYear;

  /// 目标月份（1~12）。
  final int targetMonth;

  /// 是否允许切换到下一个更新周期。
  final bool canGoNext;

  /// 是否允许切换到上一个更早周期。
  final bool canGoPrev;

  /// 当前周期统计结果。
  final ShootingStatsData stats;

  /// 是否正在后台汇总媒体数据。
  final bool isLoading;

  /// 全局触觉反馈开关状态。
  final bool isHapticsEnabled;

  /// 累计已整理媒体总数。
  final int organizedCount;

  /// 累计已移入待删或清理的媒体总数。
  final int trashedCount;

  /// 累计已释放存储空间（字节）。
  final int savedBytes;

  /// 返回修改部分字段后的新状态实例。
  StatsState copyWith({
    StatsPeriod? period,
    int? targetYear,
    int? targetMonth,
    bool? canGoNext,
    bool? canGoPrev,
    ShootingStatsData? stats,
    bool? isLoading,
    bool? isHapticsEnabled,
    int? organizedCount,
    int? trashedCount,
    int? savedBytes,
  }) {
    return StatsState(
      period: period ?? this.period,
      targetYear: targetYear ?? this.targetYear,
      targetMonth: targetMonth ?? this.targetMonth,
      canGoNext: canGoNext ?? this.canGoNext,
      canGoPrev: canGoPrev ?? this.canGoPrev,
      stats: stats ?? this.stats,
      isLoading: isLoading ?? this.isLoading,
      isHapticsEnabled: isHapticsEnabled ?? this.isHapticsEnabled,
      organizedCount: organizedCount ?? this.organizedCount,
      trashedCount: trashedCount ?? this.trashedCount,
      savedBytes: savedBytes ?? this.savedBytes,
    );
  }
}
