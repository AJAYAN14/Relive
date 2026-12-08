import 'package:flutter/foundation.dart';

import '../../../core/model/media_item.dart';

/// 清理模块主功能页签枚举。
enum CleanTab {
  similar,
  lowQuality,
}

/// 低质量照片判定原因枚举。
enum LowQualityReason {
  blur,
  underexposed,
  overexposed,
  smallFile,
  lowResolution,
  closedEyes,
  solidColor,
}

/// 相似照片对比分组实体。
@immutable
class SimilarPhotoGroup {
  /// 创建一个相似照片分组。
  const SimilarPhotoGroup({
    required this.id,
    required this.photos,
  });

  /// 分组唯一标识（默认取首张照片 ID）。
  final int id;

  /// 构成相似对比关系的媒体列表。
  final List<MediaItem> photos;
}

/// 低质量照片分析条目。
@immutable
class LowQualityItem {
  /// 创建一个低质量照片条目。
  const LowQualityItem({
    required this.item,
    required this.reason,
  });

  /// 媒体资产实体。
  final MediaItem item;

  /// 导致归类为低质的主要判定原因。
  final LowQualityReason reason;
}

/// 清理模块单步撤销动作。
@immutable
sealed class UndoCleanAction {
  const UndoCleanAction();
}

/// 相似照片分组决策的撤销记录。
final class UndoSimilarDecision extends UndoCleanAction {
  /// 创建相似照片决策撤销记录。
  const UndoSimilarDecision({
    required this.deletedIds,
    required this.processedGroup,
  });

  /// 当时标记移入待删集合的媒体标识集合。
  final Set<int> deletedIds;

  /// 被处理掉的原相似照片组。
  final SimilarPhotoGroup processedGroup;
}

/// 低质照片滑卡决策的撤销记录。
final class UndoLowQualitySwipe extends UndoCleanAction {
  /// 创建低质照片滑卡撤销记录。
  const UndoLowQualitySwipe({
    required this.item,
    required this.wasDeleted,
  });

  /// 被滑走的低质照片条目。
  final LowQualityItem item;

  /// 当时是否标记为待删。
  final bool wasDeleted;
}

/// 清理模块不可变界面状态。
@immutable
class CleanState {
  /// 创建一个清理模块状态快照。
  const CleanState({
    this.selectedTab = CleanTab.similar,
    this.isScanning = false,
    this.scanProgress = 0.0,
    this.similarGroups = const <SimilarPhotoGroup>[],
    this.lowQualityItems = const <LowQualityItem>[],
    this.pendingTrashIds = const <int>{},
    this.canUndo = false,
    this.isConfirmingDelete = false,
    this.isDeleting = false,
    this.errorMessage,
  });

  /// 当前选中的清理页签。
  final CleanTab selectedTab;

  /// 当前是否正在进行端侧扫描。
  final bool isScanning;

  /// 当前扫描整体进度（0.0–1.0）。
  final double scanProgress;

  /// 待审查的相似照片分组列表。
  final List<SimilarPhotoGroup> similarGroups;

  /// 待审查的低质量照片列表。
  final List<LowQualityItem> lowQualityItems;

  /// 待确认移入系统废纸篓的媒体 ID 集合。
  final Set<int> pendingTrashIds;

  /// 是否存在可撤销的上一步决策。
  final bool canUndo;

  /// 是否正在显示批量移入废纸篓二次确认弹窗。
  final bool isConfirmingDelete;

  /// 是否正在执行系统删除确认请求。
  final bool isDeleting;

  /// 最近一次操作失败的错误提示。
  final String? errorMessage;

  /// 返回修改部分字段后的新状态实例。
  CleanState copyWith({
    CleanTab? selectedTab,
    bool? isScanning,
    double? scanProgress,
    List<SimilarPhotoGroup>? similarGroups,
    List<LowQualityItem>? lowQualityItems,
    Set<int>? pendingTrashIds,
    bool? canUndo,
    bool? isConfirmingDelete,
    bool? isDeleting,
    String? errorMessage,
    bool clearError = false,
  }) {
    return CleanState(
      selectedTab: selectedTab ?? this.selectedTab,
      isScanning: isScanning ?? this.isScanning,
      scanProgress: scanProgress ?? this.scanProgress,
      similarGroups: similarGroups ?? this.similarGroups,
      lowQualityItems: lowQualityItems ?? this.lowQualityItems,
      pendingTrashIds: pendingTrashIds ?? this.pendingTrashIds,
      canUndo: canUndo ?? this.canUndo,
      isConfirmingDelete: isConfirmingDelete ?? this.isConfirmingDelete,
      isDeleting: isDeleting ?? this.isDeleting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}
