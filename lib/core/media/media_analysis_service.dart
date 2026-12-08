import 'dart:async';

import 'package:flutter/foundation.dart';

import '../model/media_item.dart';
import '../model/relive_result.dart';
import '../platform/media_analysis_channel.dart';

/// 低质量照片判定核心分类，用于在核心分析层与清理展示层共享同一套判定标准。
enum MediaLowQualityCategory {
  smallFile,
  lowResolution,
  solidColor,
  underexposed,
  overexposed,
  blur,
  closedEyes,
}

/// 端侧视觉分析管理与结果缓存服务。
class MediaAnalysisService extends ChangeNotifier {
  /// 创建端侧分析服务实例。
  MediaAnalysisService(this._analysisPlatform) {
    _progressSubscription = _analysisPlatform.progressStream.listen(
      (event) async {
        final wasScanning = _isScanning;
        _isScanning = event.isScanning;
        _progress = event.progress;
        _scanRatePerMinute = event.scanRatePerMinute;
        if (wasScanning && !event.isScanning) {
          await syncCacheFromPlatform();
        }
        notifyListeners();
      },
      onError: (Object _) {
        _isScanning = false;
        notifyListeners();
      },
    );
  }

  final MediaAnalysisPlatformService _analysisPlatform;
  StreamSubscription<MediaAnalysisProgressEvent>? _progressSubscription;

  final Map<int, MediaAnalysisResult> _cache = <int, MediaAnalysisResult>{};
  bool _isScanning = false;
  double _progress = 0.0;
  double _scanRatePerMinute = 0.0;

  /// 当前是否正在进行端侧扫描。
  bool get isScanning => _isScanning;

  /// 当前扫描整体进度（0.0–1.0）。
  double get progress => _progress;

  /// 当前平滑扫描速率（张/分钟）。
  double get scanRatePerMinute => _scanRatePerMinute;

  /// 已缓存的分析结果只读映射表。
  Map<int, MediaAnalysisResult> get cache =>
      Map<int, MediaAnalysisResult>.unmodifiable(_cache);

  /// 从原生端同步全部已缓存的视觉分析结果。
  Future<ReliveResult<void>> syncCacheFromPlatform() async {
    final result = await _analysisPlatform.getAllAnalysis();
    switch (result) {
      case ReliveSuccess<Map<int, MediaAnalysisResult>>(:final value):
        _cache
          ..clear()
          ..addAll(value);
        notifyListeners();
        return const ReliveSuccess<void>(null);
      case ReliveFailure<Map<int, MediaAnalysisResult>>(:final exception):
        return ReliveFailure<void>(exception);
    }
  }

  /// 注入或更新内存分析结果缓存（便于增量同步与单元测试）。
  void putAnalysisResults(Iterable<MediaAnalysisResult> results) {
    for (final entry in results) {
      _cache[entry.id] = entry;
    }
    notifyListeners();
  }

  /// 获取单张媒体的视觉分析结果缓存。
  MediaAnalysisResult? getAnalysis(int id) => _cache[id];

  /// 统计当前已识别的低质量照片总数（兼容仅基于缓存结果的无参统计）。
  int getLowQualityCount() {
    var count = 0;
    for (final entry in _cache.values) {
      if (entry.isLowQuality) {
        count++;
      }
    }
    return count;
  }

  /// 基于媒体列表与缓存结果按统一标准统计低质量照片总数（与清理页完全对齐）。
  int countLowQualityPhotos(
    List<MediaItem> items, {
    Set<int> ignoredIds = const <int>{},
  }) {
    var count = 0;
    for (final item in items) {
      if (!item.isPhoto || ignoredIds.contains(item.id)) {
        continue;
      }
      if (item.livePhotoVideoId != null &&
          ignoredIds.contains(item.livePhotoVideoId)) {
        continue;
      }
      if (evaluateLowQuality(item, _cache[item.id]) != null) {
        count++;
      }
    }
    return count;
  }

  /// 按统一规则判定单张照片是否属于低质量并返回主因。
  static MediaLowQualityCategory? evaluateLowQuality(
    MediaItem photo,
    MediaAnalysisResult? analysis,
  ) {
    const minFileSizeBytes = 50 * 1024;
    const minPixelsThreshold = 500000;
    const solidColorStdDevThreshold = 5.0;
    const underexposedThreshold = 40;
    const overexposedThreshold = 220;
    const blurVarianceThreshold = 100.0;

    if (photo.size < minFileSizeBytes) {
      return MediaLowQualityCategory.smallFile;
    }
    if (photo.width > 0 &&
        photo.height > 0 &&
        photo.width * photo.height < minPixelsThreshold) {
      return MediaLowQualityCategory.lowResolution;
    }
    if (analysis == null) {
      return null;
    }
    if (analysis.solidColorStdDev < solidColorStdDevThreshold) {
      return MediaLowQualityCategory.solidColor;
    }
    final displayLower = photo.displayName.toLowerCase();
    final bucketLower = photo.bucketName.toLowerCase();
    final isScreenshot = displayLower.contains('screenshot') ||
        photo.displayName.contains('截屏') ||
        bucketLower.contains('screenshot') ||
        photo.bucketName.contains('截屏');
    if (!isScreenshot) {
      if (analysis.exposureAvg < underexposedThreshold) {
        return MediaLowQualityCategory.underexposed;
      }
      if (analysis.exposureAvg > overexposedThreshold) {
        return MediaLowQualityCategory.overexposed;
      }
      if (analysis.blurVariance < blurVarianceThreshold) {
        return MediaLowQualityCategory.blur;
      }
    }
    if (analysis.hasClosedEyes) {
      return MediaLowQualityCategory.closedEyes;
    }
    return null;
  }

  /// 依据感知哈希汉明距离聚类出相似照片对列表，供统计与清理页共用。
  static List<List<MediaItem>> findSimilarPhotoPairs(
    List<MediaItem> items,
    Map<int, MediaAnalysisResult> analysisMap, {
    Set<int> ignoredIds = const <int>{},
  }) {
    const similarityThreshold = 7;
    const timeWindowSec = 120;

    final pairs = <List<MediaItem>>[];
    final visited = Set<int>.of(ignoredIds);
    final photos = items.where((item) => item.isPhoto).toList()
      ..sort((a, b) => b.dateAdded.compareTo(a.dateAdded));

    for (var i = 0; i < photos.length; i++) {
      final current = photos[i];
      if (visited.contains(current.id)) {
        continue;
      }
      final currentHash = analysisMap[current.id]?.dHash;
      if (currentHash == null || currentHash == 0) {
        continue;
      }

      for (var j = i + 1; j < photos.length; j++) {
        final next = photos[j];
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
        if (hammingDistance(currentHash, nextHash) <= similarityThreshold) {
          final isLiveVsStatic = current.isLivePhoto != next.isLivePhoto;
          final isSameMoment = (current.dateAdded - next.dateAdded).abs() <= 2;
          if (isLiveVsStatic && isSameMoment) {
            continue;
          }
          pairs.add(<MediaItem>[current, next]);
          visited.add(current.id);
          visited.add(next.id);
          break;
        }
      }
    }
    return pairs;
  }

  /// 依据感知哈希汉明距离统计相似照片张数。
  int countSimilarPhotos(
    List<MediaItem> items, {
    Set<int> ignoredIds = const <int>{},
  }) {
    return findSimilarPhotoPairs(items, _cache, ignoredIds: ignoredIds).length *
        2;
  }

  /// 计算两个 64 位感知哈希之间的汉明距离。
  static int hammingDistance(int a, int b) {
    var diff = a ^ b;
    var count = 0;
    while (diff != 0) {
      diff &= diff - 1;
      count++;
    }
    return count;
  }

  /// 对单张图片执行离线内容标签识别。
  Future<ReliveResult<List<String>>> analyzeImageLabels({
    required Uri uri,
    String languageCode = 'en',
  }) {
    return _analysisPlatform.analyzeImageLabels(
      uri: uri,
      languageCode: languageCode,
    );
  }

  /// 启动全量照片端侧分析后台扫描任务。
  Future<ReliveResult<void>> startScan(List<MediaItem> items) async {
    _isScanning = true;
    notifyListeners();
    final result = await _analysisPlatform.startScan(items);
    if (result case ReliveFailure<void>()) {
      _isScanning = false;
      notifyListeners();
    }
    return result;
  }

  /// 终止后台端侧分析任务。
  Future<ReliveResult<void>> stopScan() async {
    final result = await _analysisPlatform.stopScan();
    _isScanning = false;
    notifyListeners();
    return result;
  }

  @override
  void dispose() {
    _progressSubscription?.cancel();
    super.dispose();
  }
}
