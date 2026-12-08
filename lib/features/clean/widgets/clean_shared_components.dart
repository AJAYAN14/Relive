import 'package:flutter/material.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/ui/relive_button.dart';
import '../../../core/ui/relive_responsive_scaffold.dart';

/// 清理模块通用空状态展示视图。
class CleanEmptyStateView extends StatelessWidget {
  /// 创建一个清理空状态视图。
  const CleanEmptyStateView({
    required this.title,
    required this.description,
    super.key,
    this.pendingTrashCount = 0,
    this.onTrashTap,
    required this.onDoneTap,
  });

  /// 空状态主标题。
  final String title;

  /// 空状态说明文字。
  final String description;

  /// 当前待清理废纸篓中的照片数量。
  final int pendingTrashCount;

  /// 点击确认清理待删照片时的回调。
  final VoidCallback? onTrashTap;

  /// 点击完成或重新扫描按钮时的回调。
  final VoidCallback onDoneTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    return ColoredBox(
      color: semantic.canvas,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
          child: ReliveResponsiveContainer(
            maxWidth: AppBreakpoints.modalMaxWidth,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: semantic.successSoft,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.check_rounded,
                    size: 40,
                    color: semantic.success,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: textTheme.titleLarge?.copyWith(
                    color: semantic.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  description,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: semantic.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                if (pendingTrashCount > 0 && onTrashTap != null) ...<Widget>[
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 320),
                    child: ReliveButton(
                      backgroundColor: semantic.danger,
                      foregroundColor: semantic.onAccent,
                      expandWidth: true,
                      onTap: onTrashTap!,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const Icon(Icons.delete_outline_rounded, size: 18),
                          const SizedBox(width: AppSpacing.xs),
                          Text(
                            '${l10n.cleanTrashButton} ($pendingTrashCount)',
                            style: AppTypography.tabular(
                              textTheme.labelLarge?.copyWith(
                                color: semantic.onAccent,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 320),
                    child: ReliveButton(
                      expandWidth: true,
                      onTap: onDoneTap,
                      child: Text(l10n.cleanDone),
                    ),
                  ),
                ] else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 280),
                    child: ReliveButton(
                      isPrimary: true,
                      expandWidth: true,
                      onTap: onDoneTap,
                      child: Text(l10n.cleanDone),
                    ),
                  ),
              ],
            ),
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
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final clamped = progress.clamp(0.0, 1.0);
    final percent = (clamped * 100).round();

    return ColoredBox(
      color: semantic.canvas,
      child: Center(
        child: ReliveResponsiveContainer(
          maxWidth: AppBreakpoints.modalMaxWidth,
          alignment: Alignment.center,
          heightFactor: 1.0,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          child: Semantics(
            liveRegion: true,
            label: '${l10n.cleanScanningWait} $percent%',
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                CircularProgressIndicator(
                  color: semantic.accent,
                  strokeWidth: 3,
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  l10n.cleanScanningWait,
                  textAlign: TextAlign.center,
                  style: textTheme.titleMedium?.copyWith(
                    color: semantic.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l10n.cleanScanningDescription,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: semantic.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 260),
                  child: Column(
                    children: <Widget>[
                      ClipRRect(
                        borderRadius: const BorderRadius.all(
                          Radius.circular(AppRadius.pill),
                        ),
                        child: LinearProgressIndicator(
                          value: clamped,
                          minHeight: 6,
                          color: semantic.accent,
                          backgroundColor: semantic.surfaceMuted,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        '$percent%',
                        style: AppTypography.tabular(
                          textTheme.labelMedium?.copyWith(
                            color: semantic.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                ReliveButton(
                  onTap: onStopTap,
                  child: Text(l10n.cleanStop),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 清理模块待删计数触发按钮芯片。
class CleanPendingTrashButton extends StatelessWidget {
  /// 创建一个待清理确认芯片按钮。
  const CleanPendingTrashButton({
    required this.count,
    required this.onTap,
    super.key,
  });

  /// 当前待清理数量。
  final int count;

  /// 点击触发确认弹窗。
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    return Semantics(
      button: true,
      label: '${l10n.cleanTrashButton} $count',
      child: Material(
        color: semantic.dangerSoft,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(Radius.circular(AppRadius.pill)),
          side: BorderSide(
            color: semantic.danger.withValues(alpha: 0.35),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    Icons.delete_outline_rounded,
                    size: 16,
                    color: semantic.onDangerSoft,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${l10n.cleanTrashButton} (${l10n.cleanPendingTrashCount(count)})',
                    style: AppTypography.tabular(
                      textTheme.labelLarge?.copyWith(
                        color: semantic.onDangerSoft,
                      ),
                    ),
                  ),
                ],
              ),
            ),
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
    this.isDeleting = false,
    required this.onConfirm,
    required this.onDismiss,
  });

  /// 待删除照片张数。
  final int count;

  /// 是否正在执行删除操作。
  final bool isDeleting;

  /// 点击确认删除回调。
  final VoidCallback onConfirm;

  /// 点击取消或关闭弹窗回调。
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    return AlertDialog(
      backgroundColor: semantic.surfaceElevated,
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
      title: Text(
        l10n.cleanConfirmDeleteTitle,
        style: textTheme.titleMedium?.copyWith(
          color: semantic.textPrimary,
        ),
      ),
      content: Text(
        l10n.cleanConfirmDeleteMsg(count),
        style: textTheme.bodyMedium?.copyWith(
          color: semantic.textSecondary,
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: isDeleting ? null : onDismiss,
          child: Text(
            l10n.cleanCancel,
            style: TextStyle(color: semantic.textSecondary),
          ),
        ),
        FilledButton(
          onPressed: isDeleting ? null : onConfirm,
          style: FilledButton.styleFrom(
            backgroundColor: semantic.danger,
            foregroundColor: semantic.onAccent,
          ),
          child: isDeleting
              ? SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: semantic.onAccent,
                  ),
                )
              : Text(l10n.cleanConfirm),
        ),
      ],
    );
  }
}
