import '../core/media/file_operation_service.dart';
import '../core/media/media_analysis_service.dart';
import '../core/media/media_processing_service.dart';
import '../core/media/media_repository.dart';
import '../core/platform/media_analysis_channel.dart';
import '../core/platform/media_library_channel.dart';
import '../core/platform/media_processing_channel.dart';
import '../core/platform/permissions_channel.dart';
import '../core/platform/sound_effect_channel.dart';
import '../core/preferences/preferences_service.dart';

/// 应用全局依赖装配容器。
class AppDependencies {
  /// 创建一个应用依赖装配实例。
  const AppDependencies({
    required this.preferences,
    required this.permissions,
    required this.mediaLibraryPlatform,
    required this.mediaAnalysisPlatform,
    required this.mediaProcessingPlatform,
    required this.soundEffectPlatform,
    required this.mediaRepository,
    required this.fileOperationService,
    required this.mediaAnalysisService,
    required this.mediaProcessingService,
    required this.soundEffectPlayer,
  });

  /// 偏好与本地状态持久化服务。
  final PreferencesService preferences;

  /// 跨平台权限检查与请求服务。
  final PermissionsPlatformService permissions;

  /// 跨平台媒体库底层接口。
  final MediaLibraryPlatformService mediaLibraryPlatform;

  /// 跨平台端侧分析底层接口。
  final MediaAnalysisPlatformService mediaAnalysisPlatform;

  /// 跨平台媒体压缩底层接口。
  final MediaProcessingPlatformService mediaProcessingPlatform;

  /// 跨平台轻量音效底层接口。
  final SoundEffectPlatformService soundEffectPlatform;

  /// 全局共享媒体仓库。
  final MediaRepository mediaRepository;

  /// 媒体物理文件操作与分享服务。
  final FileOperationService fileOperationService;

  /// 端侧视觉分析与缓存服务。
  final MediaAnalysisService mediaAnalysisService;

  /// 媒体压缩服务。
  final MediaProcessingService mediaProcessingService;

  /// 交互音效播放器。
  final SoundEffectPlayer soundEffectPlayer;

  /// 初始化全局依赖容器。
  static Future<AppDependencies> create({
    PreferencesService? preferences,
    PermissionsPlatformService? permissions,
    MediaLibraryPlatformService? mediaLibraryPlatform,
    MediaAnalysisPlatformService? mediaAnalysisPlatform,
    MediaProcessingPlatformService? mediaProcessingPlatform,
    SoundEffectPlatformService? soundEffectPlatform,
  }) async {
    final resolvedPreferences =
        preferences ?? await PreferencesService.create();
    final resolvedPermissions =
        permissions ?? MethodChannelPermissionsService();
    final resolvedLibraryPlatform =
        mediaLibraryPlatform ?? MethodChannelMediaLibraryService();
    final resolvedAnalysisPlatform =
        mediaAnalysisPlatform ?? MethodChannelMediaAnalysisService();
    final resolvedProcessingPlatform =
        mediaProcessingPlatform ?? MethodChannelMediaProcessingService();
    final resolvedSoundEffectPlatform =
        soundEffectPlatform ?? MethodChannelSoundEffectService();

    final mediaRepository = MediaRepository(resolvedLibraryPlatform);
    final fileOperationService = FileOperationService(
      libraryService: resolvedLibraryPlatform,
      repository: mediaRepository,
    );
    final mediaAnalysisService = MediaAnalysisService(resolvedAnalysisPlatform);
    final mediaProcessingService =
        MediaProcessingService(resolvedProcessingPlatform);
    final soundEffectPlayer = SoundEffectPlayer(
      platformService: resolvedSoundEffectPlatform,
      preferences: resolvedPreferences,
    );

    return AppDependencies(
      preferences: resolvedPreferences,
      permissions: resolvedPermissions,
      mediaLibraryPlatform: resolvedLibraryPlatform,
      mediaAnalysisPlatform: resolvedAnalysisPlatform,
      mediaProcessingPlatform: resolvedProcessingPlatform,
      soundEffectPlatform: resolvedSoundEffectPlatform,
      mediaRepository: mediaRepository,
      fileOperationService: fileOperationService,
      mediaAnalysisService: mediaAnalysisService,
      mediaProcessingService: mediaProcessingService,
      soundEffectPlayer: soundEffectPlayer,
    );
  }
}
