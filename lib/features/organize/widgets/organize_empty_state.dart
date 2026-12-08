import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../core/ui/relive_button.dart';
import '../../../core/ui/relive_confetti.dart';

/// 整理批次完成或当前条件空队列卡片状态视图。
class OrganizeEmptyState extends StatefulWidget {
  /// 创建一个整理完成/空队列状态卡片。
  const OrganizeEmptyState({
    required this.onRestart,
    required this.onReleaseKept,
    required this.onViewLikes,
    required this.onChangeFilter,
    super.key,
    this.filterFolder = 'All',
    this.filterType = 'All',
    this.filterMonth = 'All',
    this.remainingCount = 0,
    this.isFullAlbumDone = false,
    this.hapticsEnabled = true,
    this.onCelebrate,
  });

  /// 点击“继续整理”触发加载下一批回调。
  final VoidCallback onRestart;

  /// 点击“释放保留照片”确认回调。
  final Future<void> Function() onReleaseKept;

  /// 点击“查看喜欢”跳转回调。
  final VoidCallback onViewLikes;

  /// 点击“更改筛选条件”回调。
  final VoidCallback onChangeFilter;

  /// 当前文件夹过滤值。
  final String filterFolder;

  /// 当前媒体类型过滤值。
  final String filterType;

  /// 当前月份过滤值。
  final String filterMonth;

  /// 尚未整理处理的剩余照片数。
  final int remainingCount;

  /// 整个相册是否已全部整理完成。
  final bool isFullAlbumDone;

  /// 是否允许触觉反馈。
  final bool hapticsEnabled;

  /// 进入完成撒花态时触发回调（播放提示音效）。
  final VoidCallback? onCelebrate;

  @override
  State<OrganizeEmptyState> createState() => _OrganizeEmptyStateState();
}

class _OrganizeEmptyStateState extends State<OrganizeEmptyState>
    with SingleTickerProviderStateMixin {
  late final AnimationController _leaveController;
  bool _isLeaving = false;
  bool _showReleasedNotice = false;
  Timer? _releasedNoticeTimer;

  bool get _isFilterActive =>
      widget.filterFolder != 'All' ||
      widget.filterType != 'All' ||
      widget.filterMonth != 'All';

  bool get _isTrulyDone =>
      widget.isFullAlbumDone || (_isFilterActive && widget.remainingCount == 0);

  @override
  void initState() {
    super.initState();
    _leaveController = AnimationController(
      vsync: this,
      duration: AppMotion.medium,
    );
    if (_isTrulyDone) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        widget.onCelebrate?.call();
      });
    }
  }

  @override
  void didUpdateWidget(covariant OrganizeEmptyState oldWidget) {
    super.didUpdateWidget(oldWidget);
    final wasDone = oldWidget.isFullAlbumDone ||
        ((oldWidget.filterFolder != 'All' ||
                oldWidget.filterType != 'All' ||
                oldWidget.filterMonth != 'All') &&
            oldWidget.remainingCount == 0);
    if (_isTrulyDone && !wasDone) {
      widget.onCelebrate?.call();
    }
  }

  @override
  void dispose() {
    _releasedNoticeTimer?.cancel();
    _leaveController.dispose();
    super.dispose();
  }

  String _formatMonthLabel(BuildContext context, String monthKey) {
    if (monthKey == 'All') {
      return '';
    }
    final parts = monthKey.split('-');
    if (parts.length != 2) {
      return ' · $monthKey';
    }
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    if (year == null || month == null) {
      return ' · $monthKey';
    }
    final localeName = Localizations.localeOf(context).toLanguageTag();
    return ' · ${DateFormat.yMMM(localeName).format(DateTime(year, month))}';
  }

  Future<void> _showReleaseConfirmation() async {
    final l10n = context.l10n;
    final semantic = context.semanticColors;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.organizeReleaseDialogTitle),
        content: Text(l10n.organizeReleaseDialogContent),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              l10n.organizeCancel,
              style: TextStyle(color: semantic.textSecondary),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: semantic.accent,
              foregroundColor: semantic.onAccent,
            ),
            child: Text(l10n.organizeConfirm),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await widget.onReleaseKept();
      if (!mounted) {
        return;
      }
      setState(() {
        _showReleasedNotice = true;
      });
      _releasedNoticeTimer?.cancel();
      _releasedNoticeTimer = Timer(const Duration(seconds: 2), () {
        if (mounted) {
          setState(() {
            _showReleasedNotice = false;
          });
        }
      });
    }
  }

  Future<void> _handleContinue() async {
    if (_isLeaving) {
      return;
    }
    setState(() {
      _isLeaving = true;
    });
    if (!AppMotion.isReduced(context)) {
      await _leaveController.forward(from: 0.0);
    }
    if (!mounted) {
      return;
    }
    widget.onRestart();
    _leaveController.reset();
    _isLeaving = false;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final size = MediaQuery.sizeOf(context);
    final padding = MediaQuery.paddingOf(context);
    final isDone = _isTrulyDone;

    final cardWidth = math.min(size.width * 0.86, AppBreakpoints.cardMaxWidth);
    final maxAllowedHeight =
        math.max(260.0, size.height - padding.top - padding.bottom - 200);
    final cardHeight = math.min(
      math.min(size.height * 0.60, AppBreakpoints.cardMaxHeight),
      maxAllowedHeight,
    );

    final folderLabel = widget.filterFolder == 'All'
        ? l10n.organizeFilterAll
        : widget.filterFolder;
    final monthLabel = _formatMonthLabel(context, widget.filterMonth);

    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        Center(
          child: AnimatedBuilder(
            animation: _leaveController,
            builder: (context, child) {
              final dy = -size.height * _leaveController.value;
              final alpha = 1.0 - _leaveController.value;
              return Transform.translate(
                offset: Offset(0, dy),
                child: Opacity(opacity: alpha, child: child),
              );
            },
            child: Container(
              width: cardWidth,
              height: cardHeight,
              margin: const EdgeInsets.only(bottom: AppSpacing.xl),
              decoration: BoxDecoration(
                color: semantic.surface,
                borderRadius: AppRadius.mdAll,
                border: Border.all(color: semantic.borderSubtle),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xl,
                      vertical: AppSpacing.xl,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: math.max(
                          0,
                          constraints.maxHeight - AppSpacing.xl * 2,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              color: isDone
                                  ? semantic.successSoft
                                  : semantic.surfaceMuted,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              isDone
                                  ? Icons.check_circle_outline_rounded
                                  : Icons.refresh_rounded,
                              size: 34,
                              color: isDone
                                  ? semantic.onSuccessSoft
                                  : semantic.textSecondary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Text(
                            isDone
                                ? l10n.organizeFilterCompletedTitle
                                : l10n.organizeEmptyStateTitle,
                            textAlign: TextAlign.center,
                            style: textTheme.headlineSmall?.copyWith(
                              color: semantic.textPrimary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            isDone
                                ? l10n.organizeFilterCompletedSubtitle(
                                    '$folderLabel$monthLabel',
                                  )
                                : (widget.remainingCount > 0
                                    ? l10n.organizeReadyNextBatch(
                                        widget.remainingCount,
                                      )
                                    : l10n.organizeEmptyStateSubtitle),
                            textAlign: TextAlign.center,
                            style: textTheme.bodyMedium?.copyWith(
                              color: semantic.textSecondary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xl),
                          if (isDone) ...<Widget>[
                            ReliveButton(
                              isPrimary: true,
                              expandWidth: true,
                              onTap: _showReleaseConfirmation,
                              child: _showReleasedNotice
                                  ? Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: <Widget>[
                                        const Icon(
                                          Icons.check_rounded,
                                          size: 18,
                                        ),
                                        const SizedBox(width: AppSpacing.xs),
                                        Flexible(
                                          child: Text(
                                            l10n.organizeReleasedToast,
                                          ),
                                        ),
                                      ],
                                    )
                                  : Text(l10n.organizeReleaseKeptButton),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            ReliveButton(
                              backgroundColor: semantic.surfaceMuted,
                              foregroundColor: semantic.textPrimary,
                              borderColor: semantic.borderSubtle,
                              expandWidth: true,
                              onTap: widget.onViewLikes,
                              child: Text(l10n.organizeViewLikesButton),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            TextButton(
                              onPressed: widget.onChangeFilter,
                              child: Text(
                                l10n.organizeChangeFilter,
                                style: TextStyle(color: semantic.textSecondary),
                              ),
                            ),
                          ] else
                            ReliveButton(
                              isPrimary: true,
                              expandWidth: true,
                              onTap: _handleContinue,
                              child: Text(l10n.organizeContinue),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        if (isDone)
          IgnorePointer(
            child: ReliveConfetti(
              intensity: widget.isFullAlbumDone ? 300 : 180,
              hapticsEnabled: widget.hapticsEnabled,
            ),
          ),
      ],
    );
  }
}
