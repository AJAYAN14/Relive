import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/ui/relive_button.dart';
import '../../../core/ui/relive_responsive_scaffold.dart';
import '../../../core/ui/relive_thumbnail.dart';
import '../clean_controller.dart';
import '../model/clean_models.dart';
import 'clean_shared_components.dart';

/// 低质量照片卡片堆栈式审查与滑动清理区域。
class LowQualitySection extends StatefulWidget {
  /// 创建一个低质量照片清理区域。
  const LowQualitySection({
    required this.controller,
    required this.lowQualityItems,
    required this.pendingTrashCount,
    required this.canUndo,
    required this.isScanning,
    required this.scanProgress,
    super.key,
    this.isHapticsEnabled = true,
  });

  /// 清理控制器。
  final CleanController controller;

  /// 待审查的低质照片列表。
  final List<LowQualityItem> lowQualityItems;

  /// 当前待移入废纸篓计数。
  final int pendingTrashCount;

  /// 是否允许撤销上一步操作。
  final bool canUndo;

  /// 是否正在扫描中。
  final bool isScanning;

  /// 扫描进度。
  final double scanProgress;

  /// 全局触觉反馈开关。
  final bool isHapticsEnabled;

  @override
  State<LowQualitySection> createState() => _LowQualitySectionState();
}

class _LowQualitySectionState extends State<LowQualitySection> {
  final GlobalKey<_DraggableLowQualityCardState> _topCardKey =
      GlobalKey<_DraggableLowQualityCardState>();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    if (widget.lowQualityItems.isEmpty) {
      if (widget.isScanning) {
        return CleanScanningWaitView(
          progress: widget.scanProgress,
          onStopTap: widget.controller.stopScan,
        );
      }
      return CleanEmptyStateView(
        title: l10n.cleanNoLowQualityFound,
        description: l10n.cleanLowQualityDoneDescription,
        pendingTrashCount: widget.pendingTrashCount,
        onTrashTap: () => widget.controller.setConfirmingDelete(true),
        onDoneTap: widget.controller.loadAndStartScan,
      );
    }

    final visibleItems =
        widget.lowQualityItems.take(3).toList(growable: false).reversed.toList();

    return ColoredBox(
      color: semantic.canvas,
      child: ReliveResponsiveContainer(
        maxWidth: AppBreakpoints.contentMaxWidth,
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          AppSpacing.md,
        ),
        child: Column(
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l10n.cleanTabLowQuality,
                        style: textTheme.titleMedium?.copyWith(
                          color: semantic.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.cleanItemsCount(widget.lowQualityItems.length),
                        style: AppTypography.tabular(
                          textTheme.bodySmall?.copyWith(
                            color: semantic.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.pendingTrashCount > 0) ...<Widget>[
                  const SizedBox(width: AppSpacing.xs),
                  CleanPendingTrashButton(
                    count: widget.pendingTrashCount,
                    onTap: () => widget.controller.setConfirmingDelete(true),
                  ),
                ],
              ],
            ),
            if (widget.isScanning) ...<Widget>[
              const SizedBox(height: AppSpacing.xs),
              ClipRRect(
                borderRadius: const BorderRadius.all(
                  Radius.circular(AppRadius.pill),
                ),
                child: LinearProgressIndicator(
                  value: widget.scanProgress.clamp(0.0, 1.0),
                  minHeight: 3,
                  color: semantic.accent,
                  backgroundColor: semantic.surfaceMuted,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final maxAvailableWidth =
                      math.min(constraints.maxWidth - 16, 380.0);
                  final maxAvailableHeight =
                      math.max(200.0, constraints.maxHeight - 24);
                  final cardWidth = math.min(
                    maxAvailableWidth,
                    maxAvailableHeight * (9 / 13.5),
                  );
                  final cardHeight = cardWidth * (13.5 / 9);

                  return Center(
                    child: SizedBox(
                      width: cardWidth,
                      height: cardHeight + 16,
                      child: Stack(
                        alignment: Alignment.center,
                        clipBehavior: Clip.none,
                        children: <Widget>[
                          for (var i = 0; i < visibleItems.length; i++)
                            _DraggableLowQualityCard(
                              key: i == visibleItems.length - 1
                                  ? _topCardKey
                                  : ValueKey<int>(visibleItems[i].item.id),
                              entry: visibleItems[i],
                              cardWidth: cardWidth,
                              cardHeight: cardHeight,
                              isTopCard: i == visibleItems.length - 1,
                              stackIndex: visibleItems.length - 1 - i,
                              isHapticsEnabled: widget.isHapticsEnabled,
                              controller: widget.controller,
                              onSwipeLeft: () => widget.controller
                                  .onLowQualitySwipe(
                                visibleItems[i],
                                wasDeleted: true,
                              ),
                              onSwipeKeep: () => widget.controller
                                  .onLowQualitySwipe(
                                visibleItems[i],
                                wasDeleted: false,
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: ReliveButton(
                      expandWidth: true,
                      backgroundColor: semantic.dangerSoft,
                      foregroundColor: semantic.onDangerSoft,
                      borderColor: semantic.danger.withValues(alpha: 0.25),
                      onTap: () {
                        final state = _topCardKey.currentState;
                        if (state != null) {
                          state.triggerFlyOut(wasDeleted: true);
                        } else {
                          widget.controller.onLowQualitySwipe(
                            widget.lowQualityItems.first,
                            wasDeleted: true,
                          );
                        }
                      },
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const Icon(Icons.delete_outline_rounded, size: 18),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              l10n.cleanDelete,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Semantics(
                    button: true,
                    enabled: widget.canUndo,
                    label: l10n.cleanUndo,
                    child: Tooltip(
                      message: l10n.cleanUndo,
                      child: Material(
                        color: widget.canUndo
                            ? semantic.surface
                            : semantic.surfaceMuted,
                        shape: CircleBorder(
                          side: BorderSide(color: semantic.borderSubtle),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: widget.canUndo
                              ? widget.controller.undoLastAction
                              : null,
                          child: SizedBox(
                            width: 48,
                            height: 48,
                            child: Icon(
                              Icons.replay_rounded,
                              size: 20,
                              color: widget.canUndo
                                  ? semantic.textPrimary
                                  : semantic.textMuted,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: ReliveButton(
                      expandWidth: true,
                      backgroundColor: semantic.successSoft,
                      foregroundColor: semantic.onSuccessSoft,
                      borderColor: semantic.success.withValues(alpha: 0.25),
                      onTap: () {
                        final state = _topCardKey.currentState;
                        if (state != null) {
                          state.triggerFlyOut(wasDeleted: false);
                        } else {
                          widget.controller.onLowQualitySwipe(
                            widget.lowQualityItems.first,
                            wasDeleted: false,
                          );
                        }
                      },
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const Icon(Icons.check_rounded, size: 18),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              l10n.cleanSkip,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DraggableLowQualityCard extends StatefulWidget {
  const _DraggableLowQualityCard({
    super.key,
    required this.entry,
    required this.cardWidth,
    required this.cardHeight,
    required this.isTopCard,
    required this.stackIndex,
    required this.isHapticsEnabled,
    required this.controller,
    required this.onSwipeLeft,
    required this.onSwipeKeep,
  });

  final LowQualityItem entry;
  final double cardWidth;
  final double cardHeight;
  final bool isTopCard;
  final int stackIndex;
  final bool isHapticsEnabled;
  final CleanController controller;
  final VoidCallback onSwipeLeft;
  final VoidCallback onSwipeKeep;

  @override
  State<_DraggableLowQualityCard> createState() =>
      _DraggableLowQualityCardState();
}

class _DraggableLowQualityCardState extends State<_DraggableLowQualityCard>
    with SingleTickerProviderStateMixin {
  static const double _swipeThreshold = 110.0;

  late final AnimationController _animController;
  Offset _offset = Offset.zero;
  Offset _animStartOffset = Offset.zero;
  Offset _animEndOffset = Offset.zero;
  bool _isFlyingOut = false;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: AppMotion.medium,
    )..addListener(() {
        setState(() {
          _offset = Offset.lerp(
            _animStartOffset,
            _animEndOffset,
            Curves.easeOutCubic.transform(_animController.value),
          )!;
        });
      });
  }

  @override
  void didUpdateWidget(covariant _DraggableLowQualityCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.entry.item.id != widget.entry.item.id) {
      _animController.stop();
      _offset = Offset.zero;
      _animStartOffset = Offset.zero;
      _animEndOffset = Offset.zero;
      _isFlyingOut = false;
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  String _reasonLabel(BuildContext context, LowQualityReason reason) {
    final l10n = context.l10n;
    return switch (reason) {
      LowQualityReason.blur => l10n.cleanReasonBlur,
      LowQualityReason.underexposed => l10n.cleanReasonUnderexposed,
      LowQualityReason.overexposed => l10n.cleanReasonOverexposed,
      LowQualityReason.smallFile => l10n.cleanReasonSmallFile,
      LowQualityReason.lowResolution => l10n.cleanReasonLowResolution,
      LowQualityReason.closedEyes => l10n.cleanReasonClosedEyes,
      LowQualityReason.solidColor => l10n.cleanReasonSolidColor,
    };
  }

  /// 执行向左侧（删除）或右侧（保留）滑出退场并触发对应回调。
  Future<void> triggerFlyOut({required bool wasDeleted}) async {
    if (_isFlyingOut || !widget.isTopCard || !mounted) {
      return;
    }
    _isFlyingOut = true;
    if (widget.isHapticsEnabled) {
      HapticFeedback.mediumImpact();
    }

    if (AppMotion.isReduced(context)) {
      if (wasDeleted) {
        widget.onSwipeLeft();
      } else {
        widget.onSwipeKeep();
      }
      return;
    }

    _animStartOffset = _offset;
    _animEndOffset = Offset(
      wasDeleted ? -(widget.cardWidth + 140) : (widget.cardWidth + 140),
      _offset.dy * 0.4,
    );
    _animController.duration = AppMotion.fast;
    await _animController.forward(from: 0.0);
    if (!mounted) {
      return;
    }
    if (wasDeleted) {
      widget.onSwipeLeft();
    } else {
      widget.onSwipeKeep();
    }
  }

  void _onPanEnd(DragEndDetails details) {
    if (!widget.isTopCard || _isFlyingOut) {
      return;
    }
    if (_offset.dx < -_swipeThreshold) {
      triggerFlyOut(wasDeleted: true);
      return;
    }
    if (_offset.dx > _swipeThreshold || _offset.dy < -_swipeThreshold) {
      triggerFlyOut(wasDeleted: false);
      return;
    }

    if (AppMotion.isReduced(context)) {
      setState(() => _offset = Offset.zero);
      return;
    }

    _animStartOffset = _offset;
    _animEndOffset = Offset.zero;
    final spring = SpringDescription.withDampingRatio(
      mass: 1.0,
      stiffness: 1500.0,
      ratio: 0.78,
    );
    _animController.duration = AppMotion.medium;
    _animController.animateWith(SpringSimulation(spring, 0.0, 1.0, 0.0));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final stackScale = 1.0 - widget.stackIndex * 0.04;
    final stackY = widget.stackIndex * 10.0;
    final swipeUpScale = _offset.dy < 0
        ? (1.0 + _offset.dy / 1000.0).clamp(0.92, 1.0)
        : 1.0;
    final rotationRad =
        (_offset.dx / 65.0).clamp(-10.0, 10.0) * 3.14159265 / 180;
    final scaleDuration = AppMotion.resolveDuration(context, AppMotion.fast);

    return RepaintBoundary(
      child: AnimatedScale(
        scale: stackScale * swipeUpScale,
        duration: scaleDuration,
        curve: AppMotion.standardCurve,
        child: Transform.translate(
          offset: Offset(_offset.dx, stackY + _offset.dy),
          child: Transform.rotate(
            angle: rotationRad,
            child: GestureDetector(
              onPanStart: (widget.isTopCard && !_isFlyingOut)
                  ? (_) => _animController.stop()
                  : null,
              onPanUpdate: (widget.isTopCard && !_isFlyingOut)
                  ? (details) {
                      setState(() => _offset += details.delta);
                    }
                  : null,
              onPanEnd: (widget.isTopCard && !_isFlyingOut) ? _onPanEnd : null,
              child: SizedBox(
                width: widget.cardWidth,
                height: widget.cardHeight,
                child: Material(
                  elevation: widget.isTopCard ? 6 : 2,
                  shadowColor: semantic.textPrimary.withValues(alpha: 0.14),
                  color: semantic.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: AppRadius.mdAll,
                    side: BorderSide(color: semantic.borderSubtle),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: <Widget>[
                      Container(
                        width: double.infinity,
                        color: semantic.warningSoft,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(
                              Icons.info_outline_rounded,
                              size: 16,
                              color: semantic.onWarningSoft,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                _reasonLabel(context, widget.entry.reason),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.labelLarge?.copyWith(
                                  color: semantic.onWarningSoft,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Stack(
                          fit: StackFit.expand,
                          children: <Widget>[
                            ReliveThumbnail(
                              cacheKey: 'clean_lq_${widget.entry.item.id}',
                              loader: () => widget.controller.loadThumbnail(
                                widget.entry.item,
                                width: 720,
                                height: 1080,
                              ),
                              cacheWidth: 720,
                            ),
                            if (_offset.dx < -32)
                              Positioned(
                                top: AppSpacing.md,
                                right: AppSpacing.md,
                                child: _StampBadge(
                                  label: l10n.cleanDelete,
                                  color: semantic.danger,
                                ),
                              )
                            else if (_offset.dx > 32 || _offset.dy < -32)
                              Positioned(
                                top: AppSpacing.md,
                                left: AppSpacing.md,
                                child: _StampBadge(
                                  label: l10n.cleanSkip,
                                  color: semantic.success,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StampBadge extends StatelessWidget {
  const _StampBadge({
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: semantic.surfaceElevated,
        borderRadius: const BorderRadius.all(Radius.circular(10)),
        border: Border.all(color: color, width: 2),
      ),
      child: Text(
        label,
        style: textTheme.labelLarge?.copyWith(
          color: color,
        ),
      ),
    );
  }
}
