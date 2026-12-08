import 'dart:typed_data';

import '../model/media_item.dart';
import '../model/relive_result.dart';
import '../platform/media_library_channel.dart';
import 'media_repository.dart';

/// 媒体文件物理操作与分享服务。
class FileOperationService {
  /// 创建文件操作服务实例。
  const FileOperationService({
    required this._libraryService,
    required this._repository,
  });

  final MediaLibraryPlatformService _libraryService;
  final MediaRepository _repository;

  /// 将媒体批量移动至目标相册或目录。
  Future<ReliveResult<bool>> moveMedia({
    required List<MediaItem> items,
    required String destinationFolder,
  }) async {
    final result = await _libraryService.moveMedia(
      items: items,
      destinationFolder: destinationFolder,
    );
    if (result case ReliveSuccess<bool>(value: true)) {
      await _libraryService.fetchAllMedia().then((refreshed) {
        if (refreshed case ReliveSuccess<List<MediaItem>>(:final value)) {
          _repository.updateMediaList(value);
        }
      });
    }
    return result;
  }

  /// 批量移入系统废纸篓或永久删除媒体，授权确认后同步更新共享仓库。
  Future<ReliveResult<bool>> deleteMedia({
    required List<MediaItem> items,
    bool moveToTrash = true,
  }) async {
    if (items.isEmpty) {
      return const ReliveSuccess<bool>(true);
    }
    final result = await _libraryService.deleteMedia(
      uris: items.map((e) => e.uri).toList(growable: false),
      moveToTrash: moveToTrash,
    );
    if (result case ReliveSuccess<bool>(value: true)) {
      _repository.removeMediaItems(items.map((e) => e.id).toSet());
    }
    return result;
  }

  /// 调用系统原生分享菜单分享媒体。
  Future<ReliveResult<void>> shareMedia(MediaItem item) {
    return _libraryService.shareMedia(item);
  }

  /// 提取并返回实况/动态照片关联视频的本地文件路径。
  Future<ReliveResult<String?>> extractMotionPhotoVideo(MediaItem item) {
    return _libraryService.extractMotionPhotoVideo(item);
  }

  /// 将媒体 URI 解析为播放器可直接播放的路径或内容地址。
  Future<ReliveResult<String?>> resolvePlayableVideoUri(Uri uri) {
    return _libraryService.resolvePlayableVideoUri(uri);
  }

  /// 按指定视口尺寸提取媒体缩略图。
  Future<ReliveResult<Uint8List?>> loadThumbnail({
    required MediaItem item,
    required int width,
    required int height,
  }) {
    return _libraryService.loadThumbnail(
      mediaId: item.id,
      uri: item.uri,
      width: width,
      height: height,
      isVideo: item.isVideo,
    );
  }

  /// 获取视频总时长（毫秒）。
  Future<ReliveResult<int?>> loadVideoDurationMs(Uri uri) {
    return _libraryService.loadVideoDurationMs(uri);
  }
}
