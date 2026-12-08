import 'dart:developer' as developer;

import 'package:flutter/services.dart';

import '../model/relive_result.dart';
import 'platform_channels.dart';

/// 双端媒体权限快照状态。
class PermissionSnapshot {
  /// 创建权限状态快照。
  const PermissionSnapshot({
    this.hasFullAccess = false,
    this.hasLimitedAccess = false,
    this.hasManageStorage = false,
  });

  /// 从平台通道映射反序列化权限快照。
  factory PermissionSnapshot.fromMap(Map<Object?, Object?> map) {
    return PermissionSnapshot(
      hasFullAccess: (map['hasFullAccess'] as bool?) ?? false,
      hasLimitedAccess: (map['hasLimitedAccess'] as bool?) ?? false,
      hasManageStorage: (map['hasManageStorage'] as bool?) ?? false,
    );
  }

  /// 是否拥有完整相册读取权限。
  final bool hasFullAccess;

  /// 是否拥有部分选定照片访问权限。
  final bool hasLimitedAccess;

  /// 是否拥有全部文件管理权限（主要用于 Android 静默批量文件操作）。
  final bool hasManageStorage;

  /// 是否可正常读取媒体库。
  bool get canReadMedia => hasFullAccess || hasLimitedAccess;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is PermissionSnapshot &&
            runtimeType == other.runtimeType &&
            hasFullAccess == other.hasFullAccess &&
            hasLimitedAccess == other.hasLimitedAccess &&
            hasManageStorage == other.hasManageStorage;
  }

  @override
  int get hashCode =>
      Object.hash(hasFullAccess, hasLimitedAccess, hasManageStorage);
}

/// 跨平台媒体权限服务契约。
abstract interface class PermissionsPlatformService {
  /// 检查当前权限状态。
  Future<ReliveResult<PermissionSnapshot>> checkPermissions();

  /// 请求相册媒体读取权限。
  Future<ReliveResult<PermissionSnapshot>> requestMediaPermissions();

  /// 请求全部文件管理权限（Android 跳转系统设置页，iOS 默认直接返回成功）。
  Future<ReliveResult<bool>> requestManageStorage();

  /// 在受限访问状态下调起系统部分照片选择器（iOS 专用）。
  Future<ReliveResult<void>> presentLimitedLibraryPicker();

  /// 调用系统默认浏览器打开外部链接。
  Future<ReliveResult<bool>> openUrl(String url);
}

/// 基于 [MethodChannel] 的权限服务默认实现。
class MethodChannelPermissionsService implements PermissionsPlatformService {
  /// 创建权限平台服务实例。
  MethodChannelPermissionsService({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel(PlatformChannels.permissions);

  final MethodChannel _channel;

  @override
  Future<ReliveResult<PermissionSnapshot>> checkPermissions() async {
    try {
      final raw = await _channel.invokeMapMethod<Object?, Object?>(
        'checkPermissions',
      );
      if (raw == null) {
        return const ReliveSuccess<PermissionSnapshot>(PermissionSnapshot());
      }
      return ReliveSuccess<PermissionSnapshot>(PermissionSnapshot.fromMap(raw));
    } on PlatformException catch (error, stackTrace) {
      developer.log(
        '检查权限失败',
        name: 'PermissionsChannel',
        error: error,
        stackTrace: stackTrace,
      );
      return ReliveFailure<PermissionSnapshot>(
        ReliveException(
          code: error.code,
          message: error.message ?? '检查权限失败',
          cause: error,
        ),
      );
    } on MissingPluginException catch (error, stackTrace) {
      developer.log(
        '权限平台通道未注册',
        name: 'PermissionsChannel',
        error: error,
        stackTrace: stackTrace,
      );
      return ReliveFailure<PermissionSnapshot>(
        ReliveException(
          code: 'missing_plugin',
          message: '权限通道未在当前平台注册',
          cause: error,
        ),
      );
    }
  }

  @override
  Future<ReliveResult<PermissionSnapshot>> requestMediaPermissions() async {
    try {
      final raw = await _channel.invokeMapMethod<Object?, Object?>(
        'requestMediaPermissions',
      );
      if (raw == null) {
        return const ReliveSuccess<PermissionSnapshot>(PermissionSnapshot());
      }
      return ReliveSuccess<PermissionSnapshot>(PermissionSnapshot.fromMap(raw));
    } on PlatformException catch (error, stackTrace) {
      developer.log(
        '请求媒体权限失败',
        name: 'PermissionsChannel',
        error: error,
        stackTrace: stackTrace,
      );
      return ReliveFailure<PermissionSnapshot>(
        ReliveException(
          code: error.code,
          message: error.message ?? '请求媒体权限失败',
          cause: error,
        ),
      );
    } on MissingPluginException catch (error, stackTrace) {
      developer.log(
        '权限平台通道未注册',
        name: 'PermissionsChannel',
        error: error,
        stackTrace: stackTrace,
      );
      return ReliveFailure<PermissionSnapshot>(
        ReliveException(
          code: 'missing_plugin',
          message: '权限通道未在当前平台注册',
          cause: error,
        ),
      );
    }
  }

  @override
  Future<ReliveResult<bool>> requestManageStorage() async {
    try {
      final granted = await _channel.invokeMethod<bool>('requestManageStorage');
      return ReliveSuccess<bool>(granted ?? false);
    } on PlatformException catch (error, stackTrace) {
      developer.log(
        '请求所有文件管理权限失败',
        name: 'PermissionsChannel',
        error: error,
        stackTrace: stackTrace,
      );
      return ReliveFailure<bool>(
        ReliveException(
          code: error.code,
          message: error.message ?? '请求文件管理权限失败',
          cause: error,
        ),
      );
    } on MissingPluginException catch (error, stackTrace) {
      developer.log(
        '权限平台通道未注册',
        name: 'PermissionsChannel',
        error: error,
        stackTrace: stackTrace,
      );
      return ReliveFailure<bool>(
        ReliveException(
          code: 'missing_plugin',
          message: '权限通道未在当前平台注册',
          cause: error,
        ),
      );
    }
  }

  @override
  Future<ReliveResult<void>> presentLimitedLibraryPicker() async {
    try {
      await _channel.invokeMethod<void>('presentLimitedLibraryPicker');
      return const ReliveSuccess<void>(null);
    } on PlatformException catch (error, stackTrace) {
      developer.log(
        '打开部分照片选择器失败',
        name: 'PermissionsChannel',
        error: error,
        stackTrace: stackTrace,
      );
      return ReliveFailure<void>(
        ReliveException(
          code: error.code,
          message: error.message ?? '打开部分照片选择器失败',
          cause: error,
        ),
      );
    } on MissingPluginException catch (error, stackTrace) {
      developer.log(
        '权限平台通道未注册',
        name: 'PermissionsChannel',
        error: error,
        stackTrace: stackTrace,
      );
      return ReliveFailure<void>(
        ReliveException(
          code: 'missing_plugin',
          message: '权限通道未在当前平台注册',
          cause: error,
        ),
      );
    }
  }

  @override
  Future<ReliveResult<bool>> openUrl(String url) async {
    try {
      final launched = await _channel.invokeMethod<bool>(
        'openUrl',
        <String, Object?>{'url': url},
      );
      return ReliveSuccess<bool>(launched ?? false);
    } on PlatformException catch (error, stackTrace) {
      developer.log(
        '打开外部链接失败',
        name: 'PermissionsChannel',
        error: error,
        stackTrace: stackTrace,
      );
      return ReliveFailure<bool>(
        ReliveException(
          code: error.code,
          message: error.message ?? '打开外部链接失败',
          cause: error,
        ),
      );
    } on MissingPluginException catch (error, stackTrace) {
      developer.log(
        '权限平台通道未注册',
        name: 'PermissionsChannel',
        error: error,
        stackTrace: stackTrace,
      );
      return ReliveFailure<bool>(
        ReliveException(
          code: 'missing_plugin',
          message: '权限通道未在当前平台注册',
          cause: error,
        ),
      );
    }
  }
}
