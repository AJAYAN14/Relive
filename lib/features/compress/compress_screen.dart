import 'package:flutter/material.dart';

import '../../core/common/context_extensions.dart';
import '../../core/theme/app_colors.dart';
import '../../core/ui/relive_bounce_tap.dart';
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
    final colorScheme = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final state = controller.state;

        return Scaffold(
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
                                semanticLabel: l10n.compressBack,
                              ),
                            ),
                          ),
                        ),
                        Text(
                          l10n.compressTitle,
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
                  children: CompressTab.values.map((tab) {
                    final isSelected = state.selectedTab == tab;
                    final label = tab == CompressTab.image
                        ? l10n.compressTabImage
                        : l10n.compressTabVideo;
                    return Expanded(
                      child: InkWell(
                        onTap: () => controller.selectTab(tab),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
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
