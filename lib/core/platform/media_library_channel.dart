import 'dart:developer' as developer;

import 'package:flutter/services.dart';

import '../model/media_item.dart';
import '../model/relive_result.dart';
import 'platform_channels.dart';

/// 跨平台相册媒体库服务契约。
abstract interface class MediaLibraryPlatformService {
  /// 加载设备相册中全部未进入回收站且排除干扰目录的媒体列表。
  Future<ReliveResult<List<MediaItem>>> fetchAllMedia();

  /// 读取目标媒体的完整 EXIF 拍摄参数。
  Future<ReliveResult<MediaItem>> loadExif(MediaItem item);

  /// 按指定视口尺寸提取媒体缩略图字节流。
  Future<ReliveResult<Uint8List?>> loadThumbnail({
    required int mediaId,
    required Uri uri,
    required int width,
    required int height,
    bool isVideo = false,
  });

  /// 读取视频时长（毫秒）。
  Future<ReliveResult<int?>> loadVideoDurationMs(Uri uri);

  /// 将媒体批量移动归档至指定目录或相册。
  Future<ReliveResult<bool>> moveMedia({
    required List<MediaItem> items,
    required String destinationFolder,
  });

  /// 批量将媒体移入回收站或永久删除。
  Future<ReliveResult<bool>> deleteMedia({
    required List<Uri> uris,
    bool moveToTrash = true,
  });

  /// 调用系统原生分享菜单分享媒体。
  Future<ReliveResult<void>> shareMedia(MediaItem item);

  /// 提取并返回实况/动态照片关联视频的本地文件 URI 字符串。
  Future<ReliveResult<String?>> extractMotionPhotoVideo(MediaItem item);

  /// 将平台媒体标识符解析为播放器可直接读取的本地或内容 URI。
  Future<ReliveResult<String?>> resolvePlayableVideoUri(Uri uri);
}

/// 可选的实况/动态照片增量扫描事件流提供者契约。
abstract interface class MotionPhotoScanSource
    implements MediaLibraryPlatformService {
  /// 后台扫描新发现的实况照片标识符批次流。
  Stream<List<int>> get motionPhotoUpdates;
}

/// 基于 [MethodChannel] 的媒体库平台服务默认实现。
class MethodChannelMediaLibraryService implements MotionPhotoScanSource {
  /// 创建媒体库平台服务实例。
  MethodChannelMediaLibraryService({
    MethodChannel? channel,
    EventChannel? motionEventChannel,
  })  : _channel = channel ?? const MethodChannel(PlatformChannels.mediaLibrary),
        _motionEventChannel = motionEventChannel ??
            const EventChannel(PlatformChannels.mediaLibraryMotionEvents);

  final MethodChannel _channel;
  final EventChannel _motionEventChannel;
  Stream<List<int>>? _motionPhotoUpdates;

  @override
  Stream<List<int>> get motionPhotoUpdates {
    return _motionPhotoUpdates ??= _motionEventChannel
        .receiveBroadcastStream()
        .where((event) => event is List)
        .map((event) => (event as List<Object?>)
            .whereType<num>()
            .map((value) => value.toInt())
            .toList(growable: false))
        .where((ids) => ids.isNotEmpty)
        .handleError((Object error, StackTrace stackTrace) {
      developer.log(
        '实况照片增量扫描流异常',
        name: 'MediaLibraryChannel',
        error: error,
        stackTrace: stackTrace,
      );
    });
  }

  @override
  Future<ReliveResult<List<MediaItem>>> fetchAllMedia() async {
    try {
      final rawList = await _channel.invokeListMethod<Map<Object?, Object?>>(
        'fetchAllMedia',
      );
      if (rawList == null) {
        return const ReliveSuccess<List<MediaItem>>(<MediaItem>[]);
      }
      final items = rawList
          .map(
            (entry) => MediaItem.fromMap(
              entry.map(
                (key, value) => MapEntry<String, Object?>(key.toString(), value),
              ),
            ),
          )
          .toList(growable: false);
      return ReliveSuccess<List<MediaItem>>(items);
    } on PlatformException catch (error, stackTrace) {
      developer.log(
        '加载系统相册失败',
        name: 'MediaLibraryChannel',
        error: error,
        stackTrace: stackTrace,
      );
      return ReliveFailure<List<MediaItem>>(
        ReliveException(
          code: error.code,
          message: error.message ?? '加载系统相册失败',
          cause: error,
        ),
      );
    } on MissingPluginException catch (error, stackTrace) {
      developer.log(
        '媒体库平台通道未注册',
        name: 'MediaLibraryChannel',
        error: error,
        stackTrace: stackTrace,
      );
      return ReliveFailure<List<MediaItem>>(
        ReliveException(
          code: 'missing_plugin',
          message: '媒体库通道未在当前平台注册',
          cause: error,
        ),
      );
    }
  }

  @override
  Future<ReliveResult<MediaItem>> loadExif(MediaItem item) async {
    try {
      final raw = await _channel.invokeMapMethod<Object?, Object?>(
        'loadExif',
        item.toMap(),
      );
      if (raw == null) {
        return ReliveSuccess<MediaItem>(item);
      }
      return ReliveSuccess<MediaItem>(
        MediaItem.fromMap(
          raw.map(
            (key, value) => MapEntry<String, Object?>(key.toString(), value),
          ),
        ),
      );
    } on PlatformException catch (error, stackTrace) {
      developer.log(
        '读取 EXIF 参数失败: ${item.id}',
        name: 'MediaLibraryChannel',
        error: error,
        stackTrace: stackTrace,
      );
      return ReliveFailure<MediaItem>(
        ReliveException(
          code: error.code,
          message: error.message ?? '读取 EXIF 参数失败',
          cause: error,
        ),
      );
    } on MissingPluginException catch (error, stackTrace) {
      developer.log(
        '媒体库平台通道未注册',
        name: 'MediaLibraryChannel',
        error: error,
        stackTrace: stackTrace,
      );
      return ReliveFailure<MediaItem>(
        ReliveException(
          code: 'missing_plugin',
          message: '媒体库通道未在当前平台注册',
          cause: error,
        ),
      );
    }
  }

  @override
  Future<ReliveResult<Uint8List?>> loadThumbnail({
    required int mediaId,
    required Uri uri,
    required int width,
    required int height,
    bool isVideo = false,
  }) async {
    try {
      final bytes = await _channel.invokeMethod<Uint8List>(
        'loadThumbnail',
        <String, Object?>{
          'id': mediaId,
          'uri': uri.toString(),
          'width': width,
          'height': height,
          'isVideo': isVideo,
        },
      );
      return ReliveSuccess<Uint8List?>(bytes);
    } on PlatformException catch (error, stackTrace) {
      developer.log(
        '加载缩略图失败: $mediaId',
        name: 'MediaLibraryChannel',
        error: error,
        stackTrace: stackTrace,
      );
      return ReliveFailure<Uint8List?>(
        ReliveException(
          code: error.code,
          message: error.message ?? '加载缩略图失败',
          cause: error,
        ),
      );
    } on MissingPluginException catch (error, stackTrace) {
      developer.log(
        '媒体库平台通道未注册',
        name: 'MediaLibraryChannel',
        error: error,
        stackTrace: stackTrace,
      );
      return ReliveFailure<Uint8List?>(
        ReliveException(
          code: 'missing_plugin',
          message: '媒体库通道未在当前平台注册',
          cause: error,
        ),
      );
    }
  }

  @override
  Future<ReliveResult<int?>> loadVideoDurationMs(Uri uri) async {
    try {
      final duration = await _channel.invokeMethod<int>(
        'loadVideoDurationMs',
        <String, Object?>{'uri': uri.toString()},
      );
      return ReliveSuccess<int?>(duration);
    } on PlatformException catch (error, stackTrace) {
      developer.log(
        '读取视频时长失败',
        name: 'MediaLibraryChannel',
        error: error,
        stackTrace: stackTrace,
      );
      return ReliveFailure<int?>(
        ReliveException(
          code: error.code,
          message: error.message ?? '读取视频时长失败',
          cause: error,
        ),
      );
    } on MissingPluginException catch (error, stackTrace) {
      developer.log(
        '媒体库平台通道未注册',
        name: 'MediaLibraryChannel',
        error: error,
        stackTrace: stackTrace,
      );
      return ReliveFailure<int?>(
        ReliveException(
          code: 'missing_plugin',
          message: '媒体库通道未在当前平台注册',
          cause: error,
        ),
      );
    }
  }

  @override
  Future<ReliveResult<bool>> moveMedia({
    required List<MediaItem> items,
    required String destinationFolder,
  }) async {
    if (items.isEmpty) {
      return const ReliveSuccess<bool>(true);
    }
    try {
      final confirmed = await _channel.invokeMethod<bool>(
        'moveMedia',
        <String, Object?>{
          'items': items.map((e) => e.toMap()).toList(growable: false),
          'destinationFolder': destinationFolder,
        },
      );
      return ReliveSuccess<bool>(confirmed ?? false);
    } on PlatformException catch (error, stackTrace) {
      developer.log(
        '移动媒体失败',
        name: 'MediaLibraryChannel',
        error: error,
        stackTrace: stackTrace,
      );
      return ReliveFailure<bool>(
        ReliveException(
          code: error.code,
          message: error.message ?? '移动媒体失败',
          cause: error,
        ),
      );
    } on MissingPluginException catch (error, stackTrace) {
      developer.log(
        '媒体库平台通道未注册',
        name: 'MediaLibraryChannel',
        error: error,
        stackTrace: stackTrace,
      );
      return ReliveFailure<bool>(
        ReliveException(
          code: 'missing_plugin',
          message: '媒体库通道未在当前平台注册',
          cause: error,
        ),
      );
    }
  }

  @override
  Future<ReliveResult<bool>> deleteMedia({
    required List<Uri> uris,
    bool moveToTrash = true,
  }) async {
    if (uris.isEmpty) {
      return const ReliveSuccess<bool>(true);
    }
    try {
      final confirmed = await _channel.invokeMethod<bool>(
        'deleteMedia',
        <String, Object?>{
          'uris': uris.map((e) => e.toString()).toList(growable: false),
          'moveToTrash': moveToTrash,
        },
      );
      return ReliveSuccess<bool>(confirmed ?? false);
    } on PlatformException catch (error, stackTrace) {
      developer.log(
        '删除媒体失败',
        name: 'MediaLibraryChannel',
        error: error,
        stackTrace: stackTrace,
      );
      return ReliveFailure<bool>(
        ReliveException(
          code: error.code,
          message: error.message ?? '删除媒体失败',
          cause: error,
        ),
      );
    } on MissingPluginException catch (error, stackTrace) {
      developer.log(
        '媒体库平台通道未注册',
        name: 'MediaLibraryChannel',
        error: error,
        stackTrace: stackTrace,
      );
      return ReliveFailure<bool>(
        ReliveException(
          code: 'missing_plugin',
          message: '媒体库通道未在当前平台注册',
          cause: error,
        ),
      );
    }
  }

  @override
  Future<ReliveResult<void>> shareMedia(MediaItem item) async {
    try {
      await _channel.invokeMethod<void>('shareMedia', item.toMap());
      return const ReliveSuccess<void>(null);
    } on PlatformException catch (error, stackTrace) {
      developer.log(
        '系统分享失败: ${item.id}',
        name: 'MediaLibraryChannel',
        error: error,
        stackTrace: stackTrace,
      );
      return ReliveFailure<void>(
        ReliveException(
          code: error.code,
          message: error.message ?? '系统分享失败',
          cause: error,
        ),
      );
    } on MissingPluginException catch (error, stackTrace) {
      developer.log(
        '媒体库平台通道未注册',
        name: 'MediaLibraryChannel',
        error: error,
        stackTrace: stackTrace,
      );
      return ReliveFailure<void>(
        ReliveException(
          code: 'missing_plugin',
          message: '媒体库通道未在当前平台注册',
          cause: error,
        ),
      );
    }
  }

  @override
  Future<ReliveResult<String?>> extractMotionPhotoVideo(MediaItem item) async {
    try {
      final videoPath = await _channel.invokeMethod<String>(
        'extractMotionPhotoVideo',
        item.toMap(),
      );
      return ReliveSuccess<String?>(videoPath);
    } on PlatformException catch (error, stackTrace) {
      developer.log(
        '提取实况视频失败: ${item.id}',
        name: 'MediaLibraryChannel',
        error: error,
        stackTrace: stackTrace,
      );
      return ReliveFailure<String?>(
        ReliveException(
          code: error.code,
          message: error.message ?? '提取实况视频失败',
          cause: error,
        ),
      );
    } on MissingPluginException catch (error, stackTrace) {
      developer.log(
        '媒体库平台通道未注册',
        name: 'MediaLibraryChannel',
        error: error,
        stackTrace: stackTrace,
      );
      return ReliveFailure<String?>(
        ReliveException(
          code: 'missing_plugin',
          message: '媒体库通道未在当前平台注册',
          cause: error,
        ),
      );
    }
  }

  @override
  Future<ReliveResult<String?>> resolvePlayableVideoUri(Uri uri) async {
    try {
      final resolved = await _channel.invokeMethod<String>(
        'resolvePlayableVideoUri',
        <String, Object?>{'uri': uri.toString()},
      );
      return ReliveSuccess<String?>(resolved);
    } on PlatformException catch (error, stackTrace) {
      developer.log(
        '解析视频播放路径失败: $uri',
        name: 'MediaLibraryChannel',
        error: error,
        stackTrace: stackTrace,
      );
      return ReliveFailure<String?>(
        ReliveException(
          code: error.code,
          message: error.message ?? '解析视频播放路径失败',
          cause: error,
        ),
      );
    } on MissingPluginException catch (error, stackTrace) {
      developer.log(
        '媒体库平台通道未注册',
        name: 'MediaLibraryChannel',
        error: error,
        stackTrace: stackTrace,
      );
      return ReliveFailure<String?>(
        ReliveException(
          code: 'missing_plugin',
          message: '媒体库通道未在当前平台注册',
          cause: error,
        ),
      );
    }
  }
}
