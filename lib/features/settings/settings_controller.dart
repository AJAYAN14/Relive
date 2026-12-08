import 'package:flutter/foundation.dart';

import '../../core/l10n/app_language.dart';
import '../../core/media/media_repository.dart';
import '../../core/preferences/preferences_service.dart';

/// 设置模块不可变界面状态。
@immutable
class SettingsState {
  /// 创建一个设置状态快照。
  const SettingsState({
    this.batchSize = 16,
    this.autoAdvanceBatch = false,
    this.queueOrder = 'random',
    this.muteVideos = true,
    this.isSoundEffectsEnabled = true,
    this.isHapticsEnabled = true,
    this.isDarkThemeEnabled = false,
    this.avatarType = 'girl',
    this.language = AppLanguage.english,
    this.isFirstLaunch = false,
  });

  /// 单次整理卡片批次大小（范围 10~30）。
  final int batchSize;

  /// 完成一批整理后是否自动加载下一批。
  final bool autoAdvanceBatch;

  /// 整理队列排序方式（`random` 或 `time`）。
  final String queueOrder;

  /// 是否默认静音播放视频。
  final bool muteVideos;

  /// 是否启用交互音效。
  final bool isSoundEffectsEnabled;

  /// 是否启用触觉反馈。
  final bool isHapticsEnabled;

  /// 是否启用深色主题。
  final bool isDarkThemeEnabled;

  /// 助手头像风格标识（`girl` 或 `boy`）。
  final String avatarType;

  /// 当前应用界面语言。
  final AppLanguage language;

  /// 是否尚未完成首次启动引导。
  final bool isFirstLaunch;

  /// 返回修改部分字段后的新状态实例。
  SettingsState copyWith({
    int? batchSize,
    bool? autoAdvanceBatch,
    String? queueOrder,
    bool? muteVideos,
    bool? isSoundEffectsEnabled,
    bool? isHapticsEnabled,
    bool? isDarkThemeEnabled,
    String? avatarType,
    AppLanguage? language,
    bool? isFirstLaunch,
  }) {
    return SettingsState(
      batchSize: batchSize ?? this.batchSize,
      autoAdvanceBatch: autoAdvanceBatch ?? this.autoAdvanceBatch,
      queueOrder: queueOrder ?? this.queueOrder,
      muteVideos: muteVideos ?? this.muteVideos,
      isSoundEffectsEnabled:
          isSoundEffectsEnabled ?? this.isSoundEffectsEnabled,
      isHapticsEnabled: isHapticsEnabled ?? this.isHapticsEnabled,
      isDarkThemeEnabled: isDarkThemeEnabled ?? this.isDarkThemeEnabled,
      avatarType: avatarType ?? this.avatarType,
      language: language ?? this.language,
      isFirstLaunch: isFirstLaunch ?? this.isFirstLaunch,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is SettingsState &&
            runtimeType == other.runtimeType &&
            batchSize == other.batchSize &&
            autoAdvanceBatch == other.autoAdvanceBatch &&
            queueOrder == other.queueOrder &&
            muteVideos == other.muteVideos &&
            isSoundEffectsEnabled == other.isSoundEffectsEnabled &&
            isHapticsEnabled == other.isHapticsEnabled &&
            isDarkThemeEnabled == other.isDarkThemeEnabled &&
            avatarType == other.avatarType &&
            language == other.language &&
            isFirstLaunch == other.isFirstLaunch;
  }

  @override
  int get hashCode => Object.hash(
        batchSize,
        autoAdvanceBatch,
        queueOrder,
        muteVideos,
        isSoundEffectsEnabled,
        isHapticsEnabled,
        isDarkThemeEnabled,
        avatarType,
        language,
        isFirstLaunch,
      );
}

/// 设置模块状态控制器。
class SettingsController extends ChangeNotifier {
  /// 创建设置控制器实例。
  SettingsController(
    this._preferences, {
    this.mediaRepository,
  }) : _state = _readState(_preferences) {
    _preferences.addListener(_onPreferencesChanged);
  }

  final PreferencesService _preferences;

  /// 可选共享媒体仓库，用于在全局释放已保留照片时剔除配对副 ID 重复扣减。
  final MediaRepository? mediaRepository;
  SettingsState _state;

  /// 当前只读设置状态。
  SettingsState get state => _state;

  static SettingsState _readState(PreferencesService preferences) {
    return SettingsState(
      batchSize: preferences.batchSize.clamp(10, 30),
      autoAdvanceBatch: preferences.autoAdvanceBatch,
      queueOrder: preferences.queueOrder,
      muteVideos: preferences.muteVideos,
      isSoundEffectsEnabled: preferences.isSoundEffectsEnabled,
      isHapticsEnabled: preferences.isHapticsEnabled,
      isDarkThemeEnabled: preferences.isDarkThemeEnabled,
      avatarType: preferences.avatarType,
      language: preferences.language,
      isFirstLaunch: !preferences.isOnboardingCompleted,
    );
  }

  void _onPreferencesChanged() {
    final nextState = _readState(_preferences);
    if (nextState != _state) {
      _state = nextState;
      notifyListeners();
    }
  }

  /// 更新单次滑卡整理批次大小（自动约束至 10~30）。
  Future<void> setBatchSize(int size) async {
    final coerced = size.clamp(10, 30);
    if (coerced == _state.batchSize) {
      return;
    }
    _state = _state.copyWith(batchSize: coerced);
    notifyListeners();
    await _preferences.setBatchSize(coerced);
  }

  /// 更新批次完成后是否自动继续开关。
  Future<void> setAutoAdvanceBatch(bool value) async {
    _state = _state.copyWith(autoAdvanceBatch: value);
    notifyListeners();
    await _preferences.setAutoAdvanceBatch(value);
  }

  /// 更新整理队列排序方式。
  Future<void> setQueueOrder(String order) async {
    _state = _state.copyWith(queueOrder: order);
    notifyListeners();
    await _preferences.setQueueOrder(order);
  }

  /// 更新默认静音播放视频开关。
  Future<void> setMuteVideos(bool value) async {
    _state = _state.copyWith(muteVideos: value);
    notifyListeners();
    await _preferences.setMuteVideos(value);
  }

  /// 更新交互音效开关。
  Future<void> setSoundEffectsEnabled(bool value) async {
    _state = _state.copyWith(isSoundEffectsEnabled: value);
    notifyListeners();
    await _preferences.setSoundEffectsEnabled(value);
  }

  /// 更新触觉反馈开关。
  Future<void> setHapticsEnabled(bool value) async {
    _state = _state.copyWith(isHapticsEnabled: value);
    notifyListeners();
    await _preferences.setHapticsEnabled(value);
  }

  /// 更新深色主题开关。
  Future<void> setDarkThemeEnabled(bool value) async {
    _state = _state.copyWith(isDarkThemeEnabled: value);
    notifyListeners();
    await _preferences.setDarkThemeEnabled(value);
  }

  /// 更新整理助手头像风格。
  Future<void> setAvatarType(String type) async {
    _state = _state.copyWith(avatarType: type);
    notifyListeners();
    await _preferences.setAvatarType(type);
  }

  /// 更新应用显示语言；当切换为阿拉伯语时同步规范助手头像。
  Future<void> setLanguage(AppLanguage language) async {
    final shouldForceBoyAvatar =
        language == AppLanguage.arabic && _state.avatarType != 'boy';
    _state = _state.copyWith(
      language: language,
      avatarType: shouldForceBoyAvatar ? 'boy' : _state.avatarType,
    );
    notifyListeners();
    if (shouldForceBoyAvatar) {
      await _preferences.batchUpdate(() async {
        await _preferences.setLanguage(language);
        await _preferences.setAvatarType('boy');
      });
    } else {
      await _preferences.setLanguage(language);
    }
  }

  /// 标记首次启动引导流程已完成。
  Future<void> completeOnboarding() async {
    _state = _state.copyWith(isFirstLaunch: false);
    notifyListeners();
    await _preferences.setOnboardingCompleted(true);
  }

  /// 清除所有已保留照片的已处理标记，使其可重新进入整理队列。
  Future<void> releaseKeptPhotos() async {
    final processed = Set<int>.of(_preferences.processedIds);
    final liked = _preferences.likedIds;
    final pendingTrash = _preferences.pendingTrashIds;
    final moved = _preferences.movedIds;

    final toRemove = processed
        .where(
          (id) =>
              !liked.contains(id) &&
              !pendingTrash.contains(id) &&
              !moved.contains(id),
        )
        .toSet();

    if (toRemove.isEmpty) {
      return;
    }

    var decrementCount = toRemove.length;
    final repo = mediaRepository;
    if (repo != null && repo.isInitialLoaded) {
      final primaryReleaseCount =
          toRemove.where((id) => repo.findMediaItem(id) != null).length;
      decrementCount = primaryReleaseCount;
    }

    processed.removeAll(toRemove);
    final stats = _preferences.stats;
    final updatedStats = stats.copyWith(
      processed: (stats.processed - decrementCount).clamp(0, stats.processed),
      skipped: (stats.skipped - decrementCount).clamp(0, stats.skipped),
    );
    await _preferences.batchUpdate(() async {
      await _preferences.setProcessedIds(processed);
      await _preferences.setStats(updatedStats);
    });
  }

  @override
  void dispose() {
    _preferences.removeListener(_onPreferencesChanged);
    super.dispose();
  }
}
