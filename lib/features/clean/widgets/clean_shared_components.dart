import 'package:flutter/material.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/relive_bounce_tap.dart';

/// 清理模块通用空状态展示视图。
class CleanEmptyStateView extends StatelessWidget {
  /// 创建一个清理空状态视图。
  const CleanEmptyStateView({
    required this.title,
    required this.description,
    super.key,
    required this.onDoneTap,
  });

  /// 空状态主标题。
  final String title;

  /// 空状态说明文字。
  final String description;

  /// 点击完成按钮时的回调。
  final VoidCallback onDoneTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;

    return ColoredBox(
      color: colorScheme.surfaceContainerHighest,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: colorScheme.surface,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.check,
                  size: 40,
                  color: AppColors.reliveGreenLight,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                description,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.reliveGray600,
                ),
              ),
              const SizedBox(height: 32),
              ReliveBounceTap(
                onTap: onDoneTap,
                child: Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  decoration: BoxDecoration(
                    color: AppColors.relivePrimary,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    l10n.cleanDone,
                    style: const TextStyle(
                      color: AppColors.reliveWhite,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 端侧分析全屏扫描等待指示视图。
class CleanScanningWaitView extends StatelessWidget {
  /// 创建一个扫描等待视图。
  const CleanScanningWaitView({
    required this.progress,
    super.key,
    required this.onStopTap,
  });

  /// 扫描进度（0.0–1.0）。
  final double progress;

  /// 点击停止扫描时的回调。
  final VoidCallback onStopTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;

    return ColoredBox(
      color: colorScheme.surfaceContainerHighest,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              CircularProgressIndicator(
                color: colorScheme.onSurface,
                strokeWidth: 3,
              ),
              const SizedBox(height: 20),
              Text(
                l10n.cleanScanningWait,
                style: TextStyle(
                  color: colorScheme.onSurface,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.cleanScanningDescription,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.reliveGray600,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: 220,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: progress.clamp(0.0, 1.0),
                    minHeight: 6,
                    color: colorScheme.onSurface,
                    backgroundColor: AppColors.reliveGray200,
                  ),
                ),
              ),
              const SizedBox(height: 32),
              ReliveBounceTap(
                onTap: onStopTap,
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  decoration: BoxDecoration(
                    color: colorScheme.surface,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    l10n.cleanStop,
                    style: TextStyle(
                      color: colorScheme.onSurface,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 批量移入废纸篓二次确认弹窗。
class CleanConfirmTrashDialog extends StatelessWidget {
  /// 创建一个确认移入废纸篓弹窗。
  const CleanConfirmTrashDialog({
    required this.count,
    super.key,
    required this.onConfirm,
    required this.onDismiss,
  });

  /// 待删除照片张数。
  final int count;

  /// 点击确认删除回调。
  final VoidCallback onConfirm;

  /// 点击取消或关闭弹窗回调。
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;

    return AlertDialog(
      backgroundColor: colorScheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text(
        l10n.cleanConfirmDeleteTitle,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: colorScheme.onSurface,
        ),
      ),
      content: Text(
        l10n.cleanConfirmDeleteMsg(count),
        style: const TextStyle(
          fontSize: 14,
          color: AppColors.reliveGray600,
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: onDismiss,
          child: Text(
            l10n.cleanCancel,
            style: TextStyle(color: colorScheme.onSurface),
          ),
        ),
        FilledButton(
          onPressed: onConfirm,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.reliveRed600,
            foregroundColor: AppColors.reliveWhite,
          ),
          child: Text(l10n.cleanConfirm),
        ),
      ],
    );
  }
}
