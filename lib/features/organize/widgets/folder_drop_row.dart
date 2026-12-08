import 'package:flutter/material.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/theme/app_colors.dart';
import '../model/organize_models.dart';

/// 底部相册拖拽投放横向栏组件，支持“新建相册”目标与命中弹性放大反馈。
class FolderDropRow extends StatefulWidget {
  /// 创建一个拖拽投放目标相册横向栏。
  const FolderDropRow({
    required this.visible,
    required this.folders,
    required this.activeDropTargetId,
    required this.onFolderPositionsChanged,
    super.key,
  });

  /// 是否可见。
  final bool visible;

  /// 可拖放的目标相册列表。
  final List<FolderDropData> folders;

  /// 当前手指正悬停命中的相册 ID（可为 "new_folder"）。
  final String? activeDropTargetId;

  /// 各投放目标全局边界坐标变化回调。
  final ValueChanged<Map<String, Rect>> onFolderPositionsChanged;

  @override
  State<FolderDropRow> createState() => _FolderDropRowState();
}

class _FolderDropRowState extends State<FolderDropRow> {
  final Map<String, GlobalKey> _itemKeys = <String, GlobalKey>{};
  final ScrollController _scrollController = ScrollController();

  @override
  void didUpdateWidget(covariant FolderDropRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.visible && oldWidget.visible) {
      widget.onFolderPositionsChanged(const <String, Rect>{});
    } else if (widget.visible) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _reportRects());
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  GlobalKey _keyFor(String id) =>
      _itemKeys.putIfAbsent(id, GlobalKey.new);

  void _reportRects() {
    if (!mounted || !widget.visible) {
      return;
    }
    final nextRects = <String, Rect>{};
    _itemKeys.forEach((id, key) {
      final renderBox = key.currentContext?.findRenderObject() as RenderBox?;
      if (renderBox != null && renderBox.attached && renderBox.hasSize) {
        final topLeft = renderBox.localToGlobal(Offset.zero);
        nextRects[id] = topLeft & renderBox.size;
      }
    });
    widget.onFolderPositionsChanged(nextRects);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final allTargets = <FolderDropData>[
      FolderDropData(
        id: 'new_folder',
        name: l10n.organizeNewFolder,
        count: 0,
      ),
      ...widget.folders,
    ];

    return AnimatedSlide(
      offset: widget.visible ? Offset.zero : const Offset(0, 1),
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      child: AnimatedOpacity(
        opacity: widget.visible ? 1.0 : 0.0,
        duration: const Duration(milliseconds: 200),
        child: IgnorePointer(
          ignoring: !widget.visible,
          child: SizedBox(
            height: 124,
            child: NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                if (notification is ScrollUpdateNotification) {
                  _reportRects();
                }
                return false;
              },
              child: ListView.separated(
                controller: _scrollController,
                scrollDirection: Axis.horizontal,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                itemCount: allTargets.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final folder = allTargets[index];
                  return _FolderDropItem(
                    key: _keyFor(folder.id),
                    folder: folder,
                    isActive: widget.activeDropTargetId == folder.id,
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FolderDropItem extends StatelessWidget {
  const _FolderDropItem({
    required this.folder,
    required this.isActive,
    super.key,
  });

  final FolderDropData folder;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final isNew = folder.id == 'new_folder';
    final itemWidth = isActive ? 88.0 : 68.0;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutBack,
      width: itemWidth,
      transform: Matrix4.translationValues(0, isActive ? -8.0 : 0.0, 0),
      child: AnimatedScale(
        scale: isActive ? 1.15 : 0.9,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutBack,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: isActive ? AppColors.reliveBlue50 : AppColors.reliveWhite,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  width: 2,
                  color:
                      isActive ? AppColors.reliveBlue500 : Colors.transparent,
                ),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: AppColors.reliveBlack.withValues(alpha: 0.08),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(
                isNew
                    ? Icons.create_new_folder_outlined
                    : Icons.folder_outlined,
                size: 30,
                color: isActive
                    ? AppColors.reliveBlue500
                    : (isNew
                        ? AppColors.reliveBlack.withValues(alpha: 0.65)
                        : AppColors.reliveAmber500),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              folder.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                color: isActive
                    ? AppColors.reliveBlue500
                    : AppColors.reliveBlack.withValues(alpha: 0.8),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
