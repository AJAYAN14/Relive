import 'package:flutter/material.dart';

import '../../core/common/context_extensions.dart';
import '../../core/theme/app_colors.dart';
import '../../core/ui/relive_bounce_tap.dart';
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
    this.isHapticsEnabled = true,
    required this.onBack,
  });

  /// 清理控制器。
  final CleanController controller;

  /// 是否允许触觉反馈。
  final bool isHapticsEnabled;

  /// 返回上一页回调。
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final state = controller.state;

        return Stack(
          children: <Widget>[
            Scaffold(
              backgroundColor: colorScheme.surfaceContainerHighest,
              body: SafeArea(
                top: true,
                bottom: true,
                child: Column(
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.only(
                        top: 12,
                        left: 16,
                        right: 16,
                        bottom: 8,
                      ),
                      child: SizedBox(
                        height: 40,
                        child: Stack(
                          alignment: Alignment.center,
                          children: <Widget>[
                            Align(
                              alignment: Alignment.centerLeft,
                              child: ReliveBounceTap(
                                onTap: onBack,
                                child: Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: colorScheme.surface,
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: Icon(
                                    Icons.arrow_back,
                                    color: colorScheme.onSurface,
                                    semanticLabel: l10n.cleanStop,
                                  ),
                                ),
                              ),
                            ),
                            Text(
                              l10n.cleanTitle,
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: colorScheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Row(
                      children: CleanTab.values.map((tab) {
                        final isSelected = state.selectedTab == tab;
                        final label = tab == CleanTab.similar
                            ? l10n.cleanTabSimilar
                            : l10n.cleanTabLowQuality;
                        return Expanded(
                          child: InkWell(
                            onTap: () => controller.selectTab(tab),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  child: Text(
                                    label,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: isSelected
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                      color: isSelected
                                          ? colorScheme.onSurface
                                          : AppColors.reliveGray600,
                                    ),
                                  ),
                                ),
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  height: 2,
                                  width: isSelected ? 48 : 0,
                                  color: colorScheme.onSurface,
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    if (state.errorMessage != null)
                      Container(
                        width: double.infinity,
                        color: AppColors.reliveRed50,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: Text(
                          state.errorMessage!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.reliveRed600,
                          ),
                        ),
                      ),
                    Expanded(
                      child: switch (state.selectedTab) {
                        CleanTab.similar => SimilarPhotosSection(
                            controller: controller,
                            similarGroups: state.similarGroups,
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
                            isHapticsEnabled: isHapticsEnabled,
                          ),
                      },
                    ),
                  ],
                ),
              ),
            ),
            if (state.isConfirmingDelete)
              CleanConfirmTrashDialog(
                count: state.pendingTrashIds.length,
                onConfirm: controller.executeTrashPending,
                onDismiss: () => controller.setConfirmingDelete(false),
              ),
          ],
        );
      },
    );
  }
}
