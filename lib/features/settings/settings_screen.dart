import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/common/context_extensions.dart';
import '../../core/l10n/app_language.dart';
import '../../core/theme/app_colors.dart';
import '../../core/ui/relive_bounce_tap.dart';
import '../../core/ui/relive_slider.dart';
import '../../core/ui/relive_staggered_reveal.dart';
import '../../core/ui/relive_toggle.dart';
import 'settings_controller.dart';
import 'widgets/settings_chip_option.dart';

/// 应用设置主界面。
class SettingsScreen extends StatefulWidget {
  /// 创建一个设置主界面。
  const SettingsScreen({
    required this.controller,
    super.key,
    required this.onLanguageTap,
    this.onPrivacyTap,
    this.onOpenSourceTap,
  });

  /// 设置模块控制器。
  final SettingsController controller;

  /// 点击语言选择卡片时触发的回调。
  final VoidCallback onLanguageTap;

  /// 预留隐私政策页面跳转回调。
  final VoidCallback? onPrivacyTap;

  /// 预留开源许可页面跳转回调。
  final VoidCallback? onOpenSourceTap;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _isReleasedMessageVisible = false;
  Timer? _releaseResetTimer;

  @override
  void dispose() {
    _releaseResetTimer?.cancel();
    super.dispose();
  }

  void _triggerHaptic(SettingsState state) {
    if (state.isHapticsEnabled) {
      HapticFeedback.mediumImpact();
    }
  }

  Future<void> _showReleaseConfirmDialog(SettingsState state) async {
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: colorScheme.surface,
          titleTextStyle: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
          ),
          contentTextStyle: TextStyle(
            fontSize: 14,
            color: colorScheme.onSurface,
          ),
          title: Text(l10n.settingsReleaseDialogTitle),
          content: Text(l10n.settingsReleaseDialogContent),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(
                l10n.settingsCancel,
                style: const TextStyle(color: AppColors.reliveGray500),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(
                l10n.settingsConfirm,
                style: const TextStyle(
                  color: AppColors.relivePrimary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed == true && mounted) {
      await widget.controller.releaseKeptPhotos();
      if (!mounted) {
        return;
      }
      setState(() => _isReleasedMessageVisible = true);
      _releaseResetTimer?.cancel();
      _releaseResetTimer = Timer(const Duration(seconds: 2), () {
        if (mounted) {
          setState(() => _isReleasedMessageVisible = false);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final state = widget.controller.state;
        if (state.language == AppLanguage.arabic && state.avatarType != 'boy') {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              widget.controller.setAvatarType('boy');
            }
          });
        }

        return Scaffold(
          backgroundColor: colorScheme.surface,
          body: Column(
            children: <Widget>[
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.only(
                    top: 12,
                    left: 16,
                    right: 16,
                    bottom: 16,
                  ),
                  child: Center(
                    child: Text(
                      l10n.settingsTitle,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      ReliveStaggeredReveal(
                        index: 0,
                        child: Text(
                          l10n.settingsLanguage,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      ReliveStaggeredReveal(
                        index: 1,
                        child: ReliveBounceTap(
                          onTap: widget.onLanguageTap,
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              children: <Widget>[
                                Text(
                                  state.language.displayName,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: colorScheme.onSurface,
                                  ),
                                ),
                                const Spacer(),
                                const Icon(
                                  Icons.chevron_right,
                                  color: AppColors.reliveGray500,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      ReliveStaggeredReveal(
                        index: 4,
                        child: _SettingsToggleRow(
                          title: l10n.settingsMuteVideos,
                          value: state.muteVideos,
                          onChanged: (value) {
                            _triggerHaptic(state);
                            widget.controller.setMuteVideos(value);
                          },
                        ),
                      ),
                      const SizedBox(height: 16),
                      ReliveStaggeredReveal(
                        index: 5,
                        child: _SettingsToggleRow(
                          title: l10n.settingsSoundEffects,
                          value: state.isSoundEffectsEnabled,
                          onChanged: (value) {
                            _triggerHaptic(state);
                            widget.controller.setSoundEffectsEnabled(value);
                          },
                        ),
                      ),
                      const SizedBox(height: 16),
                      ReliveStaggeredReveal(
                        index: 6,
                        child: _SettingsToggleRow(
                          title: l10n.settingsHaptics,
                          value: state.isHapticsEnabled,
                          onChanged: (value) {
                            _triggerHaptic(state);
                            widget.controller.setHapticsEnabled(value);
                          },
                        ),
                      ),
                      const SizedBox(height: 16),
                      ReliveStaggeredReveal(
                        index: 6,
                        child: _SettingsToggleRow(
                          title: l10n.settingsDarkTheme,
                          value: state.isDarkThemeEnabled,
                          onChanged: (value) {
                            _triggerHaptic(state);
                            widget.controller.setDarkThemeEnabled(value);
                          },
                        ),
                      ),
                      const SizedBox(height: 32),
                      ReliveStaggeredReveal(
                        index: 7,
                        child: Text(
                          l10n.settingsBatchSize,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      ReliveStaggeredReveal(
                        index: 8,
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            children: <Widget>[
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: <Widget>[
                                  const Text(
                                    '10',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.reliveGray500,
                                    ),
                                  ),
                                  Text(
                                    '${state.batchSize}',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: colorScheme.onSurface,
                                    ),
                                  ),
                                  const Text(
                                    '30',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.reliveGray500,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              ReliveSlider(
                                value: state.batchSize.toDouble(),
                                min: 10,
                                max: 30,
                                steps: 19,
                                onChanged: (value) {
                                  final rounded = value.round().clamp(10, 30);
                                  if (rounded != state.batchSize) {
                                    _triggerHaptic(state);
                                    widget.controller.setBatchSize(rounded);
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 32),
                      ReliveStaggeredReveal(
                        index: 9,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              l10n.settingsBatchFlowMode,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: colorScheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              l10n.settingsBatchFlowDesc,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.reliveGray500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      ReliveStaggeredReveal(
                        index: 10,
                        child: Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: <Widget>[
                            SettingsChipOption(
                              label: l10n.settingsBatchFlowPause,
                              isSelected: !state.autoAdvanceBatch,
                              onTap: () {
                                _triggerHaptic(state);
                                widget.controller.setAutoAdvanceBatch(false);
                              },
                            ),
                            SettingsChipOption(
                              label: l10n.settingsBatchFlowContinuous,
                              isSelected: state.autoAdvanceBatch,
                              onTap: () {
                                _triggerHaptic(state);
                                widget.controller.setAutoAdvanceBatch(true);
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),
                      ReliveStaggeredReveal(
                        index: 9,
                        child: Text(
                          l10n.settingsQueueOrder,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      ReliveStaggeredReveal(
                        index: 10,
                        child: Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: <Widget>[
                            SettingsChipOption(
                              label: l10n.settingsOrderRandom,
                              isSelected: state.queueOrder == 'random',
                              onTap: () {
                                _triggerHaptic(state);
                                widget.controller.setQueueOrder('random');
                              },
                            ),
                            SettingsChipOption(
                              label: l10n.settingsOrderTime,
                              isSelected: state.queueOrder == 'time',
                              onTap: () {
                                _triggerHaptic(state);
                                widget.controller.setQueueOrder('time');
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),
                      if (state.language != AppLanguage.arabic) ...<Widget>[
                        ReliveStaggeredReveal(
                          index: 11,
                          child: Text(
                            l10n.settingsAvatar,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        ReliveStaggeredReveal(
                          index: 12,
                          child: Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: <Widget>[
                              SettingsChipOption(
                                label: l10n.settingsAvatarGirl,
                                isSelected: state.avatarType == 'girl',
                                onTap: () {
                                  _triggerHaptic(state);
                                  widget.controller.setAvatarType('girl');
                                },
                              ),
                              SettingsChipOption(
                                label: l10n.settingsAvatarBoy,
                                isSelected: state.avatarType == 'boy',
                                onTap: () {
                                  _triggerHaptic(state);
                                  widget.controller.setAvatarType('boy');
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 32),
                      ],
                      ReliveStaggeredReveal(
                        index: 13,
                        child: Text(
                          l10n.settingsReleaseKept,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                      ReliveStaggeredReveal(
                        index: 14,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            l10n.settingsReleaseKeptDesc,
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.reliveGray500,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      ReliveStaggeredReveal(
                        index: 15,
                        child: SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: FilledButton(
                            onPressed: () {
                              _triggerHaptic(state);
                              _showReleaseConfirmDialog(state);
                            },
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.relivePrimary,
                              foregroundColor: AppColors.reliveWhite,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: _isReleasedMessageVisible
                                ? Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: <Widget>[
                                      const Icon(
                                        Icons.check,
                                        size: 18,
                                        color: AppColors.reliveWhite,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(l10n.settingsReleased),
                                    ],
                                  )
                                : Text(l10n.settingsReleaseKept),
                          ),
                        ),
                      ),
                      const SizedBox(height: 32),
                      SizedBox(height: 80 + bottomInset),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SettingsToggleRow extends StatelessWidget {
  const _SettingsToggleRow({
    required this.title,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface,
            ),
          ),
        ),
        const SizedBox(width: 12),
        ReliveToggle(
          value: value,
          semanticsLabel: title,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
