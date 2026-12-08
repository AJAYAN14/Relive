import 'dart:developer' as developer;

import 'package:flutter/services.dart';

import '../preferences/preferences_service.dart';
import 'platform_channels.dart';

/// 应用交互音效类型。
enum ReliveSoundEffect {
  /// 划卡整理音效。
  cardSwipe('card_swipe'),

  /// 删入废纸篓音效。
  delete('delete'),

  /// 喜欢或阶段完成音效。
  like('like'),

  /// 整理卡片堆入场音效。
  start('start');

  const ReliveSoundEffect(this.channelKey);

  /// 传递至原生通道的标识键。
  final String channelKey;
}

/// 跨平台轻量音效播放服务契约。
abstract interface class SoundEffectPlatformService {
  /// 播放指定类型的交互音效。
  Future<void> play(ReliveSoundEffect effect);

  /// 释放底层音频池资源。
  Future<void> release();
}

/// 基于 [MethodChannel] 的交互音效平台默认实现。
class MethodChannelSoundEffectService implements SoundEffectPlatformService {
  /// 创建交互音效平台服务实例。
  MethodChannelSoundEffectService({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel(PlatformChannels.soundEffects);

  final MethodChannel _channel;

  @override
  Future<void> play(ReliveSoundEffect effect) async {
    try {
      await _channel.invokeMethod<void>(
        'play',
        <String, Object?>{'effect': effect.channelKey},
      );
    } on PlatformException catch (error, stackTrace) {
      developer.log(
        '播放交互音效失败: ${effect.channelKey}',
        name: 'SoundEffectChannel',
        error: error,
        stackTrace: stackTrace,
      );
    } on MissingPluginException catch (error, stackTrace) {
      developer.log(
        '音效通道未在当前平台注册',
        name: 'SoundEffectChannel',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<void> release() async {
    try {
      await _channel.invokeMethod<void>('release');
    } on PlatformException catch (error, stackTrace) {
      developer.log(
        '释放音效资源失败',
        name: 'SoundEffectChannel',
        error: error,
        stackTrace: stackTrace,
      );
    } on MissingPluginException catch (error, stackTrace) {
      developer.log(
        '音效通道未在当前平台注册',
        name: 'SoundEffectChannel',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}

/// 受用户偏好开关控制的交互音效播放器。
class SoundEffectPlayer {
  /// 创建交互音效播放器。
  const SoundEffectPlayer({
    required this.platformService,
    required this.preferences,
  });

  /// 平台音效服务。
  final SoundEffectPlatformService platformService;

  /// 用户偏好持久化服务。
  final PreferencesService preferences;

  /// 播放划卡音效。
  Future<void> playSwipe() => _playIfEnabled(ReliveSoundEffect.cardSwipe);

  /// 播放删除音效。
  Future<void> playDelete() => _playIfEnabled(ReliveSoundEffect.delete);

  /// 播放喜欢或庆祝音效。
  Future<void> playLike() => _playIfEnabled(ReliveSoundEffect.like);

  /// 播放开场飞入音效。
  Future<void> playStart() => _playIfEnabled(ReliveSoundEffect.start);

  Future<void> _playIfEnabled(ReliveSoundEffect effect) async {
    if (!preferences.isSoundEffectsEnabled) {
      return;
    }
    await platformService.play(effect);
  }
}
