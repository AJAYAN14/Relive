/// 媒体压缩任务断点续传状态模型。
class CompressionResumeState {
  /// 创建一个压缩续传状态实例。
  const CompressionResumeState({
    this.queueIds = const <int>[],
    this.doneIds = const <int>[],
  });

  /// 从 JSON 映射反序列化续传状态。
  factory CompressionResumeState.fromJson(Map<String, dynamic> json) {
    final rawQueue = json['queueIds'] as List<dynamic>? ?? const <dynamic>[];
    final rawDone = json['doneIds'] as List<dynamic>? ?? const <dynamic>[];
    return CompressionResumeState(
      queueIds: rawQueue.map((e) => (e as num).toInt()).toList(growable: false),
      doneIds: rawDone.map((e) => (e as num).toInt()).toList(growable: false),
    );
  }

  /// 待压缩队列中的媒体标识列表。
  final List<int> queueIds;

  /// 已完成压缩处理的媒体标识列表。
  final List<int> doneIds;

  /// 序列化为 JSON 映射。
  Map<String, dynamic> toJson() => <String, dynamic>{
        'queueIds': queueIds,
        'doneIds': doneIds,
      };

  /// 返回替换部分字段后的副本。
  CompressionResumeState copyWith({
    List<int>? queueIds,
    List<int>? doneIds,
  }) {
    return CompressionResumeState(
      queueIds: queueIds ?? this.queueIds,
      doneIds: doneIds ?? this.doneIds,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other is! CompressionResumeState ||
        runtimeType != other.runtimeType ||
        queueIds.length != other.queueIds.length ||
        doneIds.length != other.doneIds.length) {
      return false;
    }
    for (var i = 0; i < queueIds.length; i++) {
      if (queueIds[i] != other.queueIds[i]) {
        return false;
      }
    }
    for (var i = 0; i < doneIds.length; i++) {
      if (doneIds[i] != other.doneIds[i]) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode =>
      Object.hash(Object.hashAll(queueIds), Object.hashAll(doneIds));
}
