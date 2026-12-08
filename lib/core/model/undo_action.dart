import 'media_item.dart';
import 'swipe_direction.dart';

/// 撤销操作密封基类。
sealed class UndoAction {
  const UndoAction({
    required this.item,
    required this.direction,
  });

  /// 被操作的目标媒体。
  final MediaItem item;

  /// 对应的手势方向。
  final SwipeDirection direction;
}

/// 回收站删除动作撤销。
final class UndoTrash extends UndoAction {
  /// 创建一个回收站撤销动作。
  const UndoTrash({
    required super.item,
    super.direction = SwipeDirection.left,
  });
}

/// 收藏点赞动作撤销。
final class UndoLike extends UndoAction {
  /// 创建一个收藏撤销动作。
  const UndoLike({
    required super.item,
    super.direction = SwipeDirection.right,
  });
}

/// 保留跳过动作撤销。
final class UndoKeep extends UndoAction {
  /// 创建一个保留撤销动作。
  const UndoKeep({
    required super.item,
    super.direction = SwipeDirection.up,
  });
}

/// 移动归档至相册动作撤销。
final class UndoMove extends UndoAction {
  /// 创建一个相册移动撤销动作。
  const UndoMove({
    required super.item,
    required this.sourceParentPath,
    required this.targetFolder,
    this.isNewFolder = false,
    super.direction = SwipeDirection.down,
  });

  /// 原始父目录路径。
  final String sourceParentPath;

  /// 目标相册目录。
  final String targetFolder;

  /// 是否为新建的相册目录。
  final bool isNewFolder;
}
