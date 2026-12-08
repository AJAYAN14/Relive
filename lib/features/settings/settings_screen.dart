import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/common/context_extensions.dart';
import '../../core/l10n/app_language.dart';
import '../../core/theme/app_design_tokens.dart';
import '../../core/theme/app_typography.dart';
import '../../core/ui/relive_bounce_tap.dart';
import '../../core/ui/relive_responsive_scaffold.dart';
import '../../core/ui/relive_segmented_control.dart';
import '../../core/ui/relive_slider.dart';
import '../../core/ui/relive_toggle.dart';
import 'settings_controller.dart';

/// 应用设置主界面。
class SettingsScreen extends StatefulWidget {
  /// 创建一个设置主界面。
  const SettingsScreen({
    required this.controller,
    super.key,
    required this.onLanguageTap,
    this.onPrivacyTap,
    this.onOpenSourceTap,
    this.onReplayOnboardingTap,
  });

  /// 设置模块控制器。
  final SettingsController controller;

  /// 点击语言选择卡片时触发的回调。
  final VoidCallback onLanguageTap;

  /// 隐私政策页面跳转回调。
  final VoidCallback? onPrivacyTap;

  /// 开源许可页面跳转回调。
  final VoidCallback? onOpenSourceTap;

  /// 重新查看新手引导回调。
  final VoidCallback? onReplayOnboardingTap;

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
    final bottomClearance = ReliveLayoutMetrics.bottomNavClearance(context);
    final isWide = context.isWideLayout;

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final state = widget.controller.state;
        final showAvatarSelector = state.language != AppLanguage.arabic;

        return Scaffold(
          backgroundColor: semantic.canvas,
          body: SafeArea(
            bottom: false,
            child: SingleChildScrollView(
              padding: EdgeInsets.only(
                top: AppSpacing.md,
                bottom: bottomClearance,
              ),
              child: ReliveResponsiveContainer(
                maxWidth: isWide ? 880 : AppBreakpoints.contentMaxWidth,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _SettingsEditorialHeader(
                      title: l10n.settingsTitle,
                      appName: l10n.appName,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    if (showAvatarSelector) ...<Widget>[
                      _AssistantProfileCard(
                        title: l10n.settingsAvatar,
                        girlLabel: l10n.settingsAvatarGirl,
                        boyLabel: l10n.settingsAvatarBoy,
                        selectedAvatar: state.avatarType,
                        isHapticsEnabled: state.isHapticsEnabled,
                        onSelectAvatar: widget.controller.setAvatarType,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    _QuickBentoRow(
                      languageLabel: l10n.settingsLanguage,
                      languageValue: state.language.displayName,
                      onLanguageTap: widget.onLanguageTap,
                      darkThemeLabel: l10n.settingsDarkTheme,
                      isDarkEnabled: state.isDarkThemeEnabled,
                      onDarkThemeChanged: (value) {
                        _triggerHaptic(state);
                        widget.controller.setDarkThemeEnabled(value);
                      },
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    if (isWide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(
                            child: _buildExperienceAndMaintenanceColumn(
                              context,
                              state,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: _buildWorkspaceColumn(context, state),
                          ),
                        ],
                      )
                    else ...<Widget>[
                      _buildWorkspaceColumn(context, state),
                      const SizedBox(height: AppSpacing.xl),
                      _buildExperienceAndMaintenanceColumn(context, state),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildWorkspaceColumn(BuildContext context, SettingsState state) {
    final l10n = context.l10n;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _GroupHeader(label: l10n.navOrganize),
        const SizedBox(height: AppSpacing.xs),
        _ElevatedSurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.sm,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        _RowLeadingBadge(
                          icon: Icons.layers_outlined,
                          backgroundColor: semantic.accentSoft,
                          iconColor: semantic.onAccentSoft,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            l10n.settingsBatchSize,
                            style: textTheme.titleSmall?.copyWith(
                              color: semantic.textPrimary,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: semantic.accentSoft,
                            borderRadius: const BorderRadius.all(
                              Radius.circular(AppRadius.pill),
                            ),
                          ),
                          child: Text(
                            '${state.batchSize}',
                            style: AppTypography.tabular(
                              textTheme.labelLarge?.copyWith(
                                color: semantic.onAccentSoft,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    ReliveSlider(
                      value: state.batchSize.toDouble(),
                      min: 10,
                      max: 30,
                      steps: 19,
                      semanticsLabel: l10n.settingsBatchSize,
                      semanticFormatterCallback: (v) => v.round().toString(),
                      onChanged: (value) {
                        final rounded = value.round().clamp(10, 30);
                        if (rounded != state.batchSize) {
                          _triggerHaptic(state);
                          widget.controller.setBatchSize(rounded);
                        }
                      },
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          Text(
                            '10',
                            style: AppTypography.tabular(
                              textTheme.labelSmall?.copyWith(
                                color: semantic.textMuted,
                              ),
                            ),
                          ),
                          Text(
                            '30',
                            style: AppTypography.tabular(
                              textTheme.labelSmall?.copyWith(
                                color: semantic.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: semantic.borderSubtle),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      l10n.settingsBatchFlowMode,
                      style: textTheme.titleSmall?.copyWith(
                        color: semantic.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.settingsBatchFlowDesc,
                      style: textTheme.bodySmall?.copyWith(
                        color: semantic.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    ReliveSegmentedControl<bool>(
                      selectedValue: state.autoAdvanceBatch,
                      isHapticsEnabled: state.isHapticsEnabled,
                      outerRadius: 12,
                      padding: const EdgeInsets.all(4),
                      items: <ReliveSegmentItem<bool>>[
                        ReliveSegmentItem<bool>(
                          value: false,
                          label: l10n.settingsBatchFlowPause,
                        ),
                        ReliveSegmentItem<bool>(
                          value: true,
                          label: l10n.settingsBatchFlowContinuous,
                        ),
                      ],
                      onSelected: widget.controller.setAutoAdvanceBatch,
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: semantic.borderSubtle),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      l10n.settingsQueueOrder,
                      style: textTheme.titleSmall?.copyWith(
                        color: semantic.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    ReliveSegmentedControl<String>(
                      selectedValue: state.queueOrder,
                      isHapticsEnabled: state.isHapticsEnabled,
                      outerRadius: 12,
                      padding: const EdgeInsets.all(4),
                      items: <ReliveSegmentItem<String>>[
                        ReliveSegmentItem<String>(
                          value: 'random',
                          label: l10n.settingsOrderRandom,
                        ),
                        ReliveSegmentItem<String>(
                          value: 'time',
                          label: l10n.settingsOrderTime,
                        ),
                      ],
                      onSelected: widget.controller.setQueueOrder,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildExperienceAndMaintenanceColumn(
    BuildContext context,
    SettingsState state,
  ) {
    final l10n = context.l10n;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _GroupHeader(label: l10n.settingsSoundEffects),
            const SizedBox(height: AppSpacing.xs),
            _ElevatedSurfaceCard(
              child: Column(
                children: <Widget>[
                  _SettingsSwitchRow(
                    icon: Icons.volume_off_rounded,
                    badgeColor: semantic.infoSoft,
                    iconColor: semantic.onInfoSoft,
                    title: l10n.settingsMuteVideos,
                    value: state.muteVideos,
                    onChanged: (value) {
                      _triggerHaptic(state);
                      widget.controller.setMuteVideos(value);
                    },
                  ),
                  Divider(height: 1, color: semantic.borderSubtle),
                  _SettingsSwitchRow(
                    icon: Icons.music_note_rounded,
                    badgeColor: semantic.warningSoft,
                    iconColor: semantic.onWarningSoft,
                    title: l10n.settingsSoundEffects,
                    value: state.isSoundEffectsEnabled,
                    onChanged: (value) {
                      _triggerHaptic(state);
                      widget.controller.setSoundEffectsEnabled(value);
                    },
                  ),
                  Divider(height: 1, color: semantic.borderSubtle),
                  _SettingsSwitchRow(
                    icon: Icons.vibration_rounded,
                    badgeColor: semantic.successSoft,
                    iconColor: semantic.onSuccessSoft,
                    title: l10n.settingsHaptics,
                    value: state.isHapticsEnabled,
                    onChanged: (value) {
                      _triggerHaptic(state);
                      widget.controller.setHapticsEnabled(value);
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _GroupHeader(label: l10n.settingsDataGroupTitle),
            const SizedBox(height: AppSpacing.xs),
            _ElevatedSurfaceCard(
              child: Column(
                children: <Widget>[
                  _ReleaseKeptRow(
                    title: l10n.settingsReleaseKept,
                    subtitle: l10n.settingsReleaseKeptDesc,
                    releasedLabel: l10n.settingsReleased,
                    isReleased: _isReleasedMessageVisible,
                    onTap: () {
                      _triggerHaptic(state);
                      _showReleaseConfirmDialog(state);
                    },
                  ),
                  if (widget.onReplayOnboardingTap != null) ...<Widget>[
                    Divider(height: 1, color: semantic.borderSubtle),
                    _SettingsNavRow(
                      icon: Icons.explore_outlined,
                      badgeColor: semantic.accentSoft,
                      iconColor: semantic.onAccentSoft,
                      title: l10n.settingsReplayOnboarding,
                      onTap: widget.onReplayOnboardingTap!,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        if (widget.onPrivacyTap != null ||
            widget.onOpenSourceTap != null) ...<Widget>[
          const SizedBox(height: AppSpacing.xl),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              _GroupHeader(label: l10n.settingsPrivacySec1Title),
              const SizedBox(height: AppSpacing.xs),
              _ElevatedSurfaceCard(
                child: Column(
                  children: <Widget>[
                    if (widget.onPrivacyTap != null)
                      _SettingsNavRow(
                        icon: Icons.privacy_tip_outlined,
                        badgeColor: semantic.infoSoft,
                        iconColor: semantic.onInfoSoft,
                        title: l10n.settingsPrivacyPolicy,
                        onTap: widget.onPrivacyTap!,
                      ),
                    if (widget.onPrivacyTap != null &&
                        widget.onOpenSourceTap != null)
                      Divider(height: 1, color: semantic.borderSubtle),
                    if (widget.onOpenSourceTap != null)
                      _SettingsNavRow(
                        icon: Icons.code_rounded,
                        badgeColor: semantic.surfaceMuted,
                        iconColor: semantic.textSecondary,
                        title: l10n.settingsOpenSourceLicenses,
                        onTap: widget.onOpenSourceTap!,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        Center(
          child: Text(
            '${l10n.appName} · ${l10n.splashSlogan}',
            textAlign: TextAlign.center,
            style: textTheme.labelSmall?.copyWith(
              color: semantic.textMuted,
            ),
          ),
        ),
      ],
    );
  }
}

List<BoxShadow> _cardShadows(BuildContext context) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  if (isDark) {
    return <BoxShadow>[
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.30),
        blurRadius: 16,
        offset: const Offset(0, 4),
      ),
    ];
  }
  return <BoxShadow>[
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.035),
      blurRadius: 18,
      offset: const Offset(0, 6),
    ),
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.025),
      blurRadius: 3,
      offset: const Offset(0, 1),
    ),
  ];
}

class _ElevatedSurfaceCard extends StatelessWidget {
  const _ElevatedSurfaceCard({
    required this.child,
    this.highlightedBorderColor,
    this.surfaceColor,
  });

  final Widget child;
  final Color? highlightedBorderColor;
  final Color? surfaceColor;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    return Container(
      decoration: BoxDecoration(
        color: surfaceColor ?? semantic.surface,
        borderRadius: AppRadius.mdAll,
        border: Border.all(
          color: highlightedBorderColor ?? Colors.transparent,
          width: highlightedBorderColor != null ? 1.5 : 1,
        ),
        boxShadow: _cardShadows(context),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: child,
      ),
    );
  }
}

class _SettingsEditorialHeader extends StatelessWidget {
  const _SettingsEditorialHeader({
    required this.title,
    required this.appName,
  });

  final String title;
  final String appName;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Expanded(
          child: Text(
            title,
            style: textTheme.displaySmall?.copyWith(
              color: semantic.textPrimary,
              letterSpacing: -0.6,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: 6,
          ),
          decoration: BoxDecoration(
            color: semantic.surface,
            borderRadius: const BorderRadius.all(
              Radius.circular(AppRadius.pill),
            ),
            boxShadow: _cardShadows(context),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ClipRRect(
                borderRadius: const BorderRadius.all(Radius.circular(6)),
                child: Image.asset(
                  'assets/images/app_icon.png',
                  width: 20,
                  height: 20,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Icon(
                    Icons.photo_library_outlined,
                    size: 18,
                    color: semantic.accent,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                appName,
                style: textTheme.labelMedium?.copyWith(
                  color: semantic.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AssistantProfileCard extends StatelessWidget {
  const _AssistantProfileCard({
    required this.title,
    required this.girlLabel,
    required this.boyLabel,
    required this.selectedAvatar,
    required this.isHapticsEnabled,
    required this.onSelectAvatar,
  });

  final String title;
  final String girlLabel;
  final String boyLabel;
  final String selectedAvatar;
  final bool isHapticsEnabled;
  final ValueChanged<String> onSelectAvatar;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final isGirl = selectedAvatar == 'girl';
    final activeAsset =
        isGirl ? 'assets/images/girl.png' : 'assets/images/boy.png';
    final activeLabel = isGirl ? girlLabel : boyLabel;
    final switchDuration = AppMotion.resolveDuration(context, AppMotion.fast);

    return _ElevatedSurfaceCard(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: <Widget>[
            Container(
              width: 52,
              height: 52,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: semantic.accentSoft,
              ),
              child: AnimatedSwitcher(
                duration: switchDuration,
                child: ClipOval(
                  key: ValueKey<String>(activeAsset),
                  child: Image.asset(
                    activeAsset,
                    width: 48,
                    height: 48,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Icon(
                      Icons.face_rounded,
                      size: 28,
                      color: semantic.onAccentSoft,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: textTheme.titleSmall?.copyWith(
                      color: semantic.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    activeLabel,
                    style: textTheme.bodySmall?.copyWith(
                      color: semantic.accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            ReliveSegmentedControl<String>(
              selectedValue: selectedAvatar,
              expandWidth: false,
              isPill: true,
              minHeight: 38,
              padding: const EdgeInsets.all(3),
              horizontalItemPadding: 10,
              isHapticsEnabled: isHapticsEnabled,
              items: <ReliveSegmentItem<String>>[
                ReliveSegmentItem<String>(
                  value: 'girl',
                  label: girlLabel,
                  leading: ClipOval(
                    child: Image.asset(
                      'assets/images/girl.png',
                      width: 20,
                      height: 20,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
                ),
                ReliveSegmentItem<String>(
                  value: 'boy',
                  label: boyLabel,
                  leading: ClipOval(
                    child: Image.asset(
                      'assets/images/boy.png',
                      width: 20,
                      height: 20,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
                ),
              ],
              onSelected: onSelectAvatar,
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickBentoRow extends StatelessWidget {
  const _QuickBentoRow({
    required this.languageLabel,
    required this.languageValue,
    required this.onLanguageTap,
    required this.darkThemeLabel,
    required this.isDarkEnabled,
    required this.onDarkThemeChanged,
  });

  final String languageLabel;
  final String languageValue;
  final VoidCallback onLanguageTap;
  final String darkThemeLabel;
  final bool isDarkEnabled;
  final ValueChanged<bool> onDarkThemeChanged;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    return Row(
      children: <Widget>[
        Expanded(
          child: ReliveBounceTap(
            semanticsButton: true,
            semanticsLabel: '$languageLabel: $languageValue',
            focusBorderRadius: AppRadius.mdAll,
            onTap: onLanguageTap,
            child: _ElevatedSurfaceCard(
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 112),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          _RowLeadingBadge(
                            icon: Icons.translate_rounded,
                            backgroundColor: semantic.infoSoft,
                            iconColor: semantic.onInfoSoft,
                          ),
                          Icon(
                            Icons.arrow_outward_rounded,
                            size: 18,
                            color: semantic.textMuted,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            languageLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.labelMedium?.copyWith(
                              color: semantic.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            languageValue,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleSmall?.copyWith(
                              color: semantic.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: ReliveBounceTap(
            semanticsButton: true,
            semanticsSelected: isDarkEnabled,
            semanticsLabel: darkThemeLabel,
            focusBorderRadius: AppRadius.mdAll,
            onTap: () => onDarkThemeChanged(!isDarkEnabled),
            child: _ElevatedSurfaceCard(
              surfaceColor:
                  isDarkEnabled ? semantic.surfaceElevated : semantic.surface,
              highlightedBorderColor: isDarkEnabled
                  ? semantic.accent.withValues(alpha: 0.45)
                  : null,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 112),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          _RowLeadingBadge(
                            icon: isDarkEnabled
                                ? Icons.dark_mode_rounded
                                : Icons.light_mode_rounded,
                            backgroundColor: isDarkEnabled
                                ? semantic.accentSoft
                                : semantic.warningSoft,
                            iconColor: isDarkEnabled
                                ? semantic.onAccentSoft
                                : semantic.onWarningSoft,
                          ),
                          ReliveToggle(
                            value: isDarkEnabled,
                            semanticsLabel: darkThemeLabel,
                            onChanged: onDarkThemeChanged,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        darkThemeLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall?.copyWith(
                          color: semantic.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs),
      child: Text(
        label,
        style: textTheme.labelLarge?.copyWith(
          color: semantic.textSecondary,
        ),
      ),
    );
  }
}

class _RowLeadingBadge extends StatelessWidget {
  const _RowLeadingBadge({
    required this.icon,
    required this.backgroundColor,
    required this.iconColor,
  });

  final IconData icon;
  final Color backgroundColor;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: const BorderRadius.all(Radius.circular(10)),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: 18, color: iconColor),
    );
  }
}

class _SettingsSwitchRow extends StatelessWidget {
  const _SettingsSwitchRow({
    required this.icon,
    required this.badgeColor,
    required this.iconColor,
    required this.title,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final Color badgeColor;
  final Color iconColor;
  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    return MergeSemantics(
      child: InkWell(
        splashFactory: NoSplash.splashFactory,
        highlightColor: semantic.textPrimary.withValues(alpha: 0.04),
        onTap: () => onChanged(!value),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: <Widget>[
              _RowLeadingBadge(
                icon: icon,
                backgroundColor: badgeColor,
                iconColor: iconColor,
              ),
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

class _ReleaseKeptRow extends StatelessWidget {
  const _ReleaseKeptRow({
    required this.title,
    required this.subtitle,
    required this.releasedLabel,
    required this.isReleased,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String releasedLabel;
  final bool isReleased;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    return InkWell(
      splashFactory: NoSplash.splashFactory,
      highlightColor: semantic.textPrimary.withValues(alpha: 0.04),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: <Widget>[
            _RowLeadingBadge(
              icon: isReleased ? Icons.check_rounded : Icons.restart_alt_rounded,
              backgroundColor:
                  isReleased ? semantic.successSoft : semantic.accentSoft,
              iconColor:
                  isReleased ? semantic.onSuccessSoft : semantic.onAccentSoft,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: textTheme.bodyLarge?.copyWith(
                      color: semantic.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: textTheme.bodySmall?.copyWith(
                      color: semantic.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            AnimatedContainer(
              duration: AppMotion.resolveDuration(context, AppMotion.fast),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: isReleased ? semantic.successSoft : semantic.accentSoft,
                borderRadius: const BorderRadius.all(
                  Radius.circular(AppRadius.pill),
                ),
              ),
              child: Text(
                isReleased ? releasedLabel : title,
                style: textTheme.labelMedium?.copyWith(
                  color: isReleased
                      ? semantic.onSuccessSoft
                      : semantic.onAccentSoft,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsNavRow extends StatelessWidget {
  const _SettingsNavRow({
    required this.icon,
    required this.badgeColor,
    required this.iconColor,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final Color badgeColor;
  final Color iconColor;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    return InkWell(
      splashFactory: NoSplash.splashFactory,
      highlightColor: semantic.textPrimary.withValues(alpha: 0.04),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: <Widget>[
            _RowLeadingBadge(
              icon: icon,
              backgroundColor: badgeColor,
              iconColor: iconColor,
            ),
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
            Icon(Icons.chevron_right_rounded, color: semantic.textSecondary),
          ],
        ),
      ),
    );
  }
}
