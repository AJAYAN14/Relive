import 'swipe_direction.dart';

/// 撤销动画目标参数。
class UndoAnimationTarget {
  /// 创建一个撤销动画目标参数实例。
  const UndoAnimationTarget({
    required this.itemId,
    required this.direction,
    required this.token,
  });

  /// 目标媒体唯一标识。
  final int itemId;

  /// 飞出或返回的滑动手势方向。
  final SwipeDirection direction;

  /// 动画时序标记令牌。
  final int token;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is UndoAnimationTarget &&
            runtimeType == other.runtimeType &&
            itemId == other.itemId &&
            direction == other.direction &&
            token == other.token;
  }

  @override
  int get hashCode => Object.hash(itemId, direction, token);
}
