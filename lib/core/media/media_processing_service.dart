import '../model/media_item.dart';
import '../model/relive_result.dart';
import '../platform/media_processing_channel.dart';

/// 媒体压缩处理服务。
class MediaProcessingService {
  /// 创建媒体压缩服务实例。
  const MediaProcessingService(this._processingPlatform);

  final MediaProcessingPlatformService _processingPlatform;

  /// 订阅实时压缩进度事件流。
  Stream<CompressionProgressEvent> get progressStream =>
      _processingPlatform.progressStream;

  /// 执行单张图片缩放压缩并保存到系统相册。
  Future<ReliveResult<CompressedMediaOutput>> compressImage({
    required MediaItem item,
    required int maxSizePx,
    required int quality,
  }) {
    return _processingPlatform.compressImage(
      item: item,
      maxSizePx: maxSizePx,
      quality: quality,
    );
  }

  /// 执行单个视频转码压缩并保存到系统影片目录。
  Future<ReliveResult<CompressedMediaOutput>> compressVideo({
    required MediaItem item,
    required int targetVideoBitrate,
  }) {
    return _processingPlatform.compressVideo(
      item: item,
      targetVideoBitrate: targetVideoBitrate,
    );
  }
}
