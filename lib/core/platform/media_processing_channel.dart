import 'dart:developer' as developer;

import 'package:flutter/services.dart';

import '../model/media_item.dart';
import '../model/relive_result.dart';
import 'platform_channels.dart';

/// 压缩完成输出产物描述。
class CompressedMediaOutput {
  /// 创建压缩输出产物描述。
  const CompressedMediaOutput({
    required this.uri,
    required this.outputSizeBytes,
  });

  /// 从平台通道载荷反序列化输出描述。
  factory CompressedMediaOutput.fromMap(Map<Object?, Object?> map) {
    return CompressedMediaOutput(
      uri: Uri.parse(map['uri']! as String),
      outputSizeBytes: (map['outputSizeBytes'] as num).toInt(),
    );
  }

  /// 新生成的压缩媒体 URI。
  final Uri uri;

  /// 输出文件大小（字节）。
  final int outputSizeBytes;
}

/// 媒体压缩实时进度事件。
class CompressionProgressEvent {
  /// 创建压缩进度事件。
  const CompressionProgressEvent({
    required this.mediaId,
    required this.kind,
    required this.progress,
  });

  /// 从事件通道载荷反序列化压缩进度事件。
  factory CompressionProgressEvent.fromMap(Map<Object?, Object?> map) {
    return CompressionProgressEvent(
      mediaId: (map['mediaId'] as num).toInt(),
      kind: (map['kind'] as String?) ?? 'image',
      progress: ((map['progress'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 1.0),
    );
  }

  /// 正在处理的媒体标识。
  final int mediaId;

  /// 压缩任务类型（"image" 或 "video"）。
  final String kind;

  /// 当前单项压缩进度（0.0–1.0）。
  final double progress;
}

/// 跨平台媒体压缩与处理服务契约。
abstract interface class MediaProcessingPlatformService {
  /// 执行单张图片缩放与压缩并保存至系统相册目录。
  Future<ReliveResult<CompressedMediaOutput>> compressImage({
    required MediaItem item,
    required int maxSizePx,
    required int quality,
  });

  /// 执行单个视频转码压缩并保存至系统影片目录。
  Future<ReliveResult<CompressedMediaOutput>> compressVideo({
    required MediaItem item,
    required int targetVideoBitrate,
  });

  /// 订阅压缩实时进度事件流。
  Stream<CompressionProgressEvent> get progressStream;
}

/// 基于 [MethodChannel] 与 [EventChannel] 的媒体压缩服务默认实现。
class MethodChannelMediaProcessingService
    implements MediaProcessingPlatformService {
  /// 创建媒体压缩平台服务实例。
  MethodChannelMediaProcessingService({
    MethodChannel? methodChannel,
    EventChannel? eventChannel,
  })  : _methodChannel = methodChannel ??
            const MethodChannel(PlatformChannels.mediaProcessing),
        _eventChannel = eventChannel ??
            const EventChannel(PlatformChannels.mediaProcessingEvents);

  final MethodChannel _methodChannel;
  final EventChannel _eventChannel;

  @override
  Future<ReliveResult<CompressedMediaOutput>> compressImage({
    required MediaItem item,
    required int maxSizePx,
    required int quality,
  }) async {
    try {
      final raw = await _methodChannel.invokeMapMethod<Object?, Object?>(
        'compressImage',
        <String, Object?>{
          'item': item.toMap(),
          'maxSizePx': maxSizePx,
          'quality': quality,
        },
      );
      if (raw == null || raw['uri'] == null) {
        return const ReliveFailure<CompressedMediaOutput>(
          ReliveException(code: 'compress_failed', message: '图片压缩返回空结果'),
        );
      }
      return ReliveSuccess<CompressedMediaOutput>(
        CompressedMediaOutput.fromMap(raw),
      );
    } on PlatformException catch (error, stackTrace) {
      developer.log(
        '图片压缩失败: ${item.id}',
        name: 'MediaProcessingChannel',
        error: error,
        stackTrace: stackTrace,
      );
      return ReliveFailure<CompressedMediaOutput>(
        ReliveException(
          code: error.code,
          message: error.message ?? '图片压缩失败',
          cause: error,
        ),
      );
    } on MissingPluginException catch (error, stackTrace) {
      developer.log(
        '媒体压缩平台通道未注册',
        name: 'MediaProcessingChannel',
        error: error,
        stackTrace: stackTrace,
      );
      return ReliveFailure<CompressedMediaOutput>(
        ReliveException(
          code: 'missing_plugin',
          message: '媒体压缩通道未在当前平台注册',
          cause: error,
        ),
      );
    }
  }

  @override
  Future<ReliveResult<CompressedMediaOutput>> compressVideo({
    required MediaItem item,
    required int targetVideoBitrate,
  }) async {
    try {
      final raw = await _methodChannel.invokeMapMethod<Object?, Object?>(
        'compressVideo',
        <String, Object?>{
          'item': item.toMap(),
          'targetVideoBitrate': targetVideoBitrate,
        },
      );
      if (raw == null || raw['uri'] == null) {
        return const ReliveFailure<CompressedMediaOutput>(
          ReliveException(code: 'compress_failed', message: '视频压缩返回空结果'),
        );
      }
      return ReliveSuccess<CompressedMediaOutput>(
        CompressedMediaOutput.fromMap(raw),
      );
    } on PlatformException catch (error, stackTrace) {
      developer.log(
        '视频压缩失败: ${item.id}',
        name: 'MediaProcessingChannel',
        error: error,
        stackTrace: stackTrace,
      );
      return ReliveFailure<CompressedMediaOutput>(
        ReliveException(
          code: error.code,
          message: error.message ?? '视频压缩失败',
          cause: error,
        ),
      );
    } on MissingPluginException catch (error, stackTrace) {
      developer.log(
        '媒体压缩平台通道未注册',
        name: 'MediaProcessingChannel',
        error: error,
        stackTrace: stackTrace,
      );
      return ReliveFailure<CompressedMediaOutput>(
        ReliveException(
          code: 'missing_plugin',
          message: '媒体压缩通道未在当前平台注册',
          cause: error,
        ),
      );
    }
  }

  @override
  Stream<CompressionProgressEvent> get progressStream {
    return _eventChannel
        .receiveBroadcastStream()
        .where((event) => event is Map<Object?, Object?>)
        .map(
          (event) => CompressionProgressEvent.fromMap(
            event as Map<Object?, Object?>,
          ),
        );
  }
}
