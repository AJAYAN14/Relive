import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/common/context_extensions.dart';
import '../../core/l10n/app_language.dart';
import '../../core/model/relive_result.dart';
import '../../core/platform/permissions_channel.dart';
import '../../core/theme/app_colors.dart';
import '../../core/ui/relive_bounce_tap.dart';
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
    final colorScheme = Theme.of(context).colorScheme;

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
          backgroundColor: colorScheme.surfaceContainerHighest,
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Column(
                children: <Widget>[
                  const SizedBox(height: 8),
                  _StepIndicator(current: _step, total: _maxStep + 1),
                  const SizedBox(height: 16),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 260),
                      transitionBuilder: (child, animation) {
                        final isForward = _step >= _previousStep;
                        final beginOffset =
                            isForward ? const Offset(1, 0) : const Offset(-1, 0);
                        return SlideTransition(
                          position: Tween<Offset>(
                            begin: beginOffset,
                            end: Offset.zero,
                          ).animate(
                            CurvedAnimation(
                              parent: animation,
                              curve: Curves.easeOutCubic,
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
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      if (_step > 0)
                        ReliveBounceTap(
                          onTap: () {
                            setState(() {
                              _previousStep = _step;
                              _step = (_step - 1).clamp(0, _maxStep);
                            });
                          },
                          child: SizedBox(
                            height: 44,
                            child: Center(
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 12),
                                child: Text(
                                  l10n.settingsBack,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: colorScheme.onSurface,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        )
                      else
                        const SizedBox(width: 64),
                      ReliveBounceTap(
                        enabled: isLast || canContinue,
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
                        child: AnimatedOpacity(
                          opacity: (isLast || canContinue) ? 1.0 : 0.45,
                          duration: const Duration(milliseconds: 150),
                          child: Container(
                            height: 44,
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            decoration: BoxDecoration(
                              color: AppColors.relivePrimary,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              buttonLabel,
                              style: const TextStyle(
                                color: AppColors.reliveWhite,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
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
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      children: List<Widget>.generate(total, (index) {
        final isActive = index == current;
        return Padding(
          padding: EdgeInsets.only(right: index == total - 1 ? 0 : 6),
          child: Container(
            width: isActive ? 12 : 8,
            height: isActive ? 12 : 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isActive ? colorScheme.onSurface : AppColors.reliveGray200,
            ),
          ),
        );
      }),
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
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      height: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          ReliveStaggeredReveal(
            index: 0,
            child: Text(
              title,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
            ),
          ),
          const SizedBox(height: 12),
          ReliveStaggeredReveal(
            index: 1,
            child: Text(
              subtitle,
              style: TextStyle(
                fontSize: 14,
                height: 20 / 14,
                color: colorScheme.onSurface.withValues(alpha: 0.7),
              ),
            ),
          ),
        ],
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
  static const List<Color> _palette = <Color>[
    AppColors.reliveParticleGold,
    AppColors.reliveParticleRed,
    AppColors.reliveParticleTeal,
    AppColors.reliveParticleBlue,
    AppColors.reliveParticleGreen,
    AppColors.reliveParticleOrange,
    AppColors.reliveParticleLightBlue,
  ];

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
    final colorScheme = Theme.of(context).colorScheme;
    final sortedLanguages = List<AppLanguage>.of(AppLanguage.values)
      ..sort((a, b) {
        final aSelected = a == widget.currentLanguage ? 1 : 0;
        final bSelected = b == widget.currentLanguage ? 1 : 0;
        return bSelected.compareTo(aSelected);
      });

    return Container(
      width: double.infinity,
      height: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          ReliveStaggeredReveal(
            index: 0,
            child: Text(
              widget.title,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
            ),
          ),
          const SizedBox(height: 6),
          ReliveStaggeredReveal(
            index: 1,
            child: Text(
              widget.subtitle,
              style: TextStyle(
                fontSize: 13,
                color: colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.separated(
              controller: _scrollController,
              itemCount: sortedLanguages.length,
              separatorBuilder: (context, index) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final lang = sortedLanguages[index];
                final isSelected = lang == widget.currentLanguage;
                final bgColor = _palette[lang.index % _palette.length];

                return ReliveStaggeredReveal(
                  key: ValueKey<String>(lang.code),
                  index: index + 2,
                  skipAnimation: index > 8,
                  child: ReliveBounceTap(
                    onTap: () => widget.onLanguageSelected(lang),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 18,
                      ),
                      decoration: BoxDecoration(
                        color: bgColor,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              lang.displayName,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppColors.reliveBlack,
                              ),
                            ),
                          ),
                          if (isSelected)
                            Container(
                              width: 26,
                              height: 26,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.reliveWhite,
                              ),
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.check,
                                size: 16,
                                color: AppColors.reliveBlack,
                              ),
                            )
                          else
                            const SizedBox(width: 26),
                        ],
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
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      height: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          ReliveStaggeredReveal(
            index: 0,
            child: Text(
              l10n.settingsWelcomeTermsTitle,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
            ),
          ),
          const SizedBox(height: 12),
          ReliveStaggeredReveal(
            index: 1,
            child: TextButton(
              onPressed: () => onOpenUrl(termsUrl),
              child: Text(
                l10n.settingsTermsOfService,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.reliveBlue500,
                ),
              ),
            ),
          ),
          ReliveStaggeredReveal(
            index: 2,
            child: TextButton(
              onPressed: () => onOpenUrl(privacyUrl),
              child: Text(
                l10n.settingsPrivacyPolicy,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.reliveBlue500,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          ReliveStaggeredReveal(
            index: 3,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => onAgreementChanged(!isChecked),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: <Widget>[
                    Checkbox(
                      value: isChecked,
                      activeColor: AppColors.reliveGray900,
                      onChanged: (value) => onAgreementChanged(value ?? false),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.settingsWelcomeAgree,
                        style: TextStyle(
                          fontSize: 14,
                          height: 20 / 14,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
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
    final colorScheme = Theme.of(context).colorScheme;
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

    return Container(
      width: double.infinity,
      height: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
      ),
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
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  ReliveStaggeredReveal(
                    index: 1,
                    child: Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (!showManageStorage) ...<Widget>[
                    ReliveStaggeredReveal(
                      index: 2,
                      child: _PrivacySummaryRow(
                        title: l10n.settingsPrivacySec1Title,
                        content: l10n.settingsPrivacySec1Content,
                        icon: Icons.storage_outlined,
                        backgroundColor: AppColors.reliveGray100,
                        iconColor: AppColors.reliveGray600,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ReliveStaggeredReveal(
                      index: 3,
                      child: _PrivacySummaryRow(
                        title: l10n.settingsPrivacySec2Title,
                        content: l10n.settingsPrivacySec2Content,
                        icon: Icons.security_outlined,
                        backgroundColor: AppColors.reliveGreen100,
                        iconColor: AppColors.reliveGreen600,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ReliveStaggeredReveal(
                      index: 4,
                      child: _PrivacySummaryRow(
                        title: l10n.settingsPrivacySec3Title,
                        content: l10n.settingsPrivacySec3Content,
                        icon: Icons.lock_outline,
                        backgroundColor: AppColors.reliveBlue100,
                        iconColor: AppColors.reliveBlueSky600,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ReliveStaggeredReveal(
                      index: 5,
                      child: _PrivacySummaryRow(
                        title: l10n.settingsPrivacySec4Title,
                        content: l10n.settingsPrivacySec4Content,
                        icon: Icons.code,
                        backgroundColor: AppColors.reliveIndigo100,
                        iconColor: AppColors.reliveIndigo700,
                      ),
                    ),
                  ] else
                    ReliveStaggeredReveal(
                      index: 2,
                      child: _PrivacySummaryRow(
                        title: l10n.settingsWelcomeManageStorageTitle,
                        content: l10n.settingsWelcomeManageStorageDesc,
                        icon: Icons.storage_outlined,
                        backgroundColor: AppColors.reliveGray100,
                        iconColor: AppColors.reliveGray600,
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: FilledButton(
              onPressed: isActionEnabled
                  ? (!hasMediaAccess
                      ? onRequestPermission
                      : onRequestManageStorage)
                  : null,
              style: FilledButton.styleFrom(
                backgroundColor: isActionEnabled
                    ? AppColors.relivePrimary
                    : AppColors.reliveGray200,
                disabledBackgroundColor: AppColors.reliveGray200,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Text(
                buttonText,
                style: TextStyle(
                  color: isActionEnabled
                      ? AppColors.reliveWhite
                      : AppColors.reliveBlack.withValues(alpha: 0.6),
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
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
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      height: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          ReliveStaggeredReveal(
            index: 0,
            child: Text(
              title,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
            ),
          ),
          const SizedBox(height: 10),
          ReliveStaggeredReveal(
            index: 1,
            child: Text(
              subtitle,
              style: TextStyle(
                fontSize: 14,
                height: 20 / 14,
                color: colorScheme.onSurface.withValues(alpha: 0.7),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PrivacySummaryRow extends StatelessWidget {
  const _PrivacySummaryRow({
    required this.title,
    required this.content,
    required this.icon,
    required this.backgroundColor,
    required this.iconColor,
  });

  final String title;
  final String content;
  final IconData icon;
  final Color backgroundColor;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 20, color: iconColor),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.reliveBlack.withValues(alpha: 0.8),
                  ),
                ),
                Text(
                  content,
                  style: TextStyle(
                    fontSize: 11,
                    height: 16 / 11,
                    color: AppColors.reliveBlack.withValues(alpha: 0.6),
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
