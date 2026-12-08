import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/model/media_item.dart';
import '../../../core/model/relive_result.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/relive_bounce_tap.dart';
import '../../../core/ui/relive_thumbnail.dart';
import '../organize_controller.dart';

/// 待清理废纸篓二次确认审查全屏浮层。
class DeleteReviewModal extends StatefulWidget {
  /// 创建一个待删除审查浮层。
  const DeleteReviewModal({
    required this.trashItems,
    required this.controller,
    required this.onDismiss,
    required this.onDeleteConfirmed,
    super.key,
  });

  /// 当前处于待删队列的媒体项列表。
  final List<MediaItem> trashItems;

  /// 整理模块控制器。
  final OrganizeController controller;

  /// 关闭取消审查回调。
  final VoidCallback onDismiss;

  /// 确认提交删除后的完成回调（参数为实际提交的项，返回是否成功）。
  final Future<void> Function(List<MediaItem> selectedItems) onDeleteConfirmed;

  @override
  State<DeleteReviewModal> createState() => _DeleteReviewModalState();
}

class _DeleteReviewModalState extends State<DeleteReviewModal> {
  late final Set<int> _selectedIds;
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();
    _selectedIds = widget.trashItems.map((e) => e.id).toSet();
  }

  Future<Uint8List?> _loadThumb(MediaItem item) async {
    final result = await widget.controller.fileOperationService.loadThumbnail(
      item: item,
      width: 300,
      height: 300,
    );
    return switch (result) {
      ReliveSuccess<Uint8List?>(:final value) => value,
      ReliveFailure<Uint8List?>() => null,
    };
  }

  Future<void> _confirmAndDelete() async {
    if (_isDeleting || _selectedIds.isEmpty) {
      return;
    }
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.reliveWhite,
        title: Text(
          l10n.organizeDeleteConfirmTitle,
          style: const TextStyle(color: AppColors.reliveBlack),
        ),
        content: Text(
          l10n.organizeDeleteConfirmMessage(_selectedIds.length),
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
              l10n.organizeDeleteConfirmButton,
              style: const TextStyle(
                color: AppColors.reliveRed600,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) {
      return;
    }

    setState(() {
      _isDeleting = true;
    });

    final selectedItems = widget.trashItems
        .where((e) => _selectedIds.contains(e.id))
        .toList(growable: false);
    await widget.onDeleteConfirmed(selectedItems);

    if (mounted) {
      setState(() {
        _isDeleting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final haptics = widget.controller.isHapticsEnabled;

    return Material(
      color: AppColors.reliveWhite,
      child: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          l10n.organizeDeleteReviewTitle,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: AppColors.reliveBlack,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.organizeDeleteReviewSubtitle,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.reliveGray500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: widget.onDismiss,
                    child: Text(
                      l10n.organizeCancel,
                      style: const TextStyle(color: AppColors.reliveGray600),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.reliveGray200),
            Expanded(
              child: widget.trashItems.isEmpty
                  ? Center(
                      child: Text(
                        l10n.organizeDone,
                        style: const TextStyle(color: AppColors.reliveGray500),
                      ),
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.all(16),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 8,
                      ),
                      itemCount: widget.trashItems.length,
                      itemBuilder: (context, index) {
                        final item = widget.trashItems[index];
                        final isSelected = _selectedIds.contains(item.id);
                        return ReliveBounceTap(
                          key: ValueKey<int>(item.id),
                          hapticsEnabled: haptics,
                          onTap: () {
                            setState(() {
                              if (isSelected) {
                                _selectedIds.remove(item.id);
                              } else {
                                _selectedIds.add(item.id);
                              }
                            });
                          },
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Stack(
                              fit: StackFit.expand,
                              children: <Widget>[
                                ReliveThumbnail(
                                  cacheKey: 'trash_${item.id}',
                                  cacheWidth: 300,
                                  cacheHeight: 300,
                                  loader: () => _loadThumb(item),
                                ),
                                if (!isSelected)
                                  ColoredBox(
                                    color: AppColors.reliveWhite
                                        .withValues(alpha: 0.55),
                                  ),
                                Positioned(
                                  top: 8,
                                  right: 8,
                                  child: Container(
                                    width: 24,
                                    height: 24,
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? AppColors.reliveRed500
                                          : AppColors.reliveBlack
                                              .withValues(alpha: 0.35),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: AppColors.reliveWhite,
                                        width: 1.5,
                                      ),
                                    ),
                                    child: isSelected
                                        ? const Icon(
                                            Icons.check_rounded,
                                            size: 16,
                                            color: AppColors.reliveWhite,
                                          )
                                        : null,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: (_selectedIds.isNotEmpty && !_isDeleting)
                      ? _confirmAndDelete
                      : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.reliveRed500,
                    foregroundColor: AppColors.reliveWhite,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: _isDeleting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.reliveWhite,
                          ),
                        )
                      : Text(
                          l10n.organizeDeleteCount(_selectedIds.length),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
