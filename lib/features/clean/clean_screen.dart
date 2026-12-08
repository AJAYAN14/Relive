import 'package:flutter/material.dart';

import '../../core/common/context_extensions.dart';
import '../../core/preferences/preferences_service.dart';
import '../../core/theme/app_design_tokens.dart';
import '../../core/ui/relive_responsive_scaffold.dart';
import 'clean_controller.dart';
import 'model/clean_models.dart';
import 'widgets/clean_shared_components.dart';
import 'widgets/low_quality_section.dart';
import 'widgets/similar_photos_section.dart';

/// 相似照片与低质照片清理主界面。
class CleanScreen extends StatelessWidget {
  /// 创建一个清理主界面。
  const CleanScreen({
    required this.controller,
    super.key,
    this.preferences,
    this.isHapticsEnabled = true,
    required this.onBack,
  });

  /// 清理控制器。
  final CleanController controller;

  /// 可选偏好服务；传入后实时读取触觉开关状态。
  final PreferencesService? preferences;

  /// 当未注入 [preferences] 时使用的默认触觉开关。
  final bool isHapticsEnabled;

  /// 返回上一页回调。
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final backLabel = MaterialLocalizations.of(context).backButtonTooltip;
    final tabDuration = AppMotion.resolveDuration(context, AppMotion.fast);

    final listenable = preferences == null
        ? controller
        : Listenable.merge(<Listenable>[controller, preferences!]);

    return ListenableBuilder(
      listenable: listenable,
      builder: (context, _) {
        final state = controller.state;
        final effectiveHaptics =
            preferences?.isHapticsEnabled ?? isHapticsEnabled;

        return Stack(
          children: <Widget>[
            Scaffold(
              backgroundColor: semantic.canvas,
              body: SafeArea(
                top: true,
                bottom: true,
                child: Column(
                  children: <Widget>[
                    RelivePageHeader(
                      title: l10n.cleanTitle,
                      onBack: onBack,
                      backTooltip: backLabel,
                      maxWidth: AppBreakpoints.contentMaxWidth,
                    ),
                    ReliveResponsiveContainer(
                      maxWidth: AppBreakpoints.contentMaxWidth,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          color: semantic.surface,
                          borderRadius: AppRadius.smAll,
                          border: Border.all(color: semantic.borderSubtle),
                        ),
                        padding: const EdgeInsets.all(AppSpacing.xxs),
                        child: Row(
                          children: CleanTab.values.map((tab) {
                            final isSelected = state.selectedTab == tab;
                            final label = tab == CleanTab.similar
                                ? l10n.cleanTabSimilar
                                : l10n.cleanTabLowQuality;
                            return Expanded(
                              child: Semantics(
                                button: true,
                                selected: isSelected,
                                label: label,
                                child: InkWell(
                                  borderRadius: const BorderRadius.all(
                                    Radius.circular(10),
                                  ),
                                  onTap: () => controller.selectTab(tab),
                                  child: AnimatedContainer(
                                    duration: tabDuration,
                                    curve: AppMotion.standardCurve,
                                    constraints: const BoxConstraints(
                                      minHeight: 40,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? semantic.surfaceElevated
                                          : Colors.transparent,
                                      borderRadius: const BorderRadius.all(
                                        Radius.circular(10),
                                      ),
                                      boxShadow: isSelected
                                          ? <BoxShadow>[
                                              BoxShadow(
                                                color: semantic.textPrimary
                                                    .withValues(alpha: 0.05),
                                                blurRadius: 6,
                                                offset: const Offset(0, 1),
                                              ),
                                            ]
                                          : null,
                                    ),
                                    alignment: Alignment.center,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.sm,
                                      vertical: AppSpacing.xs,
                                    ),
                                    child: Text(
                                      label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.labelLarge?.copyWith(
                                        color: isSelected
                                            ? semantic.textPrimary
                                            : semantic.textSecondary,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    if (state.errorMessage != null)
                      ReliveResponsiveContainer(
                        maxWidth: AppBreakpoints.contentMaxWidth,
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.md,
                          0,
                          AppSpacing.md,
                          AppSpacing.xs,
                        ),
                        child: Semantics(
                          liveRegion: true,
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.sm,
                            ),
                            decoration: BoxDecoration(
                              color: semantic.dangerSoft,
                              borderRadius: AppRadius.smAll,
                              border: Border.all(
                                color: semantic.danger.withValues(alpha: 0.25),
                              ),
                            ),
                            child: Row(
                              children: <Widget>[
                                Icon(
                                  Icons.error_outline_rounded,
                                  size: 18,
                                  color: semantic.onDangerSoft,
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                Expanded(
                                  child: Text(
                                    state.errorMessage!,
                                    style: textTheme.bodySmall?.copyWith(
                                      color: semantic.onDangerSoft,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    Expanded(
                      child: switch (state.selectedTab) {
                        CleanTab.similar => SimilarPhotosSection(
                            controller: controller,
                            similarGroups: state.similarGroups,
                            pendingTrashCount: state.pendingTrashIds.length,
                            isScanning: state.isScanning,
                            scanProgress: state.scanProgress,
                          ),
                        CleanTab.lowQuality => LowQualitySection(
                            controller: controller,
                            lowQualityItems: state.lowQualityItems,
                            pendingTrashCount: state.pendingTrashIds.length,
                            canUndo: state.canUndo,
                            isScanning: state.isScanning,
                            scanProgress: state.scanProgress,
                            isHapticsEnabled: effectiveHaptics,
                          ),
                      },
                    ),
                  ],
                ),
              ),
            ),
            if (state.isConfirmingDelete || state.isDeleting) ...<Widget>[
              Positioned.fill(
                child: ModalBarrier(
                  color: semantic.scrim,
                  dismissible: !state.isDeleting,
                  onDismiss: () => controller.setConfirmingDelete(false),
                ),
              ),
              Positioned.fill(
                child: SafeArea(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: AppBreakpoints.modalMaxWidth,
                      ),
                      child: CleanConfirmTrashDialog(
                        count: state.pendingTrashIds.length,
                        isDeleting: state.isDeleting,
                        onConfirm: controller.executeTrashPending,
                        onDismiss: () => controller.setConfirmingDelete(false),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
