import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/model/media_item.dart';
import '../../../core/model/swipe_direction.dart';
import '../../../core/model/undo_action.dart';
import '../../../core/model/undo_animation_target.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/relive_bounce_tap.dart';
import '../../../core/ui/relive_staggered_reveal.dart';
import '../organize_controller.dart';
import 'organize_card_stack.dart';

class _MonthGroupBucket {
  const _MonthGroupBucket({
    required this.monthKey,
    required this.items,
  });

  final String monthKey;
  final List<MediaItem> items;
}

class _YearGroupSection {
  const _YearGroupSection({
    required this.year,
    required this.months,
  });

  final String year;
  final List<_MonthGroupBucket> months;
}

/// 按年份与月份聚类的 12 阶色块整理概览视图。
class MonthlyListView extends StatefulWidget {
  /// 创建一个月度聚合视图。
  const MonthlyListView({
    required this.allMedia,
    required this.processedIds,
    required this.currentMonth,
    required this.onMonthClick,
    required this.onAllClick,
    required this.onBack,
    super.key,
    this.hapticsEnabled = true,
  });

  /// 全量媒体列表。
  final List<MediaItem> allMedia;

  /// 已处理媒体 ID 集合。
  final Set<int> processedIds;

  /// 当前月份筛选键。
  final String currentMonth;

  /// 点击具体月份进入专场或切换筛选的回调。
  final void Function(String monthKey, List<MediaItem> monthItems) onMonthClick;

  /// 点击“全部”卡片回调。
  final VoidCallback onAllClick;

  /// 返回上一层回调。
  final VoidCallback onBack;

  /// 是否启用触觉反馈。
  final bool hapticsEnabled;

  @override
  State<MonthlyListView> createState() => _MonthlyListViewState();
}

class _MonthlyListViewState extends State<MonthlyListView> {
  static const List<Color> _monthColors = <Color>[
    AppColors.reliveParticleGold,
    AppColors.reliveParticleRed,
    AppColors.reliveParticleTeal,
    AppColors.reliveParticleBlue,
    AppColors.reliveParticleGreen,
    AppColors.reliveParticleOrange,
    AppColors.reliveParticleLightBlue,
    AppColors.reliveMonthPurple,
    AppColors.reliveMonthIndigo,
    AppColors.reliveMonthDeepBlue,
    AppColors.reliveMonthCream,
    AppColors.reliveMonthOlive,
  ];

  List<_YearGroupSection> _yearSections = const <_YearGroupSection>[];
  Map<String, Color> _monthColorMap = const <String, Color>{};

  @override
  void initState() {
    super.initState();
    _rebuildGroups();
  }

  @override
  void didUpdateWidget(covariant MonthlyListView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.allMedia.length != oldWidget.allMedia.length ||
        widget.processedIds.length != oldWidget.processedIds.length) {
      _rebuildGroups();
    }
  }

  void _rebuildGroups() {
    final fmt = DateFormat('yyyy-MM');
    final byMonth = <String, List<MediaItem>>{};
    for (final item in widget.allMedia) {
      final key = fmt.format(
        DateTime.fromMillisecondsSinceEpoch(item.dateAdded * 1000),
      );
      byMonth.putIfAbsent(key, () => <MediaItem>[]).add(item);
    }

    final sortedKeys = byMonth.keys.toList(growable: false)
      ..sort((a, b) => b.compareTo(a));

    final colorMap = <String, Color>{};
    final byYear = <String, List<_MonthGroupBucket>>{};
    var colorIdx = 0;

    for (final key in sortedKeys) {
      final items = byMonth[key]!;
      final processed =
          items.where((e) => widget.processedIds.contains(e.id)).length;
      final isDone = items.isNotEmpty && processed == items.length;
      if (isDone) {
        colorMap[key] = AppColors.reliveGray100;
      } else {
        colorMap[key] = _monthColors[colorIdx % _monthColors.length];
        colorIdx++;
      }
      final year = key.split('-').first;
      byYear
          .putIfAbsent(year, () => <_MonthGroupBucket>[])
          .add(_MonthGroupBucket(monthKey: key, items: items));
    }

    final sections = byYear.entries
        .map(
          (entry) => _YearGroupSection(year: entry.key, months: entry.value),
        )
        .toList(growable: false);

    _yearSections = sections;
    _monthColorMap = colorMap;
  }

  String _formatMonthName(BuildContext context, String monthKey) {
    final parts = monthKey.split('-');
    if (parts.length != 2) {
      return monthKey;
    }
    final year = int.tryParse(parts[0]) ?? 2024;
    final month = int.tryParse(parts[1]) ?? 1;
    final localeName = Localizations.localeOf(context).toLanguageTag();
    return DateFormat.MMMM(localeName).format(DateTime(year, month));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isAllSelected = widget.currentMonth.toLowerCase() == 'all';

    return Material(
      color: AppColors.reliveWhite,
      child: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  Align(
                    alignment: Alignment.centerLeft,
                    child: ReliveBounceTap(
                      hapticsEnabled: widget.hapticsEnabled,
                      onTap: widget.onBack,
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.reliveBlack.withValues(alpha: 0.05),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.arrow_back_rounded,
                          color: AppColors.reliveBlack,
                          semanticLabel: l10n.organizeBack,
                        ),
                      ),
                    ),
                  ),
                  Text(
                    l10n.organizeMonthlyTitle,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.reliveBlack,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 80),
                children: <Widget>[
                  const SizedBox(height: 16),
                  ReliveStaggeredReveal(
                    index: 1,
                    child: ReliveBounceTap(
                      hapticsEnabled: widget.hapticsEnabled,
                      onTap: widget.onAllClick,
                      child: Container(
                        height: 80,
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        decoration: BoxDecoration(
                          color: AppColors.reliveGray100,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Row(
                          children: <Widget>[
                            Text(
                              l10n.organizeFilterAll,
                              style: const TextStyle(
                                fontSize: 24,
                                fontFamily: 'serif',
                                fontWeight: FontWeight.bold,
                                color: AppColors.reliveBlack,
                              ),
                            ),
                            const Spacer(),
                            if (isAllSelected)
                              const Icon(
                                Icons.check_rounded,
                                color: AppColors.reliveBlack,
                                size: 24,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final section in _yearSections) ...<Widget>[
                    Padding(
                      padding: const EdgeInsets.only(top: 28, bottom: 14),
                      child: Text(
                        section.year,
                        style: const TextStyle(
                          fontSize: 56,
                          fontFamily: 'serif',
                          fontWeight: FontWeight.bold,
                          color: AppColors.reliveBlack,
                        ),
                      ),
                    ),
                    ...List<Widget>.generate(section.months.length, (index) {
                      final bucket = section.months[index];
                      final items = bucket.items;
                      final total = items.length;
                      final processedCount = items
                          .where((e) => widget.processedIds.contains(e.id))
                          .length;
                      final isDone = total > 0 && processedCount == total;
                      final isSelected = bucket.monthKey.toLowerCase() ==
                          widget.currentMonth.toLowerCase();
                      final cardColor =
                          _monthColorMap[bucket.monthKey] ?? AppColors.reliveGray100;

                      return Padding(
                        key: ValueKey<String>('month_${bucket.monthKey}'),
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: ReliveStaggeredReveal(
                          index: 2 + (index % 4),
                          child: ReliveBounceTap(
                            hapticsEnabled: widget.hapticsEnabled,
                            onTap: () =>
                                widget.onMonthClick(bucket.monthKey, items),
                            child: Container(
                              height: 102,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 24),
                              decoration: BoxDecoration(
                                color: cardColor,
                                borderRadius: BorderRadius.circular(24),
                              ),
                              child: Row(
                                children: <Widget>[
                                  Text(
                                    _formatMonthName(context, bucket.monthKey),
                                    style: TextStyle(
                                      fontSize: 30,
                                      fontFamily: 'serif',
                                      fontWeight: FontWeight.bold,
                                      color: isDone && !isSelected
                                          ? AppColors.reliveBlack
                                              .withValues(alpha: 0.3)
                                          : AppColors.reliveBlack,
                                    ),
                                  ),
                                  const Spacer(),
                                  if (isSelected)
                                    const Icon(
                                      Icons.check_rounded,
                                      color: AppColors.reliveBlack,
                                      size: 28,
                                    )
                                  else if (isDone)
                                    const Icon(
                                      Icons.check_circle_outline_rounded,
                                      color: AppColors.reliveGreen500,
                                      size: 24,
                                    )
                                  else
                                    Text(
                                      '$processedCount/$total',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontFamily: 'monospace',
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.reliveBlack
                                            .withValues(alpha: 0.6),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 特定月份专场滑卡整理视图，支持月内队列滑卡、单步撤销与待删核对跳转。
class MonthlyReviewView extends StatefulWidget {
  /// 创建一个特定月份专场整理页面。
  const MonthlyReviewView({
    required this.monthItems,
    required this.processedIds,
    required this.pendingTrashCount,
    required this.controller,
    required this.onTrashClick,
    required this.onBack,
    super.key,
  });

  /// 当月全量媒体项。
  final List<MediaItem> monthItems;

  /// 当前已处理媒体集合。
  final Set<int> processedIds;

  /// 全局待删除角标数量。
  final int pendingTrashCount;

  /// 整理模块控制器。
  final OrganizeController controller;

  /// 打开待删清理列表回调。
  final VoidCallback onTrashClick;

  /// 返回月度列表回调。
  final VoidCallback onBack;

  @override
  State<MonthlyReviewView> createState() => _MonthlyReviewViewState();
}

class _MonthlyReviewViewState extends State<MonthlyReviewView> {
  late List<MediaItem> _queue;
  final List<UndoAction> _undoStack = <UndoAction>[];
  UndoAnimationTarget? _undoTarget;

  @override
  void initState() {
    super.initState();
    _queue = widget.monthItems
        .where((e) => !widget.processedIds.contains(e.id))
        .toList();
  }

  @override
  void didUpdateWidget(covariant MonthlyReviewView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.monthItems != oldWidget.monthItems) {
      _queue = widget.monthItems
          .where((e) => !widget.processedIds.contains(e.id))
          .toList();
      _undoStack.clear();
      _undoTarget = null;
    }
  }

  Future<void> _onSwipe(MediaItem item, SwipeDirection direction) async {
    await widget.controller.handleMonthlySwipe(item, direction);
    if (!mounted) {
      return;
    }
    setState(() {
      _queue.removeWhere((e) => e.id == item.id);
      _undoStack.add(
        switch (direction) {
          SwipeDirection.left => UndoTrash(item: item),
          SwipeDirection.right => UndoLike(item: item),
          _ => UndoKeep(item: item),
        },
      );
    });
  }

  Future<void> _onUndo() async {
    if (_undoStack.isEmpty) {
      return;
    }
    final last = _undoStack.last;
    final ok = await widget.controller.handleMonthlyUndo(last);
    if (!ok || !mounted) {
      return;
    }
    setState(() {
      _undoStack.removeLast();
      _queue.insert(0, last.item);
      _undoTarget = UndoAnimationTarget(
        itemId: last.item.id,
        direction: last.direction,
        token: DateTime.now().millisecondsSinceEpoch,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final topPadding = MediaQuery.paddingOf(context).top;

    return Material(
      color: AppColors.reliveReviewBackground,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          if (_queue.isEmpty)
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Icon(
                    Icons.check_circle_outline_rounded,
                    color: AppColors.reliveGreen500,
                    size: 64,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l10n.organizeMonthlyDoneTitle,
                    style: const TextStyle(
                      fontSize: 24,
                      fontFamily: 'serif',
                      fontWeight: FontWeight.bold,
                      color: AppColors.reliveBlack,
                    ),
                  ),
                  const SizedBox(height: 32),
                  FilledButton(
                    onPressed: widget.onBack,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.reliveBlack,
                      foregroundColor: AppColors.reliveWhite,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    child: Text(l10n.organizeMonthlyDoneButton),
                  ),
                ],
              ),
            )
          else
            OrganizeCardStack(
              items: _queue,
              controller: widget.controller,
              undoAnimationTarget: _undoTarget,
              onSwipeLeft: (item) => _onSwipe(item, SwipeDirection.left),
              onSwipeRight: (item) => _onSwipe(item, SwipeDirection.right),
              onSwipeUp: (item) => _onSwipe(item, SwipeDirection.up),
              onClearUndoAnimation: () {
                if (mounted) {
                  setState(() {
                    _undoTarget = null;
                  });
                }
              },
            ),
          Positioned(
            top: topPadding + 12,
            left: 16,
            right: 16,
            child: Row(
              children: <Widget>[
                ReliveBounceTap(
                  hapticsEnabled: widget.controller.isHapticsEnabled,
                  onTap: widget.onBack,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.reliveBlack.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.arrow_back_rounded,
                      color: AppColors.reliveWhite,
                      semanticLabel: l10n.organizeBack,
                    ),
                  ),
                ),
                const Spacer(),
                if (_queue.isNotEmpty)
                  Text(
                    l10n.organizeMonthlyRemaining(_queue.length),
                    style: TextStyle(
                      color: AppColors.reliveBlack.withValues(alpha: 0.55),
                      fontFamily: 'monospace',
                      fontSize: 14,
                    ),
                  ),
                const Spacer(),
                if (widget.pendingTrashCount > 0)
                  ReliveBounceTap(
                    hapticsEnabled: widget.controller.isHapticsEnabled,
                    onTap: widget.onTrashClick,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.reliveRed50,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.reliveRed200),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const Icon(
                            Icons.delete_outline_rounded,
                            size: 16,
                            color: AppColors.reliveRed600,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${widget.pendingTrashCount}',
                            style: const TextStyle(
                              color: AppColors.reliveRed600,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  const SizedBox(width: 40),
              ],
            ),
          ),
          if (_undoStack.isNotEmpty)
            Positioned(
              bottom: 56,
              left: 0,
              right: 0,
              child: Center(
                child: OutlinedButton.icon(
                  onPressed: _onUndo,
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.reliveWhite.withValues(alpha: 0.9),
                    foregroundColor:
                        AppColors.reliveBlack.withValues(alpha: 0.65),
                    side: BorderSide(
                      color: AppColors.reliveBlack.withValues(alpha: 0.1),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  icon: const Icon(Icons.replay_rounded, size: 16),
                  label: Text(l10n.organizeUndo),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
