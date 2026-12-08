import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/model/media_item.dart';
import '../../../core/model/swipe_direction.dart';
import '../../../core/model/undo_animation_target.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../organize_controller.dart';
import 'photo_card.dart';

/// 主整理流程卡片堆栈组件，支持三层叠放、平板尺寸收敛、手势与无障碍操作。
class OrganizeCardStack extends StatefulWidget {
  /// 创建一个相册整理卡片堆叠组件。
  const OrganizeCardStack({
    required this.items,
    required this.controller,
    required this.onSwipeLeft,
    required this.onSwipeRight,
    required this.onSwipeUp,
    super.key,
    this.undoAnimationTarget,
    this.animationToken = 0,
    this.isViewportActive = true,
    this.onDetail,
    this.onLongClick,
    this.onClearUndoAnimation,
    this.onDragOffsetChange,
    this.onGlobalDragEnd,
  });

  /// 当前整理批次队列。
  final List<MediaItem> items;

  /// 整理模块控制器。
  final OrganizeController controller;

  /// 撤销飞回目标参数。
  final UndoAnimationTarget? undoAnimationTarget;

  /// 批次入场动画令牌。
  final int animationToken;

  /// 当前卡片堆所在视口是否处于可见激活状态。
  final bool isViewportActive;

  /// 左滑删除回调。
  final ValueChanged<MediaItem> onSwipeLeft;

  /// 右滑喜欢回调。
  final ValueChanged<MediaItem> onSwipeRight;

  /// 上滑保留回调。
  final ValueChanged<MediaItem> onSwipeUp;

  /// 单击详情/放大回调。
  final ValueChanged<MediaItem>? onDetail;

  /// 长按卡片回调。
  final ValueChanged<MediaItem>? onLongClick;

  /// 撤销飞回结束清理回调。
  final VoidCallback? onClearUndoAnimation;

  /// 拖拽时同步上报当前位移和全局手指坐标。
  final void Function(Offset offset, Offset globalPosition)? onDragOffsetChange;

  /// 下滑松手时检验是否命中相册投放区。
  final Future<bool> Function(MediaItem item, Offset globalPosition)?
      onGlobalDragEnd;

  @override
  State<OrganizeCardStack> createState() => _OrganizeCardStackState();
}

class _OrganizeCardStackState extends State<OrganizeCardStack>
    with SingleTickerProviderStateMixin {
  static const List<double> _entryRotationSeeds = <double>[
    -0.22,
    0.16,
    -0.12,
    0.24,
    -0.18,
    0.14,
  ];

  late final AnimationController _entryController;
  int _playedToken = -1;
  bool _isEntryAnimating = false;
  Timer? _entryDelayTimer;
  bool _hasInitRun = false;

  @override
  void initState() {
    super.initState();
    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 780),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() {
            _isEntryAnimating = false;
          });
        }
      });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_hasInitRun) {
      _hasInitRun = true;
      _maybePlayEntryAnimation();
    }
  }

  @override
  void didUpdateWidget(covariant OrganizeCardStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animationToken != oldWidget.animationToken &&
        widget.items.isNotEmpty) {
      _maybePlayEntryAnimation();
    }
  }

  @override
  void dispose() {
    _entryDelayTimer?.cancel();
    _entryController.dispose();
    super.dispose();
  }

  void _maybePlayEntryAnimation() {
    if (widget.animationToken == _playedToken || widget.items.isEmpty) {
      return;
    }
    _playedToken = widget.animationToken;
    _entryDelayTimer?.cancel();

    if (AppMotion.isReduced(context)) {
      _entryController.value = 1.0;
      _isEntryAnimating = false;
      return;
    }

    setState(() {
      _isEntryAnimating = true;
    });
    _entryController.value = 0.0;
    _entryDelayTimer = Timer(const Duration(milliseconds: 160), () {
      if (!mounted) {
        return;
      }
      widget.controller.playStartSound();
      _entryController.forward(from: 0.0);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) {
      return const SizedBox.shrink();
    }

    final visibleItems = widget.items.take(3).toList(growable: false);
    final screenHeight = MediaQuery.sizeOf(context).height;

    return Align(
      alignment: const Alignment(0, -0.14),
      child: Stack(
        alignment: Alignment.center,
        children: List<Widget>.generate(visibleItems.length, (reverseIdx) {
          final index = visibleItems.length - 1 - reverseIdx;
          final item = visibleItems[index];
          final isTopCard = index == 0;

          final staggerStart = (index * 0.14).clamp(0.0, 0.5);
          final staggerEnd = (staggerStart + 0.58).clamp(0.1, 1.0);
          final curve = CurvedAnimation(
            parent: _entryController,
            curve: Interval(
              staggerStart,
              staggerEnd,
              curve: AppMotion.emphasizeCurve,
            ),
          );

          return AnimatedBuilder(
            key: ValueKey<int>(item.id),
            animation: curve,
            builder: (context, child) {
              final t = _isEntryAnimating ? curve.value : 1.0;
              final entryY = _isEntryAnimating ? (1.0 - t) * screenHeight : 0.0;
              final entryAngle = _isEntryAnimating
                  ? (1.0 - t) *
                      _entryRotationSeeds[index % _entryRotationSeeds.length]
                  : 0.0;
              return Transform.translate(
                offset: Offset(0, entryY),
                child: Transform.rotate(angle: entryAngle, child: child),
              );
            },
            child: _StackCardItem(
              item: item,
              stackIndex: index,
              isTopCard: isTopCard,
              isViewportActive: widget.isViewportActive,
              isEntryAnimating: _isEntryAnimating,
              controller: widget.controller,
              undoAnimationTarget:
                  isTopCard ? widget.undoAnimationTarget : null,
              onDragOffsetChange: isTopCard ? widget.onDragOffsetChange : null,
              onGlobalDragEnd: isTopCard ? widget.onGlobalDragEnd : null,
              onSwipeLeft: () {
                widget.onDragOffsetChange?.call(Offset.zero, Offset.zero);
                widget.onSwipeLeft(item);
              },
              onSwipeRight: () {
                widget.onDragOffsetChange?.call(Offset.zero, Offset.zero);
                widget.onSwipeRight(item);
              },
              onSwipeUp: () {
                widget.onDragOffsetChange?.call(Offset.zero, Offset.zero);
                widget.onSwipeUp(item);
              },
              onDetail: () => widget.onDetail?.call(item),
              onLongClick: () => widget.onLongClick?.call(item),
              onClearUndoAnimation: widget.onClearUndoAnimation,
            ),
          );
        }),
      ),
    );
  }
}

class _StackCardItem extends StatefulWidget {
  const _StackCardItem({
    required this.item,
    required this.stackIndex,
    required this.isTopCard,
    required this.isViewportActive,
    required this.isEntryAnimating,
    required this.controller,
    required this.onSwipeLeft,
    required this.onSwipeRight,
    required this.onSwipeUp,
    required this.onDetail,
    required this.onLongClick,
    this.undoAnimationTarget,
    this.onDragOffsetChange,
    this.onGlobalDragEnd,
    this.onClearUndoAnimation,
  });

  final MediaItem item;
  final int stackIndex;
  final bool isTopCard;
  final bool isViewportActive;
  final bool isEntryAnimating;
  final OrganizeController controller;
  final UndoAnimationTarget? undoAnimationTarget;
  final void Function(Offset offset, Offset globalPosition)? onDragOffsetChange;
  final Future<bool> Function(MediaItem item, Offset globalPosition)?
      onGlobalDragEnd;
  final VoidCallback onSwipeLeft;
  final VoidCallback onSwipeRight;
  final VoidCallback onSwipeUp;
  final VoidCallback onDetail;
  final VoidCallback onLongClick;
  final VoidCallback? onClearUndoAnimation;

  @override
  State<_StackCardItem> createState() => _StackCardItemState();
}

class _StackCardItemState extends State<_StackCardItem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  Offset _dragOffset = Offset.zero;
  Offset _lastGlobalPosition = Offset.zero;
  Animation<Offset>? _offsetAnim;
  Animation<double>? _alphaAnim;
  double _cardAlpha = 1.0;
  bool _isPressed = false;
  bool _isExpanded = false;
  bool _isExiting = false;
  int _lastUndoToken = -1;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: AppMotion.medium,
    )..addListener(() {
        if (!mounted) {
          return;
        }
        setState(() {
          if (_offsetAnim != null) {
            _dragOffset = _offsetAnim!.value;
          }
          if (_alphaAnim != null) {
            _cardAlpha = _alphaAnim!.value;
          }
        });
      });
    _checkUndoAnimation();
  }

  @override
  void didUpdateWidget(covariant _StackCardItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.item.id != oldWidget.item.id) {
      _dragOffset = Offset.zero;
      _cardAlpha = 1.0;
      _isExpanded = false;
      _isExiting = false;
      _isPressed = false;
    }
    _checkUndoAnimation();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _checkUndoAnimation() {
    final target = widget.undoAnimationTarget;
    if (!widget.isTopCard ||
        target == null ||
        target.itemId != widget.item.id ||
        target.token == _lastUndoToken) {
      return;
    }
    _lastUndoToken = target.token;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      if (AppMotion.isReduced(context)) {
        _dragOffset = Offset.zero;
        _cardAlpha = 1.0;
        widget.onClearUndoAnimation?.call();
        return;
      }
      final size = MediaQuery.sizeOf(context);
      final startOffset = switch (target.direction) {
        SwipeDirection.left => Offset(-size.width * 1.15, 0),
        SwipeDirection.right => Offset(size.width * 1.15, 0),
        SwipeDirection.up => Offset(0, -size.height * 1.15),
        SwipeDirection.down => Offset(0, size.height * 1.15),
      };
      _animController.duration = const Duration(milliseconds: 260);
      _offsetAnim = Tween<Offset>(
        begin: startOffset,
        end: Offset.zero,
      ).animate(
        CurvedAnimation(parent: _animController, curve: AppMotion.standardCurve),
      );
      _alphaAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _animController, curve: Curves.easeOut),
      );
      _animController.forward(from: 0.0).whenComplete(() {
        _offsetAnim = null;
        _alphaAnim = null;
        widget.onClearUndoAnimation?.call();
      });
    });
  }

  Future<void> _animateToRest() async {
    if (AppMotion.isReduced(context)) {
      setState(() => _dragOffset = Offset.zero);
      return;
    }
    _animController.duration = const Duration(milliseconds: 210);
    _offsetAnim = Tween<Offset>(
      begin: _dragOffset,
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _animController, curve: AppMotion.emphasizeCurve),
    );
    _alphaAnim = null;
    await _animController.forward(from: 0.0);
    _offsetAnim = null;
  }

  Future<void> _animateExitAndTrigger(
    Offset targetOffset,
    VoidCallback callback,
  ) async {
    if (_isExiting) {
      return;
    }
    _isExiting = true;
    if (widget.controller.isHapticsEnabled) {
      unawaited(HapticFeedback.mediumImpact());
    }
    if (AppMotion.isReduced(context)) {
      if (mounted) {
        callback();
      }
      return;
    }
    _animController.duration = const Duration(milliseconds: 190);
    _offsetAnim = Tween<Offset>(
      begin: _dragOffset,
      end: targetOffset,
    ).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeInCubic),
    );
    _alphaAnim = null;
    await _animController.forward(from: 0.0);
    _offsetAnim = null;
    if (mounted) {
      callback();
    }
  }

  Future<void> _handlePanEnd(DragEndDetails details) async {
    if (!widget.isTopCard || _isExpanded || _isExiting) {
      return;
    }
    setState(() {
      _isPressed = false;
    });
    widget.onDragOffsetChange?.call(Offset.zero, Offset.zero);

    final velocity = details.velocity.pixelsPerSecond;
    final size = MediaQuery.sizeOf(context);
    const distanceThreshold = 90.0;

    if (_dragOffset.dy > 48 && widget.onGlobalDragEnd != null) {
      final handled = await widget.onGlobalDragEnd!(
        widget.item,
        _lastGlobalPosition,
      );
      if (handled) {
        return;
      }
    }

    if (_dragOffset.dx < -distanceThreshold || velocity.dx < -700) {
      await _animateExitAndTrigger(
        Offset(-size.width * 1.4, _dragOffset.dy),
        widget.onSwipeLeft,
      );
      return;
    }

    if (_dragOffset.dx > distanceThreshold || velocity.dx > 700) {
      await _animateExitAndTrigger(
        Offset(size.width * 1.4, _dragOffset.dy),
        widget.onSwipeRight,
      );
      return;
    }

    if (_dragOffset.dy < -distanceThreshold ||
        (velocity.dy < -650 && _dragOffset.dy < 0)) {
      await _animateExitAndTrigger(
        Offset(_dragOffset.dx, -size.height * 1.4),
        widget.onSwipeUp,
      );
      return;
    }

    await _animateToRest();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = context.semanticColors;
    final size = MediaQuery.sizeOf(context);
    final padding = MediaQuery.paddingOf(context);
    final safeVertical = padding.top + padding.bottom;
    final cardWidth = math.min(size.width * 0.86, AppBreakpoints.cardMaxWidth);
    final availableCardHeight = math.max(240.0, size.height - safeVertical - 210);
    final cardHeight = math.min(
      math.min(size.height * 0.60, AppBreakpoints.cardMaxHeight),
      availableCardHeight,
    );

    final effectiveStackIndex = widget.stackIndex.clamp(0, 2);
    final stackScale = 1.0 - (effectiveStackIndex * 0.04);
    final stackYOffset = effectiveStackIndex * 14.0;
    final dynamicScale = _dragOffset.dy < 0
        ? (1.0 + (_dragOffset.dy / 1200.0)).clamp(0.92, 1.0)
        : 1.0;
    final pressScale = _isPressed && !AppMotion.isReduced(context) ? 0.97 : 1.0;
    final scaleDuration = AppMotion.resolveDuration(context, AppMotion.fast);

    final cardWidget = AnimatedScale(
      scale: stackScale * dynamicScale * pressScale,
      duration: scaleDuration,
      curve: AppMotion.standardCurve,
      child: Transform.translate(
        offset: Offset(_dragOffset.dx, _dragOffset.dy + stackYOffset),
        child: Opacity(
          opacity: _cardAlpha,
          child: SizedBox(
            width: cardWidth,
            height: cardHeight,
            child: GestureDetector(
              onTap: widget.isTopCard && !_isExpanded ? widget.onDetail : null,
              onLongPress:
                  widget.isTopCard && !_isExpanded ? widget.onLongClick : null,
              onPanStart: (!widget.isTopCard ||
                      _isExpanded ||
                      widget.isEntryAnimating ||
                      _isExiting)
                  ? null
                  : (details) {
                      _animController.stop();
                      _lastGlobalPosition = details.globalPosition;
                      setState(() {
                        _isPressed = true;
                      });
                    },
              onPanUpdate: (!widget.isTopCard ||
                      _isExpanded ||
                      widget.isEntryAnimating ||
                      _isExiting)
                  ? null
                  : (details) {
                      _lastGlobalPosition = details.globalPosition;
                      setState(() {
                        _dragOffset += details.delta;
                      });
                      widget.onDragOffsetChange?.call(
                        _dragOffset,
                        details.globalPosition,
                      );
                    },
              onPanEnd: _handlePanEnd,
              onPanCancel: () {
                setState(() {
                  _isPressed = false;
                });
                widget.onDragOffsetChange?.call(Offset.zero, Offset.zero);
                _animateToRest();
              },
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: AppRadius.mdAll,
                  border: Border.all(
                    color: semantic.borderSubtle,
                    width: 1,
                  ),
                  boxShadow: widget.stackIndex > 2
                      ? const <BoxShadow>[]
                      : <BoxShadow>[
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.14),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    PhotoCard(
                      item: widget.item,
                      controller: widget.controller,
                      isTopCard: widget.isTopCard,
                      isViewportActive: widget.isViewportActive,
                      isExpanded: _isExpanded,
                      onToggleExpand: () {
                        setState(() {
                          _isExpanded = !_isExpanded;
                        });
                      },
                    ),
                    if (widget.isTopCard && !_isExpanded)
                      _ActionBadgeLayer(dragOffset: _dragOffset),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (!widget.isTopCard) {
      return cardWidget;
    }

    return Semantics(
      label: widget.item.displayName,
      customSemanticsActions: <CustomSemanticsAction, VoidCallback>{
        CustomSemanticsAction(label: l10n.organizeLike): widget.onSwipeRight,
        CustomSemanticsAction(label: l10n.organizeTrash): widget.onSwipeLeft,
        CustomSemanticsAction(label: l10n.organizeKeep): widget.onSwipeUp,
        CustomSemanticsAction(label: l10n.organizeActionInfo): () {
          setState(() {
            _isExpanded = !_isExpanded;
          });
        },
      },
      child: cardWidget,
    );
  }
}

class _ActionBadgeLayer extends StatelessWidget {
  const _ActionBadgeLayer({required this.dragOffset});

  final Offset dragOffset;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = context.semanticColors;
    const badgeThreshold = 20.0;

    if (dragOffset.dx > badgeThreshold &&
        dragOffset.dx.abs() >= dragOffset.dy.abs()) {
      return _ActionBadge(
        text: l10n.organizeLike,
        icon: Icons.favorite_rounded,
        tintColor: semantic.accent,
      );
    }
    if (dragOffset.dx < -badgeThreshold &&
        dragOffset.dx.abs() >= dragOffset.dy.abs()) {
      return _ActionBadge(
        text: l10n.organizeTrash,
        icon: Icons.delete_outline_rounded,
        tintColor: semantic.danger,
      );
    }
    if (dragOffset.dy < -badgeThreshold &&
        dragOffset.dy.abs() > dragOffset.dx.abs()) {
      return _ActionBadge(
        text: l10n.organizeKeep,
        icon: Icons.arrow_upward_rounded,
        tintColor: semantic.info,
      );
    }
    return const SizedBox.shrink();
  }
}

class _ActionBadge extends StatelessWidget {
  const _ActionBadge({
    required this.text,
    required this.icon,
    required this.tintColor,
  });

  final String text;
  final IconData icon;
  final Color tintColor;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    return Align(
      alignment: Alignment.topRight,
      child: Padding(
        padding: const EdgeInsets.only(right: AppSpacing.xl),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            color: semantic.surfaceElevated.withValues(alpha: 0.96),
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(AppRadius.sm),
            ),
            border: Border.all(color: tintColor, width: 2),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, color: tintColor, size: 20),
              const SizedBox(width: AppSpacing.xs),
              Text(
                text,
                style: textTheme.titleSmall?.copyWith(
                  color: tintColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 主整理区域边缘手势方向光晕指示叠层。
class EdgeGlowEffects extends StatelessWidget {
  /// 创建一个方向边缘光晕指示层。
  const EdgeGlowEffects({
    required this.offset,
    required this.isUndoAnimating,
    super.key,
  });

  /// 当前顶部卡片拖拽位移。
  final Offset offset;

  /// 是否正在执行撤销飞回动画。
  final bool isUndoAnimating;

  @override
  Widget build(BuildContext context) {
    if (offset == Offset.zero || isUndoAnimating) {
      return const SizedBox.shrink();
    }
    final semantic = context.semanticColors;
    const threshold = 110.0;
    const maxOpacity = 0.42;
    final absX = offset.dx.abs();
    final absY = offset.dy.abs();

    if (absX >= absY && offset.dx > 0) {
      final t = (absX / (threshold * 2)).clamp(0.0, 1.0);
      final opacity = t * t * (3 - 2 * t) * maxOpacity;
      return IgnorePointer(
        child: Align(
          alignment: Alignment.centerRight,
          child: FractionallySizedBox(
            widthFactor: 0.65,
            heightFactor: 1,
            child: Opacity(
              opacity: opacity,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: <Color>[
                      Colors.transparent,
                      semantic.accent.withValues(alpha: 0.85),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    if (absX >= absY && offset.dx < 0) {
      final t = (absX / (threshold * 2)).clamp(0.0, 1.0);
      final opacity = t * t * (3 - 2 * t) * maxOpacity;
      return IgnorePointer(
        child: Align(
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: 0.65,
            heightFactor: 1,
            child: Opacity(
              opacity: opacity,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: <Color>[
                      semantic.danger.withValues(alpha: 0.85),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    if (absY > absX && offset.dy < 0) {
      final t = (absY / (threshold * 2)).clamp(0.0, 1.0);
      final opacity = t * t * (3 - 2 * t) * maxOpacity;
      return IgnorePointer(
        child: Align(
          alignment: Alignment.topCenter,
          child: FractionallySizedBox(
            widthFactor: 1,
            heightFactor: 0.35,
            child: Opacity(
              opacity: opacity,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: <Color>[
                      semantic.info,
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return const SizedBox.shrink();
  }
}
