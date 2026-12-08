import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/relive_bounce_tap.dart';
import '../../../core/ui/relive_thumbnail.dart';
import '../clean_controller.dart';
import '../model/clean_models.dart';
import 'clean_shared_components.dart';

/// 低质量照片卡片堆栈式审查与滑动清理区域。
class LowQualitySection extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;

    if (lowQualityItems.isEmpty) {
      if (isScanning) {
        return CleanScanningWaitView(
          progress: scanProgress,
          onStopTap: controller.stopScan,
        );
      }
      return CleanEmptyStateView(
        title: l10n.cleanNoLowQualityFound,
        description: l10n.cleanLowQualityDoneDescription,
        onDoneTap: controller.loadAndStartScan,
      );
    }

    final visibleItems =
        lowQualityItems.take(3).toList(growable: false).reversed.toList();

    return ColoredBox(
      color: colorScheme.surfaceContainerHighest,
      child: Stack(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Column(
              children: <Widget>[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          l10n.cleanTabLowQuality,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        Text(
                          l10n.cleanItemsCount(lowQualityItems.length),
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.reliveGray600,
                          ),
                        ),
                      ],
                    ),
                    if (pendingTrashCount > 0)
                      ReliveBounceTap(
                        onTap: () => controller.setConfirmingDelete(true),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.reliveRed50,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: AppColors.reliveRed200,
                              width: 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              const Icon(
                                Icons.delete_outline,
                                size: 16,
                                color: AppColors.reliveRed600,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                l10n.cleanPendingTrashCount(pendingTrashCount),
                                style: const TextStyle(
                                  color: AppColors.reliveRed600,
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                if (isScanning) ...<Widget>[
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: scanProgress.clamp(0.0, 1.0),
                      minHeight: 3,
                      color: colorScheme.onSurface,
                      backgroundColor: AppColors.reliveGray200,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Positioned.fill(
            child: Align(
              alignment: const Alignment(0, -0.05),
              child: Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  for (var i = 0; i < visibleItems.length; i++)
                    _DraggableLowQualityCard(
                      key: ValueKey<int>(visibleItems[i].item.id),
                      entry: visibleItems[i],
                      isTopCard: i == visibleItems.length - 1,
                      stackIndex: visibleItems.length - 1 - i,
                      isHapticsEnabled: isHapticsEnabled,
                      controller: controller,
                      onSwipeLeft: () => controller.onLowQualitySwipe(
                        visibleItems[i],
                        wasDeleted: true,
                      ),
                      onSwipeKeep: () => controller.onLowQualitySwipe(
                        visibleItems[i],
                        wasDeleted: false,
                      ),
                    ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 24,
            child: Center(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: canUndo
                    ? ReliveBounceTap(
                        key: const ValueKey<String>('clean_undo_btn'),
                        onTap: controller.undoLastAction,
                        child: Material(
                          color: colorScheme.surface,
                          elevation: 3,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                            side: const BorderSide(
                              color: AppColors.reliveGray200,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 8,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Icon(
                                  Icons.replay,
                                  size: 16,
                                  color: colorScheme.onSurface,
                                  semanticLabel: l10n.cleanUndo,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  l10n.cleanUndo,
                                  style: TextStyle(
                                    color: colorScheme.onSurface,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DraggableLowQualityCard extends StatefulWidget {
  const _DraggableLowQualityCard({
    super.key,
    required this.entry,
    required this.isTopCard,
    required this.stackIndex,
    required this.isHapticsEnabled,
    required this.controller,
    required this.onSwipeLeft,
    required this.onSwipeKeep,
  });

  final LowQualityItem entry;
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
  static const double _swipeThreshold = 120.0;

  late final AnimationController _resetController;
  Offset _offset = Offset.zero;
  Offset _dragStartOffset = Offset.zero;

  @override
  void initState() {
    super.initState();
    _resetController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    )..addListener(() {
        setState(() {
          _offset = Offset.lerp(
            _dragStartOffset,
            Offset.zero,
            _resetController.value,
          )!;
        });
      });
  }

  @override
  void dispose() {
    _resetController.dispose();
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

  void _onPanEnd(DragEndDetails details) {
    if (!widget.isTopCard) {
      return;
    }
    if (_offset.dx < -_swipeThreshold) {
      if (widget.isHapticsEnabled) {
        HapticFeedback.mediumImpact();
      }
      widget.onSwipeLeft();
      return;
    }
    if (_offset.dx > _swipeThreshold || _offset.dy < -_swipeThreshold) {
      if (widget.isHapticsEnabled) {
        HapticFeedback.mediumImpact();
      }
      widget.onSwipeKeep();
      return;
    }

    _dragStartOffset = _offset;
    final spring = SpringDescription.withDampingRatio(
      mass: 1.0,
      stiffness: 1500.0,
      ratio: 0.75,
    );
    _resetController.animateWith(SpringSimulation(spring, 0.0, 1.0, 0.0));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;
    final stackScale = 1.0 - widget.stackIndex * 0.04;
    final stackY = widget.stackIndex * 14.0;
    final swipeUpScale = _offset.dy < 0
        ? (1.0 + _offset.dy / 1000.0).clamp(0.9, 1.0)
        : 1.0;
    final rotationRad = (_offset.dx / 60.0).clamp(-10.0, 10.0) * 3.14159265 / 180;
    final screenWidth = MediaQuery.sizeOf(context).width;

    return RepaintBoundary(
      child: AnimatedScale(
        scale: stackScale * swipeUpScale,
        duration: const Duration(milliseconds: 180),
        child: Transform.translate(
          offset: Offset(_offset.dx, stackY + _offset.dy),
          child: Transform.rotate(
            angle: rotationRad,
            child: GestureDetector(
              onPanStart: widget.isTopCard
                  ? (_) => _resetController.stop()
                  : null,
              onPanUpdate: widget.isTopCard
                  ? (details) {
                      setState(() => _offset += details.delta);
                    }
                  : null,
              onPanEnd: widget.isTopCard ? _onPanEnd : null,
              child: SizedBox(
                width: screenWidth * 0.85,
                child: AspectRatio(
                  aspectRatio: 9 / 14,
                  child: Material(
                    elevation: 10,
                    color: colorScheme.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: <Widget>[
                        Container(
                          width: double.infinity,
                          color: AppColors.reliveRed50,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          alignment: Alignment.center,
                          child: Text(
                            _reasonLabel(context, widget.entry.reason),
                            style: const TextStyle(
                              color: AppColors.reliveRed600,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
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
                                borderRadius: const BorderRadius.vertical(
                                  bottom: Radius.circular(24),
                                ),
                              ),
                              if (_offset.dx < -36)
                                Positioned(
                                  top: 16,
                                  right: 20,
                                  child: _StampBadge(
                                    label: l10n.cleanDelete,
                                    color: AppColors.reliveRed500,
                                  ),
                                )
                              else if (_offset.dx > 36 || _offset.dy < -36)
                                Positioned(
                                  top: 16,
                                  right: 20,
                                  child: _StampBadge(
                                    label: l10n.cleanSkip,
                                    color: AppColors.reliveBlue500,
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.reliveWhite,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color, width: 2),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 14,
          color: color,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
