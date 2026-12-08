/// 双端原生平台通道名称常量表。
abstract final class PlatformChannels {
  /// 权限检查与授权通道。
  static const String permissions = 'com.jian.relive/permissions';

  /// 相册媒体库读写、缩略图、删除移动与分享通道。
  static const String mediaLibrary = 'com.jian.relive/media_library';

  /// 相册实况/动态照片后台扫描增量发现事件流通道。
  static const String mediaLibraryMotionEvents =
      'com.jian.relive/media_library/motion_events';

  /// 端侧图像与视觉分析通道。
  static const String mediaAnalysis = 'com.jian.relive/media_analysis';

  /// 端侧视觉分析进度事件流通道。
  static const String mediaAnalysisEvents =
      'com.jian.relive/media_analysis/events';

  /// 媒体压缩与转码通道。
  static const String mediaProcessing = 'com.jian.relive/media_processing';

  /// 媒体压缩进度事件流通道。
  static const String mediaProcessingEvents =
      'com.jian.relive/media_processing/events';

  /// 轻量交互音效播放通道。
  static const String soundEffects = 'com.jian.relive/sound_effects';
}
