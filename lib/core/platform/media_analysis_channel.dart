import 'dart:developer' as developer;

import 'package:flutter/services.dart';

import '../model/media_item.dart';
import '../model/relive_result.dart';
import 'platform_channels.dart';

/// 单张媒体的端侧视觉分析结果。
class MediaAnalysisResult {
  /// 创建一个视觉分析结果实例。
  const MediaAnalysisResult({
    required this.id,
    this.dHash = 0,
    this.blurVariance = 0.0,
    this.exposureAvg = 128,
    this.solidColorStdDev = 100.0,
    this.faceCount = 0,
    this.maxFaceSize = 0.0,
    this.hasClosedEyes = false,
    this.timestamp = 0,
  });

  /// 从平台映射反序列化分析结果。
  factory MediaAnalysisResult.fromMap(Map<Object?, Object?> map) {
    return MediaAnalysisResult(
      id: (map['id'] as num).toInt(),
      dHash: (map['dHash'] as num?)?.toInt() ?? 0,
      blurVariance: (map['blurVariance'] as num?)?.toDouble() ?? 0.0,
      exposureAvg: (map['exposureAvg'] as num?)?.toInt() ?? 128,
      solidColorStdDev: (map['solidColorStdDev'] as num?)?.toDouble() ?? 100.0,
      faceCount: (map['faceCount'] as num?)?.toInt() ?? 0,
      maxFaceSize: (map['maxFaceSize'] as num?)?.toDouble() ?? 0.0,
      hasClosedEyes: (map['hasClosedEyes'] as bool?) ?? false,
      timestamp: (map['timestamp'] as num?)?.toInt() ?? 0,
    );
  }

  /// 媒体唯一标识符。
  final int id;

  /// 64 位感知差分哈希值。
  final int dHash;

  /// 拉普拉斯清晰度方差。
  final double blurVariance;

  /// 平均亮度值（0–255）。
  final int exposureAvg;

  /// 亮度分布标准差（纯色判定）。
  final double solidColorStdDev;

  /// 检测到的人脸数量。
  final int faceCount;

  /// 最大人脸面积占画面比例。
  final double maxFaceSize;

  /// 是否检测到主视角人脸闭眼。
  final bool hasClosedEyes;

  /// 分析完成时间戳。
  final int timestamp;

  /// 是否属于低质量图像（模糊、过暗、过曝、闭眼或纯色）。
  bool get isLowQuality =>
      blurVariance < 100.0 ||
      exposureAvg < 40 ||
      exposureAvg > 215 ||
      hasClosedEyes ||
      solidColorStdDev < 10.0;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is MediaAnalysisResult &&
            runtimeType == other.runtimeType &&
            id == other.id &&
            dHash == other.dHash &&
            blurVariance == other.blurVariance &&
            exposureAvg == other.exposureAvg &&
            solidColorStdDev == other.solidColorStdDev &&
            faceCount == other.faceCount &&
            maxFaceSize == other.maxFaceSize &&
            hasClosedEyes == other.hasClosedEyes &&
            timestamp == other.timestamp;
  }

  @override
  int get hashCode => Object.hash(
        id,
        dHash,
        blurVariance,
        exposureAvg,
        solidColorStdDev,
        faceCount,
        maxFaceSize,
        hasClosedEyes,
        timestamp,
      );
}

/// 端侧扫描进度事件。
class MediaAnalysisProgressEvent {
  /// 创建一个扫描进度事件。
  const MediaAnalysisProgressEvent({
    required this.isScanning,
    required this.progress,
    required this.scanRatePerMinute,
  });

  /// 从事件通道载荷反序列化进度事件。
  factory MediaAnalysisProgressEvent.fromMap(Map<Object?, Object?> map) {
    return MediaAnalysisProgressEvent(
      isScanning: (map['isScanning'] as bool?) ?? false,
      progress: ((map['progress'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 1.0),
      scanRatePerMinute: (map['scanRatePerMinute'] as num?)?.toDouble() ?? 0.0,
    );
  }

  /// 当前是否仍在执行后台扫描。
  final bool isScanning;

  /// 整体扫描进度（0.0–1.0）。
  final double progress;

  /// 平滑扫描速率（张/分钟）。
  final double scanRatePerMinute;
}

/// 跨平台端侧媒体分析服务契约。
abstract interface class MediaAnalysisPlatformService {
  /// 对单张图片执行离线内容标签识别。
  Future<ReliveResult<List<String>>> analyzeImageLabels({
    required Uri uri,
    String languageCode = 'en',
  });

  /// 启动全量照片端侧分析后台任务。
  Future<ReliveResult<void>> startScan(List<MediaItem> items);

  /// 停止正在进行的扫描任务。
  Future<ReliveResult<void>> stopScan();

  /// 获取单张媒体的已缓存分析结果。
  Future<ReliveResult<MediaAnalysisResult?>> getAnalysis(int mediaId);

  /// 读取所有已持久化的分析结果映射表。
  Future<ReliveResult<Map<int, MediaAnalysisResult>>> getAllAnalysis();

  /// 订阅原生后台扫描进度流。
  Stream<MediaAnalysisProgressEvent> get progressStream;
}

/// 基于 [MethodChannel] 与 [EventChannel] 的媒体分析服务默认实现。
class MethodChannelMediaAnalysisService implements MediaAnalysisPlatformService {
  /// 创建媒体分析平台服务实例。
  MethodChannelMediaAnalysisService({
    MethodChannel? methodChannel,
    EventChannel? eventChannel,
  })  : _methodChannel =
            methodChannel ?? const MethodChannel(PlatformChannels.mediaAnalysis),
        _eventChannel = eventChannel ??
            const EventChannel(PlatformChannels.mediaAnalysisEvents);

  final MethodChannel _methodChannel;
  final EventChannel _eventChannel;

  @override
  Future<ReliveResult<List<String>>> analyzeImageLabels({
    required Uri uri,
    String languageCode = 'en',
  }) async {
    try {
      final labels = await _methodChannel.invokeListMethod<String>(
        'analyzeImageLabels',
        <String, Object?>{
          'uri': uri.toString(),
          'languageCode': languageCode,
        },
      );
      return ReliveSuccess<List<String>>(labels ?? const <String>[]);
    } on PlatformException catch (error, stackTrace) {
      developer.log(
        '分析图像标签失败',
        name: 'MediaAnalysisChannel',
        error: error,
        stackTrace: stackTrace,
      );
      return ReliveFailure<List<String>>(
        ReliveException(
          code: error.code,
          message: error.message ?? '分析图像标签失败',
          cause: error,
        ),
      );
    } on MissingPluginException catch (error, stackTrace) {
      developer.log(
        '媒体分析平台通道未注册',
        name: 'MediaAnalysisChannel',
        error: error,
        stackTrace: stackTrace,
      );
      return ReliveFailure<List<String>>(
        ReliveException(
          code: 'missing_plugin',
          message: '媒体分析通道未在当前平台注册',
          cause: error,
        ),
      );
    }
  }

  @override
  Future<ReliveResult<void>> startScan(List<MediaItem> items) async {
    try {
      await _methodChannel.invokeMethod<void>(
        'startScan',
        <String, Object?>{
          'items': items.map((e) => e.toMap()).toList(growable: false),
        },
      );
      return const ReliveSuccess<void>(null);
    } on PlatformException catch (error, stackTrace) {
      developer.log(
        '启动扫描任务失败',
        name: 'MediaAnalysisChannel',
        error: error,
        stackTrace: stackTrace,
      );
      return ReliveFailure<void>(
        ReliveException(
          code: error.code,
          message: error.message ?? '启动扫描任务失败',
          cause: error,
        ),
      );
    } on MissingPluginException catch (error, stackTrace) {
      developer.log(
        '媒体分析平台通道未注册',
        name: 'MediaAnalysisChannel',
        error: error,
        stackTrace: stackTrace,
      );
      return ReliveFailure<void>(
        ReliveException(
          code: 'missing_plugin',
          message: '媒体分析通道未在当前平台注册',
          cause: error,
        ),
      );
    }
  }

  @override
  Future<ReliveResult<void>> stopScan() async {
    try {
      await _methodChannel.invokeMethod<void>('stopScan');
      return const ReliveSuccess<void>(null);
    } on PlatformException catch (error, stackTrace) {
      developer.log(
        '停止扫描任务失败',
        name: 'MediaAnalysisChannel',
        error: error,
        stackTrace: stackTrace,
      );
      return ReliveFailure<void>(
        ReliveException(
          code: error.code,
          message: error.message ?? '停止扫描任务失败',
          cause: error,
        ),
      );
    } on MissingPluginException catch (error, stackTrace) {
      developer.log(
        '媒体分析平台通道未注册',
        name: 'MediaAnalysisChannel',
        error: error,
        stackTrace: stackTrace,
      );
      return ReliveFailure<void>(
        ReliveException(
          code: 'missing_plugin',
          message: '媒体分析通道未在当前平台注册',
          cause: error,
        ),
      );
    }
  }

  @override
  Future<ReliveResult<MediaAnalysisResult?>> getAnalysis(int mediaId) async {
    try {
      final raw = await _methodChannel.invokeMapMethod<Object?, Object?>(
        'getAnalysis',
        <String, Object?>{'id': mediaId},
      );
      if (raw == null) {
        return const ReliveSuccess<MediaAnalysisResult?>(null);
      }
      return ReliveSuccess<MediaAnalysisResult?>(
        MediaAnalysisResult.fromMap(raw),
      );
    } on PlatformException catch (error, stackTrace) {
      developer.log(
        '读取单张分析结果失败: $mediaId',
        name: 'MediaAnalysisChannel',
        error: error,
        stackTrace: stackTrace,
      );
      return ReliveFailure<MediaAnalysisResult?>(
        ReliveException(
          code: error.code,
          message: error.message ?? '读取分析结果失败',
          cause: error,
        ),
      );
    } on MissingPluginException catch (error, stackTrace) {
      developer.log(
        '媒体分析平台通道未注册',
        name: 'MediaAnalysisChannel',
        error: error,
        stackTrace: stackTrace,
      );
      return ReliveFailure<MediaAnalysisResult?>(
        ReliveException(
          code: 'missing_plugin',
          message: '媒体分析通道未在当前平台注册',
          cause: error,
        ),
      );
    }
  }

  @override
  Future<ReliveResult<Map<int, MediaAnalysisResult>>> getAllAnalysis() async {
    try {
      final rawMap = await _methodChannel.invokeMapMethod<Object?, Object?>(
        'getAllAnalysis',
      );
      if (rawMap == null) {
        return const ReliveSuccess<Map<int, MediaAnalysisResult>>(
          <int, MediaAnalysisResult>{},
        );
      }
      final result = <int, MediaAnalysisResult>{};
      for (final entry in rawMap.entries) {
        final id = int.tryParse(entry.key.toString());
        final value = entry.value;
        if (id != null && value is Map<Object?, Object?>) {
          result[id] = MediaAnalysisResult.fromMap(value);
        }
      }
      return ReliveSuccess<Map<int, MediaAnalysisResult>>(result);
    } on PlatformException catch (error, stackTrace) {
      developer.log(
        '读取全量分析缓存失败',
        name: 'MediaAnalysisChannel',
        error: error,
        stackTrace: stackTrace,
      );
      return ReliveFailure<Map<int, MediaAnalysisResult>>(
        ReliveException(
          code: error.code,
          message: error.message ?? '读取全量分析缓存失败',
          cause: error,
        ),
      );
    } on MissingPluginException catch (error, stackTrace) {
      developer.log(
        '媒体分析平台通道未注册',
        name: 'MediaAnalysisChannel',
        error: error,
        stackTrace: stackTrace,
      );
      return ReliveFailure<Map<int, MediaAnalysisResult>>(
        ReliveException(
          code: 'missing_plugin',
          message: '媒体分析通道未在当前平台注册',
          cause: error,
        ),
      );
    }
  }

  @override
  Stream<MediaAnalysisProgressEvent> get progressStream {
    return _eventChannel
        .receiveBroadcastStream()
        .where((event) => event is Map<Object?, Object?>)
        .map(
          (event) => MediaAnalysisProgressEvent.fromMap(
            event as Map<Object?, Object?>,
          ),
        );
  }
}
