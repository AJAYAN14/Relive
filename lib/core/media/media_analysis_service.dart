import 'dart:async';

import 'package:flutter/foundation.dart';

import '../model/media_item.dart';
import '../model/relive_result.dart';
import '../platform/media_analysis_channel.dart';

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

  /// 统计当前已识别的低质量照片总数。
  int getLowQualityCount() {
    var count = 0;
    for (final entry in _cache.values) {
      if (entry.isLowQuality) {
        count++;
      }
    }
    return count;
  }

  /// 依据感知哈希汉明距离统计相似照片张数。
  int countSimilarPhotos(
    List<MediaItem> items, {
    Set<int> ignoredIds = const <int>{},
  }) {
    var count = 0;
    final visited = Set<int>.of(ignoredIds);
    final photos = items.where((item) => item.isPhoto).toList()
      ..sort((a, b) => b.dateAdded.compareTo(a.dateAdded));

    for (var i = 0; i < photos.length; i++) {
      final current = photos[i];
      if (visited.contains(current.id)) {
        continue;
      }
      final currentHash = getAnalysis(current.id)?.dHash;
      if (currentHash == null || currentHash == 0) {
        continue;
      }

      for (var j = i + 1; j < photos.length; j++) {
        final next = photos[j];
        if (visited.contains(next.id)) {
          continue;
        }
        if ((current.dateAdded - next.dateAdded).abs() > 120) {
          break;
        }
        final nextHash = getAnalysis(next.id)?.dHash;
        if (nextHash == null) {
          continue;
        }
        if (hammingDistance(currentHash, nextHash) <= 7) {
          final isLiveVsStatic = current.isLivePhoto != next.isLivePhoto;
          final isSameMoment = (current.dateAdded - next.dateAdded).abs() <= 2;
          if (isLiveVsStatic && isSameMoment) {
            continue;
          }
          count += 2;
          visited.add(current.id);
          visited.add(next.id);
          break;
        }
      }
    }
    return count;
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
