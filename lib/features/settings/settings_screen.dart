import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/common/context_extensions.dart';
import '../../core/l10n/app_language.dart';
import '../../core/theme/app_design_tokens.dart';
import '../../core/theme/app_typography.dart';
import '../../core/ui/relive_bounce_tap.dart';
import '../../core/ui/relive_button.dart';
import '../../core/ui/relive_responsive_scaffold.dart';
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

  /// 隐私政策页面跳转回调。
  final VoidCallback? onPrivacyTap;

  /// 开源许可页面跳转回调。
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
    final semantic = context.semanticColors;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(l10n.settingsReleaseDialogTitle),
          content: Text(l10n.settingsReleaseDialogContent),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(
                l10n.settingsCancel,
                style: TextStyle(color: semantic.textSecondary),
              ),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: semantic.accent,
                foregroundColor: semantic.onAccent,
              ),
              child: Text(l10n.settingsConfirm),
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
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final bottomClearance = ReliveLayoutMetrics.bottomNavClearance(context);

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

        var revealIndex = 0;

        return Scaffold(
          backgroundColor: semantic.canvas,
          body: Column(
            children: <Widget>[
              RelivePageHeader(title: l10n.settingsTitle),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.only(
                    top: AppSpacing.xs,
                    bottom: bottomClearance,
                  ),
                  child: ReliveResponsiveContainer(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        ReliveStaggeredReveal(
                          index: revealIndex++,
                          child: _SectionCard(
                            child: Column(
                              children: <Widget>[
                                ReliveBounceTap(
                                  semanticsButton: true,
                                  semanticsLabel:
                                      '${l10n.settingsLanguage}: ${state.language.displayName}',
                                  focusBorderRadius: AppRadius.smAll,
                                  onTap: widget.onLanguageTap,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.md,
                                      vertical: AppSpacing.md,
                                    ),
                                    child: Row(
                                      children: <Widget>[
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: <Widget>[
                                              Text(
                                                l10n.settingsLanguage,
                                                style: textTheme.titleMedium
                                                    ?.copyWith(
                                                  color: semantic.textPrimary,
                                                ),
                                              ),
                                              const SizedBox(
                                                height: AppSpacing.xxs,
                                              ),
                                              Text(
                                                state.language.displayName,
                                                style: textTheme.bodyMedium
                                                    ?.copyWith(
                                                  color: semantic.accent,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: AppSpacing.sm),
                                        Icon(
                                          Icons.chevron_right,
                                          color: semantic.textSecondary,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const Divider(height: 1),
                                _SettingsToggleRow(
                                  title: l10n.settingsMuteVideos,
                                  value: state.muteVideos,
                                  onChanged: (value) {
                                    _triggerHaptic(state);
                                    widget.controller.setMuteVideos(value);
                                  },
                                ),
                                const Divider(height: 1),
                                _SettingsToggleRow(
                                  title: l10n.settingsSoundEffects,
                                  value: state.isSoundEffectsEnabled,
                                  onChanged: (value) {
                                    _triggerHaptic(state);
                                    widget.controller
                                        .setSoundEffectsEnabled(value);
                                  },
                                ),
                                const Divider(height: 1),
                                _SettingsToggleRow(
                                  title: l10n.settingsHaptics,
                                  value: state.isHapticsEnabled,
                                  onChanged: (value) {
                                    _triggerHaptic(state);
                                    widget.controller.setHapticsEnabled(value);
                                  },
                                ),
                                const Divider(height: 1),
                                _SettingsToggleRow(
                                  title: l10n.settingsDarkTheme,
                                  value: state.isDarkThemeEnabled,
                                  onChanged: (value) {
                                    _triggerHaptic(state);
                                    widget.controller
                                        .setDarkThemeEnabled(value);
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        ReliveStaggeredReveal(
                          index: revealIndex++,
                          child: _SectionTitle(title: l10n.settingsBatchSize),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        ReliveStaggeredReveal(
                          index: revealIndex++,
                          child: _SectionCard(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            child: Column(
                              children: <Widget>[
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.md,
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: <Widget>[
                                      Text(
                                        '10',
                                        style: AppTypography.tabular(
                                          textTheme.labelMedium?.copyWith(
                                            color: semantic.textSecondary,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        '${state.batchSize}',
                                        style: AppTypography.tabular(
                                          textTheme.titleMedium?.copyWith(
                                            color: semantic.accent,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        '30',
                                        style: AppTypography.tabular(
                                          textTheme.labelMedium?.copyWith(
                                            color: semantic.textSecondary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xxs),
                                ReliveSlider(
                                  value: state.batchSize.toDouble(),
                                  min: 10,
                                  max: 30,
                                  steps: 19,
                                  semanticsLabel: l10n.settingsBatchSize,
                                  semanticFormatterCallback: (v) =>
                                      v.round().toString(),
                                  onChanged: (value) {
                                    final rounded =
                                        value.round().clamp(10, 30);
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
                        const SizedBox(height: AppSpacing.xl),
                        ReliveStaggeredReveal(
                          index: revealIndex++,
                          child: _SectionTitle(
                            title: l10n.settingsBatchFlowMode,
                            subtitle: l10n.settingsBatchFlowDesc,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        ReliveStaggeredReveal(
                          index: revealIndex++,
                          child: Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.sm,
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
                        const SizedBox(height: AppSpacing.xl),
                        ReliveStaggeredReveal(
                          index: revealIndex++,
                          child: _SectionTitle(title: l10n.settingsQueueOrder),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        ReliveStaggeredReveal(
                          index: revealIndex++,
                          child: Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.sm,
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
                        if (state.language != AppLanguage.arabic) ...<Widget>[
                          const SizedBox(height: AppSpacing.xl),
                          ReliveStaggeredReveal(
                            index: revealIndex++,
                            child: _SectionTitle(title: l10n.settingsAvatar),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          ReliveStaggeredReveal(
                            index: revealIndex++,
                            child: Wrap(
                              spacing: AppSpacing.sm,
                              runSpacing: AppSpacing.sm,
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
                        ],
                        const SizedBox(height: AppSpacing.xl),
                        ReliveStaggeredReveal(
                          index: revealIndex++,
                          child: _SectionCard(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  l10n.settingsReleaseKept,
                                  style: textTheme.titleMedium?.copyWith(
                                    color: semantic.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xxs),
                                Text(
                                  l10n.settingsReleaseKeptDesc,
                                  style: textTheme.bodySmall?.copyWith(
                                    color: semantic.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.md),
                                ReliveButton(
                                  isPrimary: true,
                                  expandWidth: true,
                                  onTap: () {
                                    _triggerHaptic(state);
                                    _showReleaseConfirmDialog(state);
                                  },
                                  child: _isReleasedMessageVisible
                                      ? Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: <Widget>[
                                            const Icon(Icons.check, size: 18),
                                            const SizedBox(
                                              width: AppSpacing.xs,
                                            ),
                                            Flexible(
                                              child: Text(l10n.settingsReleased),
                                            ),
                                          ],
                                        )
                                      : Text(l10n.settingsReleaseKept),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (widget.onPrivacyTap != null ||
                            widget.onOpenSourceTap != null) ...<Widget>[
                          const SizedBox(height: AppSpacing.xl),
                          ReliveStaggeredReveal(
                            index: revealIndex++,
                            child: _SectionCard(
                              child: Column(
                                children: <Widget>[
                                  if (widget.onPrivacyTap != null)
                                    _SettingsLinkRow(
                                      icon: Icons.privacy_tip_outlined,
                                      title: l10n.settingsPrivacyPolicy,
                                      onTap: widget.onPrivacyTap!,
                                    ),
                                  if (widget.onPrivacyTap != null &&
                                      widget.onOpenSourceTap != null)
                                    const Divider(height: 1),
                                  if (widget.onOpenSourceTap != null)
                                    _SettingsLinkRow(
                                      icon: Icons.article_outlined,
                                      title: l10n.settingsOpenSourceLicenses,
                                      onTap: widget.onOpenSourceTap!,
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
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

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.title,
    this.subtitle,
  });

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          title,
          style: textTheme.titleMedium?.copyWith(color: semantic.textPrimary),
        ),
        if (subtitle != null) ...<Widget>[
          const SizedBox(height: AppSpacing.xxs),
          Text(
            subtitle!,
            style: textTheme.bodySmall?.copyWith(color: semantic.textSecondary),
          ),
        ],
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.child,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: semantic.surface,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: semantic.borderSubtle, width: 1),
      ),
      child: child,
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
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    return MergeSemantics(
      child: InkWell(
        onTap: () => onChanged(!value),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  title,
                  style: textTheme.bodyLarge?.copyWith(
                    color: semantic.textPrimary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              ReliveToggle(
                value: value,
                semanticsLabel: title,
                onChanged: onChanged,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsLinkRow extends StatelessWidget {
  const _SettingsLinkRow({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    return ReliveBounceTap(
      semanticsButton: true,
      semanticsLabel: title,
      focusBorderRadius: AppRadius.smAll,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: <Widget>[
            Icon(icon, size: 20, color: semantic.textSecondary),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                title,
                style: textTheme.bodyLarge?.copyWith(
                  color: semantic.textPrimary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Icon(Icons.chevron_right, color: semantic.textSecondary),
          ],
        ),
      ),
    );
  }
}
