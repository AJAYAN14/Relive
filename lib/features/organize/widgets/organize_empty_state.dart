import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/theme/app_colors.dart';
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
      duration: const Duration(milliseconds: 240),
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

  Future<void> _showReleaseConfirmation() async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.reliveWhite,
        title: Text(
          l10n.organizeReleaseDialogTitle,
          style: const TextStyle(color: AppColors.reliveBlack),
        ),
        content: Text(
          l10n.organizeReleaseDialogContent,
          style: TextStyle(
            color: AppColors.reliveBlack.withValues(alpha: 0.8),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              l10n.organizeCancel,
              style: const TextStyle(color: AppColors.reliveGray500),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              l10n.organizeConfirm,
              style: const TextStyle(color: AppColors.reliveBlack),
            ),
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
    await _leaveController.forward(from: 0.0);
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
    final size = MediaQuery.sizeOf(context);
    final isDone = _isTrulyDone;

    final folderLabel = widget.filterFolder == 'All'
        ? l10n.organizeFilterAll
        : widget.filterFolder;
    final monthLabel =
        widget.filterMonth != 'All' ? ' • ${widget.filterMonth}' : '';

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
              width: size.width * 0.85,
              height: size.height * 0.62,
              margin: const EdgeInsets.only(bottom: 48),
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
              decoration: BoxDecoration(
                color: AppColors.reliveWhite,
                borderRadius: BorderRadius.circular(24),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: AppColors.reliveBlack.withValues(alpha: 0.1),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Container(
                    width: 80,
                    height: 80,
                    decoration: const BoxDecoration(
                      color: AppColors.reliveGray100,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isDone
                          ? Icons.check_circle_outline_rounded
                          : Icons.refresh_rounded,
                      size: 36,
                      color: isDone
                          ? AppColors.reliveGreen500
                          : AppColors.reliveBlack.withValues(alpha: 0.4),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    isDone
                        ? l10n.organizeFilterCompletedTitle
                        : l10n.organizeEmptyStateTitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 24,
                      fontFamily: 'serif',
                      color: AppColors.reliveBlack.withValues(alpha: 0.85),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isDone
                        ? l10n.organizeFilterCompletedSubtitle(
                            '$folderLabel$monthLabel',
                          )
                        : (widget.remainingCount > 0
                            ? l10n.organizeReadyNextBatch(widget.remainingCount)
                            : l10n.organizeEmptyStateSubtitle),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.4,
                      color: AppColors.reliveBlack.withValues(alpha: 0.45),
                    ),
                  ),
                  const SizedBox(height: 32),
                  if (isDone) ...<Widget>[
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _showReleaseConfirmation,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.relivePrimary,
                          foregroundColor: AppColors.reliveWhite,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: _showReleasedNotice
                            ? Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: <Widget>[
                                  const Icon(Icons.check_rounded, size: 18),
                                  const SizedBox(width: 8),
                                  Text(l10n.organizeReleasedToast),
                                ],
                              )
                            : Text(l10n.organizeReleaseKeptButton),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: widget.onViewLikes,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.reliveBlack,
                          side: BorderSide(
                            color: AppColors.reliveBlack.withValues(alpha: 0.15),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: Text(l10n.organizeViewLikesButton),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: widget.onChangeFilter,
                      child: Text(
                        l10n.organizeChangeFilter,
                        style: const TextStyle(color: AppColors.reliveGray500),
                      ),
                    ),
                  ] else
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _handleContinue,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.relivePrimary,
                          foregroundColor: AppColors.reliveWhite,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: Text(l10n.organizeContinue),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        if (isDone)
          IgnorePointer(
            child: ReliveConfetti(
              intensity: widget.isFullAlbumDone ? 400 : 250,
              hapticsEnabled: widget.hapticsEnabled,
            ),
          ),
      ],
    );
  }
}
