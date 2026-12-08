import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/model/media_item.dart';
import '../../../core/model/relive_result.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/ui/relive_bounce_tap.dart';
import '../../../core/ui/relive_responsive_scaffold.dart';
import '../../../core/ui/relive_staggered_reveal.dart';
import '../../../core/ui/relive_thumbnail.dart';
import '../model/organize_models.dart';
import '../organize_controller.dart';

/// 整理条件多维过滤全屏面板（按月份、媒体类型、相册文件夹）。
class FilterSheet extends StatefulWidget {
  /// 创建一个媒体过滤器面板。
  const FilterSheet({
    required this.controller,
    required this.currentFolder,
    required this.currentType,
    required this.currentMonth,
    required this.folderList,
    required this.onApply,
    required this.onBack,
    required this.onSelectMonth,
    super.key,
    this.onClearMonth,
  });

  /// 整理控制器，用于加载微缩图预览。
  final OrganizeController controller;

  /// 当前选中的文件夹过滤项。
  final String currentFolder;

  /// 当前选中的类型过滤项。
  final String currentType;

  /// 当前选中的月份过滤项。
  final String currentMonth;

  /// 相册与预览媒体列表。
  final List<FilterFolderData> folderList;

  /// 点击应用或直接点选相册后的应用回调。
  final void Function(String folder, String type, String month) onApply;

  /// 返回主界面回调。
  final VoidCallback onBack;

  /// 点击月份卡片跳转月份列表回调。
  final VoidCallback onSelectMonth;

  /// 清除当前月份筛选回调。
  final VoidCallback? onClearMonth;

  @override
  State<FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<FilterSheet> {
  late String _selectedFolder;
  late String _selectedType;
  late String _selectedMonth;

  @override
  void initState() {
    super.initState();
    _selectedFolder = widget.currentFolder;
    _selectedType = widget.currentType;
    _selectedMonth = widget.currentMonth;
  }

  @override
  void didUpdateWidget(covariant FilterSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.currentMonth != oldWidget.currentMonth) {
      _selectedMonth = widget.currentMonth;
    }
  }

  String _formatMonthDisplay(BuildContext context, String monthKey) {
    if (monthKey.toLowerCase() == 'all') {
      return context.l10n.organizeFilterAll;
    }
    final parts = monthKey.split('-');
    if (parts.length != 2) {
      return monthKey;
    }
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    if (year == null || month == null) {
      return monthKey;
    }
    final localeName = Localizations.localeOf(context).toLanguageTag();
    return DateFormat.yMMMM(localeName).format(DateTime(year, month));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final haptics = widget.controller.isHapticsEnabled;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    final typeOptions = <(String, String)>[
      ('All', l10n.organizeFilterAll),
      ('Image', l10n.organizeFilterImage),
      ('Video', l10n.organizeFilterVideo),
      ('Live', l10n.organizeFilterLive),
    ];

    return Material(
      color: semantic.canvas,
      child: Column(
        children: <Widget>[
          RelivePageHeader(
            title: l10n.organizeFilterTitle,
            backTooltip: l10n.organizeBack,
            onBack: widget.onBack,
            trailing: FilledButton(
              onPressed: () => widget.onApply(
                _selectedFolder,
                _selectedType,
                _selectedMonth,
              ),
              style: FilledButton.styleFrom(
                backgroundColor: semantic.accent,
                foregroundColor: semantic.onAccent,
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                shape: const StadiumBorder(),
              ),
              child: Text(l10n.organizeFilterApply),
            ),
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
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: Text(
                            l10n.organizeFilterMonth,
                            style: textTheme.titleMedium?.copyWith(
                              color: semantic.textPrimary,
                            ),
                          ),
                        ),
                      ),
                      ReliveStaggeredReveal(
                        index: 1,
                        child: ReliveBounceTap(
                          hapticsEnabled: haptics,
                          semanticsButton: true,
                          semanticsLabel: l10n.organizeFilterMonth,
                          focusBorderRadius: AppRadius.mdAll,
                          onTap: widget.onSelectMonth,
                          child: Container(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            decoration: BoxDecoration(
                              color: semantic.surface,
                              borderRadius: AppRadius.mdAll,
                              border: Border.all(color: semantic.borderSubtle),
                            ),
                            child: Row(
                              children: <Widget>[
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        _formatMonthDisplay(
                                          context,
                                          _selectedMonth,
                                        ),
                                        style: textTheme.titleMedium?.copyWith(
                                          color: semantic.textPrimary,
                                        ),
                                      ),
                                      if (_selectedMonth.toLowerCase() == 'all')
                                        Padding(
                                          padding: const EdgeInsets.only(top: 2),
                                          child: Text(
                                            l10n.organizeSelectSpecificMonth,
                                            style: textTheme.bodySmall?.copyWith(
                                              color: semantic.textSecondary,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                if (_selectedMonth.toLowerCase() != 'all')
                                  IconButton(
                                    onPressed: () {
                                      setState(() {
                                        _selectedMonth = 'All';
                                      });
                                      widget.onClearMonth?.call();
                                    },
                                    icon: Icon(
                                      Icons.close_rounded,
                                      color: semantic.textSecondary,
                                    ),
                                    tooltip: l10n.organizeClearMonth,
                                  )
                                else
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    color: semantic.textSecondary,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      ReliveStaggeredReveal(
                        index: 2,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: Text(
                            l10n.organizeFilterType,
                            style: textTheme.titleMedium?.copyWith(
                              color: semantic.textPrimary,
                            ),
                          ),
                        ),
                      ),
                      ReliveStaggeredReveal(
                        index: 3,
                        child: Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: typeOptions.map((entry) {
                            final selected = _selectedType.toLowerCase() ==
                                entry.$1.toLowerCase();
                            return ReliveBounceTap(
                              hapticsEnabled: haptics,
                              semanticsButton: true,
                              semanticsSelected: selected,
                              semanticsLabel: entry.$2,
                              focusBorderRadius: const BorderRadius.all(
                                Radius.circular(AppRadius.pill),
                              ),
                              onTap: () {
                                setState(() {
                                  _selectedType = entry.$1;
                                });
                              },
                              child: Container(
                                constraints: const BoxConstraints(minHeight: 40),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.md,
                                  vertical: AppSpacing.xs,
                                ),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? semantic.accent
                                      : semantic.surface,
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.pill),
                                  border: Border.all(
                                    color: selected
                                        ? semantic.accent
                                        : semantic.borderSubtle,
                                  ),
                                ),
                                child: Text(
                                  entry.$2,
                                  style: textTheme.labelLarge?.copyWith(
                                    color: selected
                                        ? semantic.onAccent
                                        : semantic.textPrimary,
                                  ),
                                ),
                              ),
                            );
                          }).toList(growable: false),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      ReliveStaggeredReveal(
                        index: 4,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: Text(
                            l10n.organizeFilterFolder,
                            style: textTheme.titleMedium?.copyWith(
                              color: semantic.textPrimary,
                            ),
                          ),
                        ),
                      ),
                      ...List<Widget>.generate(widget.folderList.length,
                          (index) {
                        final folder = widget.folderList[index];
                        final isSelected = _selectedFolder.toLowerCase() ==
                            folder.name.toLowerCase();
                        return ReliveStaggeredReveal(
                          key: ValueKey<String>('filter_folder_${folder.name}'),
                          index: index < 6 ? 5 + index : 1,
                          child: _FilterFolderCard(
                            folder: folder,
                            displayName: folder.name == 'All'
                                ? l10n.organizeFilterAll
                                : folder.name,
                            isSelected: isSelected,
                            controller: widget.controller,
                            onTap: () {
                              setState(() {
                                _selectedFolder = folder.name;
                              });
                              widget.onApply(
                                folder.name,
                                _selectedType,
                                _selectedMonth,
                              );
                            },
                          ),
                        );
                      }),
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
}

class _FilterFolderCard extends StatelessWidget {
  const _FilterFolderCard({
    required this.folder,
    required this.displayName,
    required this.isSelected,
    required this.controller,
    required this.onTap,
  });

  final FilterFolderData folder;
  final String displayName;
  final bool isSelected;
  final OrganizeController controller;
  final VoidCallback onTap;

  Future<Uint8List?> _loadThumb(MediaItem item) async {
    final result = await controller.fileOperationService.loadThumbnail(
      item: item,
      width: 200,
      height: 200,
    );
    return switch (result) {
      ReliveSuccess<Uint8List?>(:final value) => value,
      ReliveFailure<Uint8List?>() => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    const totalSlots = 6;
    final previewsToShow =
        folder.previews.length > 5 ? 5 : folder.previews.length;
    final hasOverflow = folder.count > 5;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: ReliveBounceTap(
        hapticsEnabled: controller.isHapticsEnabled,
        semanticsButton: true,
        semanticsSelected: isSelected,
        semanticsLabel: '$displayName (${folder.count})',
        focusBorderRadius: AppRadius.mdAll,
        onTap: onTap,
        child: Container(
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      '$displayName (${folder.count})',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.tabular(
                        textTheme.titleSmall?.copyWith(
                          color: isSelected
                              ? semantic.onAccentSoft
                              : semantic.textPrimary,
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  if (isSelected)
                    Icon(
                      Icons.check_circle_rounded,
                      size: 20,
                      color: semantic.accent,
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: List<Widget>.generate(totalSlots, (slot) {
                  final endPad = slot == totalSlots - 1 ? 0.0 : 6.0;
                  if (slot < previewsToShow) {
                    final item = folder.previews[slot];
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsetsDirectional.only(end: endPad),
                        child: AspectRatio(
                          aspectRatio: 1,
                          child: ReliveThumbnail(
                            cacheKey: 'filter_${item.id}',
                            cacheWidth: 200,
                            cacheHeight: 200,
                            borderRadius: BorderRadius.circular(8),
                            loader: () => _loadThumb(item),
                          ),
                        ),
                      ),
                    );
                  }

                  if (hasOverflow && slot == previewsToShow) {
                    final remaining = folder.count - 5;
                    final overflowItem =
                        folder.previews.length > 5 ? folder.previews[5] : null;
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsetsDirectional.only(end: endPad),
                        child: AspectRatio(
                          aspectRatio: 1,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Stack(
                              fit: StackFit.expand,
                              children: <Widget>[
                                if (overflowItem != null)
                                  ReliveThumbnail(
                                    cacheKey: 'filter_${overflowItem.id}',
                                    cacheWidth: 200,
                                    cacheHeight: 200,
                                    loader: () => _loadThumb(overflowItem),
                                  ),
                                ColoredBox(
                                  color: semantic.scrim,
                                  child: Center(
                                    child: Text(
                                      '+$remaining',
                                      maxLines: 1,
                                      style: AppTypography.tabular(
                                        textTheme.labelMedium?.copyWith(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }

                  return Expanded(
                    child: Padding(
                      padding: EdgeInsetsDirectional.only(end: endPad),
                      child: const AspectRatio(
                        aspectRatio: 1,
                        child: SizedBox.shrink(),
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
