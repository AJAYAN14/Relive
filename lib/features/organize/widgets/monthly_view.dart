import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/model/media_item.dart';
import '../../../core/model/swipe_direction.dart';
import '../../../core/model/undo_action.dart';
import '../../../core/model/undo_animation_target.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/ui/relive_bounce_tap.dart';
import '../../../core/ui/relive_button.dart';
import '../../../core/ui/relive_responsive_scaffold.dart';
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

/// 按年份与月份聚类的月度整理概览视图。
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
  List<_YearGroupSection> _yearSections = const <_YearGroupSection>[];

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

    final byYear = <String, List<_MonthGroupBucket>>{};
    for (final key in sortedKeys) {
      final items = byMonth[key]!;
      final year = key.split('-').first;
      byYear
          .putIfAbsent(year, () => <_MonthGroupBucket>[])
          .add(_MonthGroupBucket(monthKey: key, items: items));
    }

    _yearSections = byYear.entries
        .map(
          (entry) => _YearGroupSection(year: entry.key, months: entry.value),
        )
        .toList(growable: false);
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
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final isAllSelected = widget.currentMonth.toLowerCase() == 'all';
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Material(
      color: semantic.canvas,
      child: Column(
        children: <Widget>[
          RelivePageHeader(
            title: l10n.organizeMonthlyTitle,
            backTooltip: l10n.organizeBack,
            onBack: widget.onBack,
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.only(
                top: AppSpacing.xs,
                bottom: AppSpacing.xxl + bottomInset,
              ),
              children: <Widget>[
                ReliveResponsiveContainer(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      ReliveStaggeredReveal(
                        index: 0,
                        child: ReliveBounceTap(
                          hapticsEnabled: widget.hapticsEnabled,
                          semanticsButton: true,
                          semanticsSelected: isAllSelected,
                          semanticsLabel: l10n.organizeFilterAll,
                          focusBorderRadius: AppRadius.mdAll,
                          onTap: widget.onAllClick,
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 72),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.lg,
                              vertical: AppSpacing.md,
                            ),
                            decoration: BoxDecoration(
                              color: isAllSelected
                                  ? semantic.accentSoft
                                  : semantic.surface,
                              borderRadius: AppRadius.mdAll,
                              border: Border.all(
                                color: isAllSelected
                                    ? semantic.accent
                                    : semantic.borderSubtle,
                                width: isAllSelected ? 1.5 : 1,
                              ),
                            ),
                            child: Row(
                              children: <Widget>[
                                Expanded(
                                  child: Text(
                                    l10n.organizeFilterAll,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: textTheme.headlineSmall?.copyWith(
                                      color: isAllSelected
                                          ? semantic.onAccentSoft
                                          : semantic.textPrimary,
                                    ),
                                  ),
                                ),
                                if (isAllSelected)
                                  Icon(
                                    Icons.check_circle_rounded,
                                    color: semantic.accent,
                                    size: 24,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      for (final section in _yearSections) ...<Widget>[
                        Padding(
                          padding: const EdgeInsets.only(
                            top: AppSpacing.xl,
                            bottom: AppSpacing.sm,
                          ),
                          child: Text(
                            section.year,
                            style: AppTypography.tabular(
                              textTheme.headlineMedium?.copyWith(
                                color: semantic.textPrimary,
                              ),
                            ),
                          ),
                        ),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final useTwoColumns = constraints.maxWidth >= 520;
                            if (!useTwoColumns) {
                              return Column(
                                children: List<Widget>.generate(
                                  section.months.length,
                                  (index) => Padding(
                                    padding: const EdgeInsets.only(
                                      bottom: AppSpacing.sm,
                                    ),
                                    child: _buildMonthCard(
                                      context,
                                      section.months[index],
                                      index,
                                    ),
                                  ),
                                ),
                              );
                            }

                            final rows = <Widget>[];
                            for (var i = 0;
                                i < section.months.length;
                                i += 2) {
                              final first = section.months[i];
                              final second = i + 1 < section.months.length
                                  ? section.months[i + 1]
                                  : null;
                              rows.add(
                                Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: AppSpacing.sm,
                                  ),
                                  child: IntrinsicHeight(
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: <Widget>[
                                        Expanded(
                                          child: _buildMonthCard(
                                            context,
                                            first,
                                            i,
                                          ),
                                        ),
                                        const SizedBox(width: AppSpacing.sm),
                                        Expanded(
                                          child: second != null
                                              ? _buildMonthCard(
                                                  context,
                                                  second,
                                                  i + 1,
                                                )
                                              : const SizedBox.shrink(),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }
                            return Column(children: rows);
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthCard(
    BuildContext context,
    _MonthGroupBucket bucket,
    int index,
  ) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final items = bucket.items;
    final total = items.length;
    final processedCount =
        items.where((e) => widget.processedIds.contains(e.id)).length;
    final isDone = total > 0 && processedCount == total;
    final isSelected =
        bucket.monthKey.toLowerCase() == widget.currentMonth.toLowerCase();
    final monthTitle = _formatMonthName(context, bucket.monthKey);
    final progress = total > 0 ? processedCount / total : 0.0;

    return ReliveStaggeredReveal(
      key: ValueKey<String>('month_${bucket.monthKey}'),
      index: 1 + (index % 4),
      child: ReliveBounceTap(
        hapticsEnabled: widget.hapticsEnabled,
        semanticsButton: true,
        semanticsSelected: isSelected,
        semanticsLabel: '$monthTitle $processedCount/$total',
        focusBorderRadius: AppRadius.mdAll,
        onTap: () => widget.onMonthClick(bucket.monthKey, items),
        child: Container(
          constraints: const BoxConstraints(minHeight: 84),
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: isSelected ? semantic.accentSoft : semantic.surface,
            borderRadius: AppRadius.mdAll,
            border: Border.all(
              color: isSelected ? semantic.accent : semantic.borderSubtle,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      monthTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleLarge?.copyWith(
                        color: isSelected
                            ? semantic.onAccentSoft
                            : (isDone
                                ? semantic.textSecondary
                                : semantic.textPrimary),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  if (isDone)
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: semantic.successSoft,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.check_rounded,
                        color: semantic.onSuccessSoft,
                        size: 16,
                      ),
                    ),
                  if (isSelected) ...<Widget>[
                    const SizedBox(width: AppSpacing.xxs),
                    Icon(
                      Icons.radio_button_checked_rounded,
                      color: semantic.accent,
                      size: 20,
                    ),
                  ],
                  if (!isDone) ...<Widget>[
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      '$processedCount/$total',
                      style: AppTypography.tabular(
                        textTheme.labelLarge?.copyWith(
                          color: isSelected
                              ? semantic.onAccentSoft
                              : semantic.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.pill),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 4,
                  backgroundColor: semantic.borderSubtle,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    isDone ? semantic.success : semantic.accent,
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
    this.isViewportActive = true,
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

  /// 当前月度专场视口是否处于可见激活状态。
  final bool isViewportActive;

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
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final bottomPadding = MediaQuery.paddingOf(context).bottom;

    return Material(
      color: semantic.canvas,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          if (_queue.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: semantic.successSoft,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.check_circle_outline_rounded,
                        color: semantic.onSuccessSoft,
                        size: 36,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      l10n.organizeMonthlyDoneTitle,
                      textAlign: TextAlign.center,
                      style: textTheme.headlineSmall?.copyWith(
                        color: semantic.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    ReliveButton(
                      isPrimary: true,
                      onTap: widget.onBack,
                      child: Text(l10n.organizeMonthlyDoneButton),
                    ),
                  ],
                ),
              ),
            )
          else
            OrganizeCardStack(
              items: _queue,
              controller: widget.controller,
              undoAnimationTarget: _undoTarget,
              isViewportActive: widget.isViewportActive,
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
            top: 0,
            left: 0,
            right: 0,
            child: RelivePageHeader(
              title: _queue.isNotEmpty
                  ? l10n.organizeMonthlyRemaining(_queue.length)
                  : l10n.organizeMonthlyTitle,
              backTooltip: l10n.organizeBack,
              onBack: widget.onBack,
              trailing: widget.pendingTrashCount > 0
                  ? ReliveBounceTap(
                      hapticsEnabled: widget.controller.isHapticsEnabled,
                      semanticsButton: true,
                      semanticsLabel:
                          '${l10n.organizeViewTrash}: ${widget.pendingTrashCount}',
                      focusBorderRadius: const BorderRadius.all(
                        Radius.circular(AppRadius.pill),
                      ),
                      onTap: widget.onTrashClick,
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 40),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: semantic.dangerSoft,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          border: Border.all(
                            color: semantic.danger.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(
                              Icons.delete_outline_rounded,
                              size: 16,
                              color: semantic.onDangerSoft,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${widget.pendingTrashCount}',
                              style: AppTypography.tabular(
                                textTheme.labelMedium?.copyWith(
                                  color: semantic.onDangerSoft,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : null,
            ),
          ),
          if (_undoStack.isNotEmpty)
            Positioned(
              bottom: AppSpacing.xl + bottomPadding,
              left: 0,
              right: 0,
              child: Center(
                child: ReliveButton(
                  backgroundColor: semantic.surfaceElevated,
                  foregroundColor: semantic.textPrimary,
                  borderColor: semantic.borderSubtle,
                  onTap: _onUndo,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Icon(Icons.replay_rounded, size: 16),
                      const SizedBox(width: AppSpacing.xs),
                      Text(l10n.organizeUndo),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
