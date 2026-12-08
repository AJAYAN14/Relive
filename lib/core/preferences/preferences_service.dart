import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_language.dart';
import '../model/app_stats.dart';
import '../model/compression_resume_state.dart';
import '../model/smart_album_definition.dart';

/// 应用程序偏好与状态持久化服务。
class PreferencesService extends ChangeNotifier {
  /// 使用外部提供的 [SharedPreferences] 实例构造服务，便于测试注入。
  PreferencesService(this._prefs, {this.platformLocale});

  /// 创建并初始化全局偏好持久化服务。
  static Future<PreferencesService> create() async {
    final prefs = await SharedPreferences.getInstance();
    return PreferencesService(
      prefs,
      platformLocale: PlatformDispatcher.instance.locale,
    );
  }

  final SharedPreferences _prefs;

  /// 用于默认语言推断的系统语言环境。
  final Locale? platformLocale;

  static const String _keyStats = 'stats';
  static const String _keyProcessedIds = 'processed_ids';
  static const String _keyPendingTrash = 'pending_trash';
  static const String _keyLikedIds = 'liked_ids';
  static const String _keyMovedIds = 'moved_ids';
  static const String _keyUserCreatedFolders = 'user_created_folders';
  static const String _keyLowQualityResults = 'low_quality_results';
  static const String _keyScannedLowQualityIds = 'scanned_low_quality_ids';
  static const String _keyFolderUsage = 'folder_usage';
  static const String _keyFolderLastUsed = 'folder_last_used';
  static const String _keyLikesFolderSelectionCounts =
      'likes_folder_selection_counts';
  static const String _keySmartAlbums = 'smart_albums';
  static const String _keyDanmakuEnabled = 'danmaku_enabled';
  static const String _keyVideoCompressBitrateKey = 'video_compress_bitrate_key';
  static const String _keyImageCompressThresholdMb =
      'image_compress_threshold_mb';
  static const String _keyImageCompressQualityKey = 'image_compress_quality_key';
  static const String _keyImageCompressResume = 'image_compress_resume';
  static const String _keyVideoCompressResume = 'video_compress_resume';
  static const String _keyOnboardingCompleted = 'onboarding_completed';
  static const String _keyLanguageCode = 'language_code';
  static const String _keyMuteVideos = 'mute_videos';
  static const String _keySoundEffectsEnabled = 'sound_effects_enabled';
  static const String _keyHapticsEnabled = 'haptics_enabled';
  static const String _keyDarkThemeEnabled = 'dark_theme_enabled';
  static const String _keyAvatarType = 'avatar_type';
  static const String _keyBatchSize = 'batch_size';
  static const String _keyAutoAdvanceBatch = 'auto_advance_batch';
  static const String _keyQueueOrder = 'queue_order';
  static const String _keyFilterFolder = 'filter_folder';
  static const String _keyFilterType = 'filter_type';
  static const String _keyFilterMonth = 'filter_month';
  static const String _keyComments = 'comments';

  AppStats? _stats;
  Set<int>? _processedIds;
  Set<int>? _pendingTrashIds;
  Set<int>? _likedIds;
  Set<int>? _movedIds;
  Set<String>? _userCreatedFolders;
  Map<int, String>? _lowQualityResults;
  Set<int>? _scannedLowQualityIds;
  Map<String, int>? _folderUsage;
  Map<String, int>? _folderLastUsed;
  Map<String, int>? _likesFolderSelectionCounts;
  List<SmartAlbumDefinition>? _smartAlbums;
  CompressionResumeState? _imageCompressResume;
  CompressionResumeState? _videoCompressResume;
  AppLanguage? _language;
  Map<int, List<String>>? _comments;
  int _batchDepth = 0;
  bool _hasPendingNotification = false;

  /// 将多项持久化写入合并为单次监听通知，避免联动模块高频重复重算。
  Future<void> batchUpdate(Future<void> Function() action) async {
    _batchDepth++;
    try {
      await action();
    } finally {
      _batchDepth--;
      if (_batchDepth == 0 && _hasPendingNotification) {
        _hasPendingNotification = false;
        notifyListeners();
      }
    }
  }

  void _notifyChange() {
    if (_batchDepth > 0) {
      _hasPendingNotification = true;
      return;
    }
    notifyListeners();
  }

  /// 整理统计信息。
  AppStats get stats {
    return _stats ??= _decodeObject<AppStats>(
      _keyStats,
      const AppStats(),
      (raw) => AppStats.fromJson(raw as Map<String, dynamic>),
    );
  }

  /// 更新整理统计信息。
  Future<void> setStats(AppStats value) async {
    _stats = value;
    await _prefs.setString(_keyStats, jsonEncode(value.toJson()));
    _notifyChange();
  }

  /// 清除统计内存缓存以强制从磁盘重新读取。
  void reloadStats() {
    _stats = null;
  }

  /// 已处理媒体标识符集合。
  Set<int> get processedIds {
    return _processedIds ??= _decodeIntSet(_keyProcessedIds);
  }

  /// 保存已处理媒体标识符集合。
  Future<void> setProcessedIds(Set<int> value) async {
    if (setEquals(processedIds, value)) {
      return;
    }
    _processedIds = Set<int>.of(value);
    await _prefs.setString(_keyProcessedIds, jsonEncode(value.toList()));
    _notifyChange();
  }

  /// 待确认回收站删除的媒体标识符集合。
  Set<int> get pendingTrashIds {
    return _pendingTrashIds ??= _decodeIntSet(_keyPendingTrash);
  }

  /// 保存待确认回收站删除的媒体标识符集合。
  Future<void> setPendingTrashIds(Set<int> value) async {
    if (setEquals(pendingTrashIds, value)) {
      return;
    }
    _pendingTrashIds = Set<int>.of(value);
    await _prefs.setString(_keyPendingTrash, jsonEncode(value.toList()));
    _notifyChange();
  }

  /// 已收藏喜欢的媒体标识符集合。
  Set<int> get likedIds {
    return _likedIds ??= _decodeIntSet(_keyLikedIds);
  }

  /// 保存已收藏喜欢的媒体标识符集合。
  Future<void> setLikedIds(Set<int> value) async {
    if (setEquals(likedIds, value)) {
      return;
    }
    _likedIds = Set<int>.of(value);
    await _prefs.setString(_keyLikedIds, jsonEncode(value.toList()));
    _notifyChange();
  }

  /// 已移动归档的媒体标识符集合。
  Set<int> get movedIds {
    return _movedIds ??= _decodeIntSet(_keyMovedIds);
  }

  /// 保存已移动归档的媒体标识符集合。
  Future<void> setMovedIds(Set<int> value) async {
    if (setEquals(movedIds, value)) {
      return;
    }
    _movedIds = Set<int>.of(value);
    await _prefs.setString(_keyMovedIds, jsonEncode(value.toList()));
    _notifyChange();
  }

  /// 用户新建的自定义目录名称集合。
  Set<String> get userCreatedFolders {
    return _userCreatedFolders ??= _decodeStringSet(_keyUserCreatedFolders);
  }

  /// 保存用户新建的自定义目录名称集合。
  Future<void> setUserCreatedFolders(Set<String> value) async {
    if (setEquals(userCreatedFolders, value)) {
      return;
    }
    _userCreatedFolders = Set<String>.of(value);
    await _prefs.setString(_keyUserCreatedFolders, jsonEncode(value.toList()));
    _notifyChange();
  }

  /// 低质图像分析结果映射表（媒体标识 -> 判定原因）。
  Map<int, String> get lowQualityResults {
    return _lowQualityResults ??= _decodeIntKeyMap<String>(
      _keyLowQualityResults,
      (v) => v as String,
    );
  }

  /// 保存低质图像分析结果映射表。
  Future<void> setLowQualityResults(Map<int, String> value) async {
    _lowQualityResults = Map<int, String>.of(value);
    await _prefs.setString(
      _keyLowQualityResults,
      jsonEncode(
        value.map((key, val) => MapEntry<String, dynamic>(key.toString(), val)),
      ),
    );
  }

  /// 已完成低质扫描的媒体标识符集合。
  Set<int> get scannedLowQualityIds {
    return _scannedLowQualityIds ??= _decodeIntSet(_keyScannedLowQualityIds);
  }

  /// 保存已完成低质扫描的媒体标识符集合。
  Future<void> setScannedLowQualityIds(Set<int> value) async {
    _scannedLowQualityIds = Set<int>.of(value);
    await _prefs.setString(_keyScannedLowQualityIds, jsonEncode(value.toList()));
  }

  /// 目录使用频次统计。
  Map<String, int> get folderUsage {
    return _folderUsage ??= _decodeStringIntMap(_keyFolderUsage);
  }

  /// 保存目录使用频次统计。
  Future<void> setFolderUsage(Map<String, int> value) async {
    _folderUsage = Map<String, int>.of(value);
    await _prefs.setString(_keyFolderUsage, jsonEncode(value));
  }

  /// 目录最近使用时间戳映射表。
  Map<String, int> get folderLastUsed {
    return _folderLastUsed ??= _decodeStringIntMap(_keyFolderLastUsed);
  }

  /// 保存目录最近使用时间戳映射表。
  Future<void> setFolderLastUsed(Map<String, int> value) async {
    _folderLastUsed = Map<String, int>.of(value);
    await _prefs.setString(_keyFolderLastUsed, jsonEncode(value));
  }

  /// 喜欢页面目录选择计数。
  Map<String, int> get likesFolderSelectionCounts {
    return _likesFolderSelectionCounts ??=
        _decodeStringIntMap(_keyLikesFolderSelectionCounts);
  }

  /// 保存喜欢页面目录选择计数。
  Future<void> setLikesFolderSelectionCounts(Map<String, int> value) async {
    _likesFolderSelectionCounts = Map<String, int>.of(value);
    await _prefs.setString(_keyLikesFolderSelectionCounts, jsonEncode(value));
  }

  /// 自定义智能相册列表。
  List<SmartAlbumDefinition> get smartAlbums {
    return _smartAlbums ??= _decodeObject<List<SmartAlbumDefinition>>(
      _keySmartAlbums,
      <SmartAlbumDefinition>[],
      (raw) => (raw as List<dynamic>)
          .map((e) => SmartAlbumDefinition.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  /// 保存自定义智能相册列表。
  Future<void> setSmartAlbums(List<SmartAlbumDefinition> value) async {
    _smartAlbums = List<SmartAlbumDefinition>.of(value);
    await _prefs.setString(
      _keySmartAlbums,
      jsonEncode(value.map((e) => e.toJson()).toList()),
    );
  }

  /// 是否开启随记弹幕展示。
  bool get isDanmakuEnabled => _prefs.getBool(_keyDanmakuEnabled) ?? false;

  /// 设置弹幕展示开关。
  Future<void> setDanmakuEnabled(bool value) async {
    if (isDanmakuEnabled == value) {
      return;
    }
    await _prefs.setBool(_keyDanmakuEnabled, value);
    _notifyChange();
  }

  /// 视频压缩码率预设键。
  String get videoCompressBitrateKey =>
      _prefs.getString(_keyVideoCompressBitrateKey) ?? 'balanced';

  /// 设置视频压缩码率预设键。
  Future<void> setVideoCompressBitrateKey(String value) async {
    await _prefs.setString(_keyVideoCompressBitrateKey, value);
  }

  /// 图片压缩触发体积阈值（MB）。
  int get imageCompressThresholdMb =>
      _prefs.getInt(_keyImageCompressThresholdMb) ?? 3;

  /// 设置图片压缩触发体积阈值（MB）。
  Future<void> setImageCompressThresholdMb(int value) async {
    await _prefs.setInt(_keyImageCompressThresholdMb, value);
  }

  /// 图片压缩画质预设键。
  String get imageCompressQualityKey =>
      _prefs.getString(_keyImageCompressQualityKey) ?? 'balanced';

  /// 设置图片压缩画质预设键。
  Future<void> setImageCompressQualityKey(String value) async {
    await _prefs.setString(_keyImageCompressQualityKey, value);
  }

  /// 图片压缩续传状态。
  CompressionResumeState get imageCompressResume {
    return _imageCompressResume ??= _decodeObject<CompressionResumeState>(
      _keyImageCompressResume,
      const CompressionResumeState(),
      (raw) => CompressionResumeState.fromJson(raw as Map<String, dynamic>),
    );
  }

  /// 保存图片压缩续传状态。
  Future<void> setImageCompressResume(CompressionResumeState value) async {
    _imageCompressResume = value;
    await _prefs.setString(
      _keyImageCompressResume,
      jsonEncode(value.toJson()),
    );
  }

  /// 视频压缩续传状态。
  CompressionResumeState get videoCompressResume {
    return _videoCompressResume ??= _decodeObject<CompressionResumeState>(
      _keyVideoCompressResume,
      const CompressionResumeState(),
      (raw) => CompressionResumeState.fromJson(raw as Map<String, dynamic>),
    );
  }

  /// 保存视频压缩续传状态。
  Future<void> setVideoCompressResume(CompressionResumeState value) async {
    _videoCompressResume = value;
    await _prefs.setString(
      _keyVideoCompressResume,
      jsonEncode(value.toJson()),
    );
  }

  /// 是否已完成首次启动引导。
  bool get isOnboardingCompleted =>
      _prefs.getBool(_keyOnboardingCompleted) ?? false;

  /// 设置首次启动引导完成状态。
  Future<void> setOnboardingCompleted(bool value) async {
    await _prefs.setBool(_keyOnboardingCompleted, value);
  }

  /// 当前应用显示语言。
  AppLanguage get language {
    if (_language != null) {
      return _language!;
    }
    final storedCode = _prefs.getString(_keyLanguageCode);
    if (storedCode != null && storedCode.isNotEmpty) {
      return _language = AppLanguage.fromCode(storedCode);
    }
    final locale = platformLocale ?? PlatformDispatcher.instance.locale;
    return _language = AppLanguage.fromPlatformLocale(locale);
  }

  /// 设置应用显示语言并通知全局界面刷新。
  Future<void> setLanguage(AppLanguage value) async {
    _language = value;
    await _prefs.setString(_keyLanguageCode, value.code);
    _notifyChange();
  }

  /// 是否默认静音播放视频。
  bool get muteVideos => _prefs.getBool(_keyMuteVideos) ?? true;

  /// 设置默认静音播放视频。
  Future<void> setMuteVideos(bool value) async {
    if (muteVideos == value) {
      return;
    }
    await _prefs.setBool(_keyMuteVideos, value);
    _notifyChange();
  }

  /// 是否启用交互音效。
  bool get isSoundEffectsEnabled =>
      _prefs.getBool(_keySoundEffectsEnabled) ?? true;

  /// 设置交互音效开关。
  Future<void> setSoundEffectsEnabled(bool value) async {
    if (isSoundEffectsEnabled == value) {
      return;
    }
    await _prefs.setBool(_keySoundEffectsEnabled, value);
    _notifyChange();
  }

  /// 是否启用触觉反馈。
  bool get isHapticsEnabled => _prefs.getBool(_keyHapticsEnabled) ?? true;

  /// 设置触觉反馈开关。
  Future<void> setHapticsEnabled(bool value) async {
    if (isHapticsEnabled == value) {
      return;
    }
    await _prefs.setBool(_keyHapticsEnabled, value);
    _notifyChange();
  }

  /// 是否启用深色主题。
  bool get isDarkThemeEnabled => _prefs.getBool(_keyDarkThemeEnabled) ?? false;

  /// 设置深色主题开关并通知全局界面刷新。
  Future<void> setDarkThemeEnabled(bool value) async {
    await _prefs.setBool(_keyDarkThemeEnabled, value);
    _notifyChange();
  }

  /// 助手头像风格标识（"girl" 或 "boy"）。
  String get avatarType => _prefs.getString(_keyAvatarType) ?? 'girl';

  /// 设置助手头像风格标识。
  Future<void> setAvatarType(String value) async {
    if (avatarType == value) {
      return;
    }
    await _prefs.setString(_keyAvatarType, value);
    _notifyChange();
  }

  /// 每次加载整理批次大小。
  int get batchSize => _prefs.getInt(_keyBatchSize) ?? 16;

  /// 设置整理批次大小。
  Future<void> setBatchSize(int value) async {
    if (batchSize == value) {
      return;
    }
    await _prefs.setInt(_keyBatchSize, value);
    _notifyChange();
  }

  /// 批次完成后是否自动连续加载下一批。
  bool get autoAdvanceBatch => _prefs.getBool(_keyAutoAdvanceBatch) ?? false;

  /// 设置批次自动连续模式。
  Future<void> setAutoAdvanceBatch(bool value) async {
    if (autoAdvanceBatch == value) {
      return;
    }
    await _prefs.setBool(_keyAutoAdvanceBatch, value);
    _notifyChange();
  }

  /// 整理队列排序方式（"random" 或 "time"）。
  String get queueOrder => _prefs.getString(_keyQueueOrder) ?? 'random';

  /// 设置整理队列排序方式。
  Future<void> setQueueOrder(String value) async {
    if (queueOrder == value) {
      return;
    }
    await _prefs.setString(_keyQueueOrder, value);
    _notifyChange();
  }

  /// 当前文件夹筛选条件。
  String get filterFolder => _prefs.getString(_keyFilterFolder) ?? 'All';

  /// 设置文件夹筛选条件。
  Future<void> setFilterFolder(String value) async {
    if (filterFolder == value) {
      return;
    }
    await _prefs.setString(_keyFilterFolder, value);
    _notifyChange();
  }

  /// 当前媒体类型筛选条件。
  String get filterType => _prefs.getString(_keyFilterType) ?? 'All';

  /// 设置媒体类型筛选条件。
  Future<void> setFilterType(String value) async {
    if (filterType == value) {
      return;
    }
    await _prefs.setString(_keyFilterType, value);
    _notifyChange();
  }

  /// 当前月份筛选条件。
  String get filterMonth => _prefs.getString(_keyFilterMonth) ?? 'All';

  /// 设置月份筛选条件。
  Future<void> setFilterMonth(String value) async {
    if (filterMonth == value) {
      return;
    }
    await _prefs.setString(_keyFilterMonth, value);
    _notifyChange();
  }

  /// 各媒体对应的随记与评论列表。
  Map<int, List<String>> get comments {
    return _comments ??= _decodeIntKeyMap<List<String>>(
      _keyComments,
      (v) => (v as List<dynamic>).map((e) => e as String).toList(),
    );
  }

  /// 保存媒体随记与评论列表。
  Future<void> setComments(Map<int, List<String>> value) async {
    _comments = value.map(
      (key, list) => MapEntry<int, List<String>>(key, List<String>.of(list)),
    );
    await _prefs.setString(
      _keyComments,
      jsonEncode(
        value.map((key, list) => MapEntry<String, dynamic>(key.toString(), list)),
      ),
    );
    _notifyChange();
  }

  Set<int> _decodeIntSet(String key) {
    final raw = _prefs.getString(key);
    if (raw == null || raw.trim().isEmpty) {
      return <int>{};
    }
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded.map((e) => (e as num).toInt()).toSet();
    } on Object catch (error, stackTrace) {
      developer.log(
        '反序列化整型集合失败: $key',
        name: 'PreferencesService',
        error: error,
        stackTrace: stackTrace,
      );
      return <int>{};
    }
  }

  Set<String> _decodeStringSet(String key) {
    final raw = _prefs.getString(key);
    if (raw == null || raw.trim().isEmpty) {
      return <String>{};
    }
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded.map((e) => e as String).toSet();
    } on Object catch (error, stackTrace) {
      developer.log(
        '反序列化字符串集合失败: $key',
        name: 'PreferencesService',
        error: error,
        stackTrace: stackTrace,
      );
      return <String>{};
    }
  }

  Map<String, int> _decodeStringIntMap(String key) {
    final raw = _prefs.getString(key);
    if (raw == null || raw.trim().isEmpty) {
      return <String, int>{};
    }
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((k, v) => MapEntry<String, int>(k, (v as num).toInt()));
    } on Object catch (error, stackTrace) {
      developer.log(
        '反序列化计数映射失败: $key',
        name: 'PreferencesService',
        error: error,
        stackTrace: stackTrace,
      );
      return <String, int>{};
    }
  }

  Map<int, V> _decodeIntKeyMap<V>(
    String key,
    V Function(dynamic rawValue) mapper,
  ) {
    final raw = _prefs.getString(key);
    if (raw == null || raw.trim().isEmpty) {
      return <int, V>{};
    }
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final result = <int, V>{};
      for (final entry in decoded.entries) {
        final parsedKey = int.tryParse(entry.key);
        if (parsedKey != null) {
          result[parsedKey] = mapper(entry.value);
        }
      }
      return result;
    } on Object catch (error, stackTrace) {
      developer.log(
        '反序列化整型键映射失败: $key',
        name: 'PreferencesService',
        error: error,
        stackTrace: stackTrace,
      );
      return <int, V>{};
    }
  }

  T _decodeObject<T>(
    String key,
    T fallback,
    T Function(dynamic raw) mapper,
  ) {
    final raw = _prefs.getString(key);
    if (raw == null || raw.trim().isEmpty) {
      return fallback;
    }
    try {
      return mapper(jsonDecode(raw));
    } on Object catch (error, stackTrace) {
      developer.log(
        '反序列化对象失败: $key',
        name: 'PreferencesService',
        error: error,
        stackTrace: stackTrace,
      );
      return fallback;
    }
  }
}
