import 'dart:isolate';

import 'package:flutter/foundation.dart';

import '../../core/media/media_repository.dart';
import '../../core/model/media_item.dart';
import '../../core/preferences/preferences_service.dart';
import 'model/stats_models.dart';

/// 拍摄统计多维度聚合控制器。
class StatsController extends ChangeNotifier {
  /// 创建统计控制器实例。
  StatsController({
    required this.mediaRepository,
    required this.preferences,
    DateTime Function()? nowProvider,
  }) : _nowProvider = nowProvider ?? DateTime.now {
    final now = _nowProvider();
    final initialAppStats = preferences.stats;
    _state = StatsState(
      targetYear: now.year,
      targetMonth: now.month,
      isHapticsEnabled: preferences.isHapticsEnabled,
      organizedCount: initialAppStats.processed,
      trashedCount: initialAppStats.trashed,
      savedBytes: initialAppStats.savedSize,
    );
    mediaRepository.addListener(_onSourceChanged);
    preferences.addListener(_onSourceChanged);
    loadData();
  }

  /// 共享媒体数据仓库。
  final MediaRepository mediaRepository;

  /// 本地偏好与喜欢记录服务。
  final PreferencesService preferences;

  final DateTime Function() _nowProvider;

  late StatsState _state;
  int _computeToken = 0;
  bool _isDisposed = false;

  /// 当前只读统计页面状态。
  StatsState get state => _state;

  /// 初始化或手动刷新统计数据。
  Future<void> loadData() async {
    if (_isDisposed) {
      return;
    }
    _state = _state.copyWith(isLoading: true);
    notifyListeners();

    if (!mediaRepository.isInitialLoaded && !mediaRepository.isLoading) {
      await mediaRepository.refresh();
    }
    if (_isDisposed) {
      return;
    }

    await _recomputeStats();
    if (!_isDisposed) {
      _state = _state.copyWith(isLoading: false);
      notifyListeners();
    }
  }

  /// 切换年度/月度统计周期。
  Future<void> selectPeriod(StatsPeriod period) async {
    if (_isDisposed || _state.period == period) {
      return;
    }
    final now = _nowProvider();
    var nextYear = _state.targetYear;
    var nextMonth = _state.targetMonth;

    if (nextYear > now.year) {
      nextYear = now.year;
      nextMonth = now.month;
    }
    if (period == StatsPeriod.month &&
        nextYear == now.year &&
        nextMonth > now.month) {
      nextMonth = now.month;
    }

    _state = _state.copyWith(
      period: period,
      targetYear: nextYear,
      targetMonth: nextMonth,
    );
    notifyListeners();
    await _recomputeStats();
  }

  /// 切换到上一个统计周期（前一年或上个月）。
  Future<void> navigatePrevious() async {
    if (_isDisposed) {
      return;
    }
    final targetDate = _state.period == StatsPeriod.year
        ? DateTime(_state.targetYear - 1, _state.targetMonth)
        : DateTime(_state.targetYear, _state.targetMonth - 1);

    _state = _state.copyWith(
      targetYear: targetDate.year,
      targetMonth: targetDate.month,
    );
    notifyListeners();
    await _recomputeStats();
  }

  /// 切换到下一个统计周期（后一年或下个月）。
  Future<void> navigateNext() async {
    if (_isDisposed || !_state.canGoNext) {
      return;
    }
    final targetDate = _state.period == StatsPeriod.year
        ? DateTime(_state.targetYear + 1, _state.targetMonth)
        : DateTime(_state.targetYear, _state.targetMonth + 1);

    _state = _state.copyWith(
      targetYear: targetDate.year,
      targetMonth: targetDate.month,
    );
    notifyListeners();
    await _recomputeStats();
  }

  void _onSourceChanged() {
    if (_isDisposed) {
      return;
    }
    final nextHaptics = preferences.isHapticsEnabled;
    final appStats = preferences.stats;
    if (nextHaptics != _state.isHapticsEnabled ||
        appStats.processed != _state.organizedCount ||
        appStats.trashed != _state.trashedCount ||
        appStats.savedSize != _state.savedBytes) {
      _state = _state.copyWith(
        isHapticsEnabled: nextHaptics,
        organizedCount: appStats.processed,
        trashedCount: appStats.trashed,
        savedBytes: appStats.savedSize,
      );
      notifyListeners();
    }
    _recomputeStats();
  }

  Future<void> _recomputeStats() async {
    final token = ++_computeToken;
    final items = mediaRepository.items;
    final likedIds = Set<int>.of(preferences.likedIds);
    final period = _state.period;
    final targetYear = _state.targetYear;
    final targetMonth = _state.targetMonth;
    final now = _nowProvider();

    final canGoNext = period == StatsPeriod.year
        ? targetYear < now.year
        : (targetYear < now.year ||
            (targetYear == now.year && targetMonth < now.month));

    final stats = await Isolate.run(
      () => computeShootingStats(
        items: items,
        likedIds: likedIds,
        period: period,
        targetYear: targetYear,
        targetMonth: targetMonth,
      ),
    );

    if (_isDisposed || token != _computeToken) {
      return;
    }

    final appStats = preferences.stats;
    _state = _state.copyWith(
      canGoNext: canGoNext,
      canGoPrev: true,
      stats: stats,
      isHapticsEnabled: preferences.isHapticsEnabled,
      organizedCount: appStats.processed,
      trashedCount: appStats.trashed,
      savedBytes: appStats.savedSize,
    );
    notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    mediaRepository.removeListener(_onSourceChanged);
    preferences.removeListener(_onSourceChanged);
    super.dispose();
  }
}

/// 纯函数聚合指定时间周期内的拍摄统计指标，支持直接在后台 Isolate 执行。
ShootingStatsData computeShootingStats({
  required List<MediaItem> items,
  required Set<int> likedIds,
  required StatsPeriod period,
  required int targetYear,
  required int targetMonth,
}) {
  final filtered = <MediaItem>[];
  final itemDates = <DateTime>[];

  for (final item in items) {
    final date = DateTime.fromMillisecondsSinceEpoch(item.dateAdded * 1000);
    if (period == StatsPeriod.year) {
      if (date.year == targetYear) {
        filtered.add(item);
        itemDates.add(date);
      }
    } else {
      if (date.year == targetYear && date.month == targetMonth) {
        filtered.add(item);
        itemDates.add(date);
      }
    }
  }

  var photoCount = 0;
  var videoCount = 0;
  var totalDurationMs = 0;
  var screenshotCount = 0;
  var likedCount = 0;
  final bucketNames = <String>{};
  final dayCounts = <String, int>{};
  final heatmapData = <String, int>{};

  for (var i = 0; i < filtered.length; i++) {
    final item = filtered[i];
    final date = itemDates[i];

    if (item.isPhoto) {
      photoCount++;
      final bucket = item.bucketName;
      if (bucket.toLowerCase().contains('screenshot') ||
          bucket.contains('截屏') ||
          bucket.contains('截图')) {
        screenshotCount++;
      }
    } else if (item.isVideo) {
      videoCount++;
    }

    totalDurationMs += item.duration;
    if (likedIds.contains(item.id)) {
      likedCount++;
    }
    bucketNames.add(item.bucketName);

    final monthStr = date.month.toString().padLeft(2, '0');
    final dayStr = date.day.toString().padLeft(2, '0');
    final activeKey = '$monthStr-$dayStr';
    dayCounts[activeKey] = (dayCounts[activeKey] ?? 0) + 1;

    final fullKey = '${date.year}-$monthStr-$dayStr';
    heatmapData[fullKey] = (heatmapData[fullKey] ?? 0) + 1;
  }

  final totalCount = photoCount + videoCount;
  final totalDurationMins = totalDurationMs ~/ 60000;
  final cameraPhotoCount = (photoCount - screenshotCount).clamp(0, photoCount);

  String? mostActiveDate;
  var mostActiveCount = 0;
  for (final entry in dayCounts.entries) {
    if (entry.value > mostActiveCount) {
      mostActiveCount = entry.value;
      mostActiveDate = entry.key;
    }
  }

  return ShootingStatsData(
    photoCount: photoCount,
    videoCount: videoCount,
    totalCount: totalCount,
    totalDurationMins: totalDurationMins,
    screenshotCount: screenshotCount,
    likedCount: likedCount,
    cameraPhotoCount: cameraPhotoCount,
    mostActiveDate: mostActiveDate,
    mostActiveCount: mostActiveCount,
    locationCount: bucketNames.length,
    heatmapData: Map<String, int>.unmodifiable(heatmapData),
    movieComparison: _calculateMovieComparison(totalDurationMins),
  );
}

MovieComparison _calculateMovieComparison(int totalDurationMins) {
  const movies = <(String en, String zh, int mins)>[
    ('Titanic', '流浪地球', 195),
    ('Avatar', '战狼2', 162),
    ('The Matrix', '你好，李焕英', 136),
    ('Inception', '哪吒之魔童降世', 148),
    ('The Godfather', '长津湖', 175),
    ('Forrest Gump', '满江红', 142),
  ];

  const moviesZhDurations = <int>[125, 123, 128, 110, 176, 159];

  if (totalDurationMins < 45) {
    return MovieComparison(
      type: MovieComparisonType.shortDrama,
      ratioText: (totalDurationMins / 3.0).toStringAsFixed(1),
    );
  }
  if (totalDurationMins < 120) {
    return MovieComparison(
      type: MovieComparisonType.tvSeries,
      ratioText: (totalDurationMins / 45.0).toStringAsFixed(1),
    );
  }
  final index = totalDurationMins % movies.length;
  final movie = movies[index];
  final zhDuration = moviesZhDurations[index];
  // 保持与双语影片时长各自匹配的倍数展示
  return MovieComparison(
    type: MovieComparisonType.movie,
    ratioText: (totalDurationMins / movie.$3).toStringAsFixed(1),
    movieTitleEn: movie.$1,
    movieTitleZh:
        '${movie.$2}|${(totalDurationMins / zhDuration).toStringAsFixed(1)}',
  );
}
