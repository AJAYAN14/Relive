import 'package:flutter/material.dart';

import '../../core/common/context_extensions.dart';
import '../../core/theme/app_design_tokens.dart';
import '../../core/ui/relive_responsive_scaffold.dart';
import 'compress_controller.dart';
import 'model/compress_models.dart';
import 'widgets/image_compression_section.dart';
import 'widgets/video_compression_section.dart';

/// 图片与视频批量压缩主界面。
class CompressScreen extends StatelessWidget {
  /// 创建一个媒体压缩主界面。
  const CompressScreen({
    required this.controller,
    super.key,
    this.isHapticsEnabled = true,
    required this.onBack,
  });

  /// 压缩模块控制器。
  final CompressController controller;

  /// 是否允许触觉反馈。
  final bool isHapticsEnabled;

  /// 返回上一页回调。
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final tabDuration = AppMotion.resolveDuration(context, AppMotion.fast);

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final state = controller.state;
        final isBusy = state.isImageCompressing || state.isVideoCompressing;
        final showingResult =
            (state.selectedTab == CompressTab.image &&
                state.imageResultSummary != null) ||
            (state.selectedTab == CompressTab.video &&
                state.videoResultSummary != null);

        return Scaffold(
          backgroundColor: semantic.canvas,
          body: SafeArea(
            top: true,
            bottom: true,
            child: Column(
              children: <Widget>[
                if (!showingResult) ...<Widget>[
                  RelivePageHeader(
                    title: l10n.compressTitle,
                    onBack: onBack,
                    backTooltip: l10n.compressBack,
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
                        children: CompressTab.values.map((tab) {
                          final isSelected = state.selectedTab == tab;
                          final label = tab == CompressTab.image
                              ? l10n.compressTabImage
                              : l10n.compressTabVideo;
                          return Expanded(
                            child: Semantics(
                              button: true,
                              selected: isSelected,
                              enabled: !isBusy,
                              label: label,
                              child: InkWell(
                                borderRadius: const BorderRadius.all(
                                  Radius.circular(10),
                                ),
                                onTap: isBusy
                                    ? null
                                    : () => controller.selectTab(tab),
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
                ],
                Expanded(
                  child: switch (state.selectedTab) {
                    CompressTab.image => ImageCompressionSection(
                        controller: controller,
                        state: state,
                        isHapticsEnabled: isHapticsEnabled,
                      ),
                    CompressTab.video => VideoCompressionSection(
                        controller: controller,
                        state: state,
                        isHapticsEnabled: isHapticsEnabled,
                      ),
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
