import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/model/media_item.dart';
import '../../../core/model/relive_result.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/relive_bounce_tap.dart';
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

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final haptics = widget.controller.isHapticsEnabled;

    final typeOptions = <(String, String)>[
      ('All', l10n.organizeFilterAll),
      ('Image', l10n.organizeFilterImage),
      ('Video', l10n.organizeFilterVideo),
      ('Live', l10n.organizeFilterLive),
    ];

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
                      hapticsEnabled: haptics,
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
                    l10n.organizeFilterTitle,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.reliveBlack,
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => widget.onApply(
                        _selectedFolder,
                        _selectedType,
                        _selectedMonth,
                      ),
                      child: Text(
                        l10n.organizeFilterApply,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.reliveBlack,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 48),
                children: <Widget>[
                  ReliveStaggeredReveal(
                    index: 0,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Text(
                        l10n.organizeFilterMonth,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.reliveBlack,
                        ),
                      ),
                    ),
                  ),
                  ReliveStaggeredReveal(
                    index: 1,
                    child: ReliveBounceTap(
                      hapticsEnabled: haptics,
                      onTap: widget.onSelectMonth,
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.reliveGray100,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    _selectedMonth.toLowerCase() == 'all'
                                        ? l10n.organizeFilterAll
                                        : _selectedMonth,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.reliveBlack,
                                    ),
                                  ),
                                  if (_selectedMonth.toLowerCase() == 'all')
                                    Text(
                                      l10n.organizeSelectSpecificMonth,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.reliveBlack
                                            .withValues(alpha: 0.5),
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
                                  color: AppColors.reliveBlack
                                      .withValues(alpha: 0.6),
                                ),
                                tooltip: l10n.organizeClearMonth,
                              )
                            else
                              Icon(
                                Icons.arrow_forward_ios_rounded,
                                size: 16,
                                color: AppColors.reliveBlack
                                    .withValues(alpha: 0.4),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  ReliveStaggeredReveal(
                    index: 2,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Text(
                        l10n.organizeFilterType,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.reliveBlack,
                        ),
                      ),
                    ),
                  ),
                  ReliveStaggeredReveal(
                    index: 3,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: typeOptions.map((entry) {
                          final selected = _selectedType.toLowerCase() ==
                              entry.$1.toLowerCase();
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              selected: selected,
                              label: Text(entry.$2),
                              showCheckmark: false,
                              labelStyle: TextStyle(
                                color: selected
                                    ? AppColors.reliveWhite
                                    : AppColors.reliveBlack,
                                fontWeight: FontWeight.w500,
                              ),
                              selectedColor: AppColors.reliveBlack,
                              backgroundColor: AppColors.reliveGray100,
                              side: BorderSide.none,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                              onSelected: (_) {
                                setState(() {
                                  _selectedType = entry.$1;
                                });
                              },
                            ),
                          );
                        }).toList(growable: false),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  ReliveStaggeredReveal(
                    index: 4,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Text(
                        l10n.organizeFilterFolder,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.reliveBlack,
                        ),
                      ),
                    ),
                  ),
                  ...List<Widget>.generate(widget.folderList.length, (index) {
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
    const totalSlots = 7;
    final previewsToShow =
        folder.previews.length > 6 ? 6 : folder.previews.length;
    final hasOverflow = folder.count > 6;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: ReliveBounceTap(
        hapticsEnabled: controller.isHapticsEnabled,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.reliveBlack.withValues(alpha: 0.12)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      '$displayName (${folder.count})',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.w500,
                        color: AppColors.reliveBlack,
                      ),
                    ),
                  ),
                  if (isSelected)
                    const Icon(
                      Icons.check_rounded,
                      size: 20,
                      color: AppColors.reliveBlack,
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: List<Widget>.generate(totalSlots, (slot) {
                  if (slot < previewsToShow) {
                    final item = folder.previews[slot];
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: slot == 6 ? 0 : 4),
                        child: AspectRatio(
                          aspectRatio: 1,
                          child: ReliveThumbnail(
                            cacheKey: 'filter_${item.id}',
                            cacheWidth: 200,
                            cacheHeight: 200,
                            borderRadius: BorderRadius.circular(4),
                            loader: () => _loadThumb(item),
                          ),
                        ),
                      ),
                    );
                  }

                  if (hasOverflow && slot == previewsToShow) {
                    final remaining = folder.count - 6;
                    final overflowItem =
                        folder.previews.length > 6 ? folder.previews[6] : null;
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: slot == 6 ? 0 : 4),
                        child: AspectRatio(
                          aspectRatio: 1,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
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
                                  color: AppColors.reliveBlack
                                      .withValues(alpha: 0.6),
                                  child: Center(
                                    child: Text(
                                      '+$remaining',
                                      maxLines: 1,
                                      style: TextStyle(
                                        color: AppColors.reliveWhite,
                                        fontWeight: FontWeight.bold,
                                        fontSize: remaining > 999 ? 10 : 12,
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
                      padding: EdgeInsets.only(right: slot == 6 ? 0 : 4),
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
