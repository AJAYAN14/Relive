/// 相册整理统计数据模型。
class AppStats {
  /// 创建一个统计数据模型。
  const AppStats({
    this.processed = 0,
    this.trashed = 0,
    this.skipped = 0,
    this.savedSize = 0,
  });

  /// 从 JSON 映射反序列化统计数据。
  factory AppStats.fromJson(Map<String, dynamic> json) {
    return AppStats(
      processed: (json['processed'] as num?)?.toInt() ?? 0,
      trashed: (json['trashed'] as num?)?.toInt() ?? 0,
      skipped: (json['skipped'] as num?)?.toInt() ?? 0,
      savedSize: (json['savedSize'] as num?)?.toInt() ?? 0,
    );
  }

  /// 已整理处理的项目数量。
  final int processed;

  /// 移入回收站的项目数量。
  final int trashed;

  /// 跳过保留的项目数量。
  final int skipped;

  /// 释放或节省的存储空间大小（字节）。
  final int savedSize;

  /// 序列化为 JSON 映射。
  Map<String, dynamic> toJson() => <String, dynamic>{
        'processed': processed,
        'trashed': trashed,
        'skipped': skipped,
        'savedSize': savedSize,
      };

  /// 返回替换部分字段后的副本。
  AppStats copyWith({
    int? processed,
    int? trashed,
    int? skipped,
    int? savedSize,
  }) {
    return AppStats(
      processed: processed ?? this.processed,
      trashed: trashed ?? this.trashed,
      skipped: skipped ?? this.skipped,
      savedSize: savedSize ?? this.savedSize,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is AppStats &&
            runtimeType == other.runtimeType &&
            processed == other.processed &&
            trashed == other.trashed &&
            skipped == other.skipped &&
            savedSize == other.savedSize;
  }

  @override
  int get hashCode => Object.hash(processed, trashed, skipped, savedSize);
}
