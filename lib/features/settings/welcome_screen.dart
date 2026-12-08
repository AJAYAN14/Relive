import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/common/context_extensions.dart';
import '../../core/l10n/app_language.dart';
import '../../core/model/relive_result.dart';
import '../../core/platform/permissions_channel.dart';
import '../../core/theme/app_design_tokens.dart';
import '../../core/ui/relive_button.dart';
import '../../core/ui/relive_responsive_scaffold.dart';
import '../../core/ui/relive_staggered_reveal.dart';
import 'settings_controller.dart';

/// 首次启动多步骤引导与权限申请页面。
class WelcomeScreen extends StatefulWidget {
  /// 创建一个首次引导页面。
  const WelcomeScreen({
    required this.controller,
    required this.permissionsService,
    super.key,
    required this.onFinish,
  });

  /// 设置模块控制器。
  final SettingsController controller;

  /// 双端权限与外链服务。
  final PermissionsPlatformService permissionsService;

  /// 完成全部引导后触发的回调。
  final VoidCallback onFinish;

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with WidgetsBindingObserver {
  static const int _maxStep = 4;
  static const String _termsUrl =
      'https://itlueqqx8t.feishu.cn/wiki/TOCQw5y08iJQ1FkOAKYcnJEWnlf';
  static const String _privacyUrl =
      'https://itlueqqx8t.feishu.cn/wiki/NiG9wQ3LTigcGokeBHEcHvIjngd';

  int _step = 0;
  int _previousStep = 0;
  bool _isAgreementChecked = false;
  PermissionSnapshot _permissions = const PermissionSnapshot();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshPermissions();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshPermissions();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _refreshPermissions() async {
    final result = await widget.permissionsService.checkPermissions();
    if (!mounted) {
      return;
    }
    if (result case ReliveSuccess<PermissionSnapshot>(:final value)) {
      setState(() => _permissions = value);
    }
  }

  Future<void> _requestMediaPermissions() async {
    final result = await widget.permissionsService.requestMediaPermissions();
    if (!mounted) {
      return;
    }
    if (result case ReliveSuccess<PermissionSnapshot>(:final value)) {
      setState(() => _permissions = value);
    }
  }

  Future<void> _requestManageStorage() async {
    await widget.permissionsService.requestManageStorage();
    await _refreshPermissions();
  }

  void _openUrl(String url) {
    widget.permissionsService.openUrl(url);
  }

  Future<void> _finishOnboarding() async {
    await widget.controller.completeOnboarding();
    if (mounted) {
      widget.onFinish();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = context.semanticColors;
    final isLtr = Directionality.of(context) == TextDirection.ltr;
    final switchDuration =
        AppMotion.resolveDuration(context, AppMotion.medium);

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final state = widget.controller.state;
        final isLast = _step == _maxStep;
        final canContinue = switch (_step) {
          2 => _isAgreementChecked,
          3 => _permissions.canReadMedia,
          _ => true,
        };
        final buttonLabel =
            isLast ? l10n.settingsWelcomeStartButton : l10n.settingsWelcomeNext;

        return Scaffold(
          backgroundColor: semantic.canvas,
          body: SafeArea(
            child: ReliveResponsiveContainer(
              maxWidth: AppBreakpoints.modalMaxWidth,
              applyHorizontalSafeArea: false,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Column(
                children: <Widget>[
                  const SizedBox(height: AppSpacing.xs),
                  _StepIndicator(current: _step, total: _maxStep + 1),
                  const SizedBox(height: AppSpacing.md),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: switchDuration,
                      transitionBuilder: (child, animation) {
                        if (switchDuration == Duration.zero) {
                          return child;
                        }
                        final isForward = _step >= _previousStep;
                        final dir = (isForward ? 1.0 : -1.0) *
                            (isLtr ? 1.0 : -1.0);
                        return SlideTransition(
                          position: Tween<Offset>(
                            begin: Offset(dir * 0.16, 0),
                            end: Offset.zero,
                          ).animate(
                            CurvedAnimation(
                              parent: animation,
                              curve: AppMotion.standardCurve,
                            ),
                          ),
                          child: FadeTransition(
                            opacity: animation,
                            child: child,
                          ),
                        );
                      },
                      child: KeyedSubtree(
                        key: ValueKey<int>(_step),
                        child: switch (_step) {
                          0 => _WelcomeIntroCard(
                              title: l10n.settingsWelcomeTitle,
                              subtitle: l10n.settingsWelcomeSubtitle,
                            ),
                          1 => _WelcomeLanguageStep(
                              title: l10n.settingsWelcomeLangTitle,
                              subtitle: l10n.settingsWelcomeLangSubtitle,
                              currentLanguage: state.language,
                              onLanguageSelected: (lang) {
                                widget.controller.setLanguage(lang);
                              },
                            ),
                          2 => _WelcomeAgreementStep(
                              isChecked: _isAgreementChecked,
                              onAgreementChanged: (checked) {
                                setState(() => _isAgreementChecked = checked);
                              },
                              onOpenUrl: _openUrl,
                              termsUrl: _termsUrl,
                              privacyUrl: _privacyUrl,
                            ),
                          3 => _WelcomePermissionStep(
                              permissions: _permissions,
                              onRequestPermission: _requestMediaPermissions,
                              onRequestManageStorage: _requestManageStorage,
                            ),
                          _ => _WelcomeStartCard(
                              title: l10n.settingsWelcomeStartTitle,
                              subtitle: l10n.settingsWelcomeStartSubtitle,
                            ),
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      if (_step > 0)
                        ReliveButton(
                          backgroundColor: semantic.surface,
                          foregroundColor: semantic.textPrimary,
                          borderColor: semantic.borderSubtle,
                          onTap: () {
                            setState(() {
                              _previousStep = _step;
                              _step = (_step - 1).clamp(0, _maxStep);
                            });
                          },
                          child: Text(l10n.settingsBack),
                        )
                      else
                        const SizedBox(width: 64),
                      ReliveButton(
                        isPrimary: true,
                        enabled: isLast || canContinue,
                        horizontalPadding: AppSpacing.xl,
                        onTap: () {
                          if (isLast) {
                            _finishOnboarding();
                          } else if (canContinue) {
                            if (state.isHapticsEnabled) {
                              HapticFeedback.mediumImpact();
                            }
                            setState(() {
                              _previousStep = _step;
                              _step += 1;
                            });
                          }
                        },
                        child: Text(buttonLabel),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _StepIndicator extends StatelessWidget {
  const _StepIndicator({
    required this.current,
    required this.total,
  });

  final int current;
  final int total;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final duration = AppMotion.resolveDuration(context, AppMotion.fast);

    return Semantics(
      label: '${current + 1} / $total',
      child: Row(
        children: List<Widget>.generate(total, (index) {
          final isActive = index == current;
          final isPassed = index < current;
          return Padding(
            padding: EdgeInsetsDirectional.only(
              end: index == total - 1 ? 0 : AppSpacing.xs,
            ),
            child: AnimatedContainer(
              duration: duration,
              curve: AppMotion.standardCurve,
              width: isActive ? 24 : 8,
              height: 8,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.pill),
                color: isActive
                    ? semantic.accent
                    : (isPassed
                        ? semantic.accent.withValues(alpha: 0.45)
                        : semantic.borderSubtle),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _WelcomeCardShell extends StatelessWidget {
  const _WelcomeCardShell({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    return Container(
      width: double.infinity,
      height: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: semantic.surface,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: semantic.borderSubtle, width: 1),
      ),
      child: child,
    );
  }
}

class _WelcomeIntroCard extends StatelessWidget {
  const _WelcomeIntroCard({
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    return _WelcomeCardShell(
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  ReliveStaggeredReveal(
                    index: 0,
                    child: ClipRRect(
                      borderRadius: AppRadius.mdAll,
                      child: Container(
                        width: 64,
                        height: 64,
                        color: semantic.accentSoft,
                        alignment: Alignment.center,
                        child: Image.asset(
                          'assets/images/app_icon.png',
                          width: 64,
                          height: 64,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Icon(
                            Icons.photo_library_outlined,
                            size: 32,
                            color: semantic.accent,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  ReliveStaggeredReveal(
                    index: 1,
                    child: Text(
                      title,
                      style: textTheme.displaySmall?.copyWith(
                        color: semantic.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ReliveStaggeredReveal(
                    index: 2,
                    child: Text(
                      subtitle,
                      style: textTheme.bodyLarge?.copyWith(
                        color: semantic.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _WelcomeLanguageStep extends StatefulWidget {
  const _WelcomeLanguageStep({
    required this.title,
    required this.subtitle,
    required this.currentLanguage,
    required this.onLanguageSelected,
  });

  final String title;
  final String subtitle;
  final AppLanguage currentLanguage;
  final ValueChanged<AppLanguage> onLanguageSelected;

  @override
  State<_WelcomeLanguageStep> createState() => _WelcomeLanguageStepState();
}

class _WelcomeLanguageStepState extends State<_WelcomeLanguageStep> {
  final ScrollController _scrollController = ScrollController();

  @override
  void didUpdateWidget(covariant _WelcomeLanguageStep oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.currentLanguage != oldWidget.currentLanguage &&
        _scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final sortedLanguages = List<AppLanguage>.of(AppLanguage.values)
      ..sort((a, b) {
        final aSelected = a == widget.currentLanguage ? 1 : 0;
        final bSelected = b == widget.currentLanguage ? 1 : 0;
        return bSelected.compareTo(aSelected);
      });

    return _WelcomeCardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          ReliveStaggeredReveal(
            index: 0,
            child: Text(
              widget.title,
              style: textTheme.headlineSmall?.copyWith(
                color: semantic.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          ReliveStaggeredReveal(
            index: 1,
            child: Text(
              widget.subtitle,
              style: textTheme.bodyMedium?.copyWith(
                color: semantic.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Expanded(
            child: ListView.separated(
              controller: _scrollController,
              itemCount: sortedLanguages.length,
              separatorBuilder: (context, index) =>
                  const SizedBox(height: AppSpacing.xs),
              itemBuilder: (context, index) {
                final lang = sortedLanguages[index];
                final isSelected = lang == widget.currentLanguage;

                return ReliveStaggeredReveal(
                  key: ValueKey<String>(lang.code),
                  index: index + 2,
                  skipAnimation: index > 8,
                  child: Semantics(
                    button: true,
                    selected: isSelected,
                    label: lang.displayName,
                    child: Material(
                      color: isSelected
                          ? semantic.accentSoft
                          : semantic.surfaceMuted,
                      borderRadius: AppRadius.smAll,
                      child: InkWell(
                        borderRadius: AppRadius.smAll,
                        onTap: () => widget.onLanguageSelected(lang),
                        child: Container(
                          width: double.infinity,
                          constraints: const BoxConstraints(minHeight: 52),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.sm,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: AppRadius.smAll,
                            border: Border.all(
                              color: isSelected
                                  ? semantic.accent
                                  : semantic.borderSubtle,
                              width: isSelected ? 1.5 : 1,
                            ),
                          ),
                          child: Row(
                            children: <Widget>[
                              Expanded(
                                child: Text(
                                  lang.displayName,
                                  style: textTheme.titleMedium?.copyWith(
                                    color: isSelected
                                        ? semantic.onAccentSoft
                                        : semantic.textPrimary,
                                    fontWeight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w600,
                                  ),
                                ),
                              ),
                              if (isSelected)
                                Container(
                                  width: 24,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: semantic.accent,
                                  ),
                                  alignment: Alignment.center,
                                  child: Icon(
                                    Icons.check,
                                    size: 16,
                                    color: semantic.onAccent,
                                  ),
                                )
                              else
                                const SizedBox(width: 24),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _WelcomeAgreementStep extends StatelessWidget {
  const _WelcomeAgreementStep({
    required this.isChecked,
    required this.onAgreementChanged,
    required this.onOpenUrl,
    required this.termsUrl,
    required this.privacyUrl,
  });

  final bool isChecked;
  final ValueChanged<bool> onAgreementChanged;
  final ValueChanged<String> onOpenUrl;
  final String termsUrl;
  final String privacyUrl;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    return _WelcomeCardShell(
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  ReliveStaggeredReveal(
                    index: 0,
                    child: Text(
                      l10n.settingsWelcomeTermsTitle,
                      style: textTheme.headlineSmall?.copyWith(
                        color: semantic.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ReliveStaggeredReveal(
                    index: 1,
                    child: Container(
                      decoration: BoxDecoration(
                        color: semantic.surfaceMuted,
                        borderRadius: AppRadius.smAll,
                        border: Border.all(color: semantic.borderSubtle),
                      ),
                      child: Column(
                        children: <Widget>[
                          _AgreementLinkRow(
                            label: l10n.settingsTermsOfService,
                            onTap: () => onOpenUrl(termsUrl),
                          ),
                          const Divider(height: 1),
                          _AgreementLinkRow(
                            label: l10n.settingsPrivacyPolicy,
                            onTap: () => onOpenUrl(privacyUrl),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  ReliveStaggeredReveal(
                    index: 2,
                    child: Semantics(
                      checked: isChecked,
                      label: l10n.settingsWelcomeAgree,
                      child: InkWell(
                        borderRadius: AppRadius.smAll,
                        onTap: () => onAgreementChanged(!isChecked),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.sm,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: AppRadius.smAll,
                            border: Border.all(
                              color: isChecked
                                  ? semantic.accent
                                  : semantic.borderSubtle,
                            ),
                            color: isChecked
                                ? semantic.accentSoft
                                : Colors.transparent,
                          ),
                          child: Row(
                            children: <Widget>[
                              Checkbox(
                                value: isChecked,
                                activeColor: semantic.accent,
                                checkColor: semantic.onAccent,
                                onChanged: (value) =>
                                    onAgreementChanged(value ?? false),
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Expanded(
                                child: Text(
                                  l10n.settingsWelcomeAgree,
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: semantic.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _AgreementLinkRow extends StatelessWidget {
  const _AgreementLinkRow({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  label,
                  style: textTheme.bodyMedium?.copyWith(
                    color: semantic.info,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Icon(Icons.open_in_new, size: 18, color: semantic.info),
            ],
          ),
        ),
      ),
    );
  }
}

class _WelcomePermissionStep extends StatelessWidget {
  const _WelcomePermissionStep({
    required this.permissions,
    required this.onRequestPermission,
    required this.onRequestManageStorage,
  });

  final PermissionSnapshot permissions;
  final VoidCallback onRequestPermission;
  final VoidCallback onRequestManageStorage;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final hasMediaAccess = permissions.canReadMedia;
    final showManageStorage = hasMediaAccess && !permissions.hasManageStorage;

    final title = !hasMediaAccess
        ? l10n.settingsWelcomePermTitle
        : l10n.settingsWelcomeManageStorageTitle;
    final subtitle = !hasMediaAccess
        ? l10n.settingsWelcomePermSubtitle
        : l10n.settingsWelcomeManageStorageDesc;
    final buttonText = !hasMediaAccess
        ? l10n.settingsWelcomeGrantPerm
        : (showManageStorage
            ? l10n.settingsWelcomeManageStorageTitle
            : l10n.settingsWelcomePermGranted);
    final isActionEnabled = !hasMediaAccess || showManageStorage;

    return _WelcomeCardShell(
      child: Column(
        children: <Widget>[
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  ReliveStaggeredReveal(
                    index: 0,
                    child: Text(
                      title,
                      style: textTheme.headlineSmall?.copyWith(
                        color: semantic.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  ReliveStaggeredReveal(
                    index: 1,
                    child: Text(
                      subtitle,
                      style: textTheme.bodyMedium?.copyWith(
                        color: semantic.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (!showManageStorage) ...<Widget>[
                    ReliveStaggeredReveal(
                      index: 2,
                      child: _PrivacySummaryRow(
                        title: l10n.settingsPrivacySec1Title,
                        content: l10n.settingsPrivacySec1Content,
                        icon: Icons.storage_outlined,
                        badgeBackground: semantic.surface,
                        iconColor: semantic.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    ReliveStaggeredReveal(
                      index: 3,
                      child: _PrivacySummaryRow(
                        title: l10n.settingsPrivacySec2Title,
                        content: l10n.settingsPrivacySec2Content,
                        icon: Icons.security_outlined,
                        badgeBackground: semantic.successSoft,
                        iconColor: semantic.onSuccessSoft,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    ReliveStaggeredReveal(
                      index: 4,
                      child: _PrivacySummaryRow(
                        title: l10n.settingsPrivacySec3Title,
                        content: l10n.settingsPrivacySec3Content,
                        icon: Icons.lock_outline,
                        badgeBackground: semantic.infoSoft,
                        iconColor: semantic.onInfoSoft,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    ReliveStaggeredReveal(
                      index: 5,
                      child: _PrivacySummaryRow(
                        title: l10n.settingsPrivacySec4Title,
                        content: l10n.settingsPrivacySec4Content,
                        icon: Icons.code,
                        badgeBackground: semantic.accentSoft,
                        iconColor: semantic.onAccentSoft,
                      ),
                    ),
                  ] else
                    ReliveStaggeredReveal(
                      index: 2,
                      child: _PrivacySummaryRow(
                        title: l10n.settingsWelcomeManageStorageTitle,
                        content: l10n.settingsWelcomeManageStorageDesc,
                        icon: Icons.storage_outlined,
                        badgeBackground: semantic.accentSoft,
                        iconColor: semantic.onAccentSoft,
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          ReliveButton(
            isPrimary: true,
            expandWidth: true,
            enabled: isActionEnabled,
            onTap: isActionEnabled
                ? (!hasMediaAccess
                    ? onRequestPermission
                    : onRequestManageStorage)
                : null,
            child: Text(buttonText),
          ),
        ],
      ),
    );
  }
}

class _WelcomeStartCard extends StatelessWidget {
  const _WelcomeStartCard({
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    return _WelcomeCardShell(
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  ReliveStaggeredReveal(
                    index: 0,
                    child: Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: semantic.successSoft,
                        borderRadius: AppRadius.mdAll,
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.check_circle_outline,
                        size: 28,
                        color: semantic.onSuccessSoft,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  ReliveStaggeredReveal(
                    index: 1,
                    child: Text(
                      title,
                      style: textTheme.headlineMedium?.copyWith(
                        color: semantic.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ReliveStaggeredReveal(
                    index: 2,
                    child: Text(
                      subtitle,
                      style: textTheme.bodyLarge?.copyWith(
                        color: semantic.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PrivacySummaryRow extends StatelessWidget {
  const _PrivacySummaryRow({
    required this.title,
    required this.content,
    required this.icon,
    required this.badgeBackground,
    required this.iconColor,
  });

  final String title;
  final String content;
  final IconData icon;
  final Color badgeBackground;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: semantic.surfaceMuted,
        borderRadius: AppRadius.smAll,
        border: Border.all(color: semantic.borderSubtle),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: badgeBackground,
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(width: AppSpacing.sm),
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
                  content,
                  style: textTheme.bodySmall?.copyWith(
                    color: semantic.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
