/// 时间跨度区间。
class DateRange {
  /// 创建一个时间跨度区间。
  const DateRange({
    required this.start,
    required this.end,
  });

  /// 从 JSON 映射反序列化时间区间。
  factory DateRange.fromJson(Map<String, dynamic> json) {
    return DateRange(
      start: (json['start'] as num).toInt(),
      end: (json['end'] as num).toInt(),
    );
  }

  /// 起始毫秒时间戳。
  final int start;

  /// 截止毫秒时间戳。
  final int end;

  /// 序列化为 JSON 映射。
  Map<String, dynamic> toJson() => <String, dynamic>{
        'start': start,
        'end': end,
      };

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is DateRange &&
            runtimeType == other.runtimeType &&
            start == other.start &&
            end == other.end;
  }

  @override
  int get hashCode => Object.hash(start, end);
}

/// 智能相册筛选规则配置。
class AlbumRules {
  /// 创建一个智能相册筛选规则配置。
  const AlbumRules({
    this.dateRange,
    this.location,
    this.keywords = const <String>[],
  });

  /// 从 JSON 映射反序列化筛选规则。
  factory AlbumRules.fromJson(Map<String, dynamic> json) {
    final rawDateRange = json['dateRange'] as Map<String, dynamic>?;
    final rawKeywords =
        json['keywords'] as List<dynamic>? ?? const <dynamic>[];
    return AlbumRules(
      dateRange: rawDateRange == null ? null : DateRange.fromJson(rawDateRange),
      location: json['location'] as String?,
      keywords: rawKeywords.map((e) => e as String).toList(growable: false),
    );
  }

  /// 时间范围过滤条件。
  final DateRange? dateRange;

  /// 地理位置关键字。
  final String? location;

  /// 分类识别标签关键字列表。
  final List<String> keywords;

  /// 序列化为 JSON 映射。
  Map<String, dynamic> toJson() => <String, dynamic>{
        'dateRange': dateRange?.toJson(),
        'location': location,
        'keywords': keywords,
      };

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other is! AlbumRules ||
        runtimeType != other.runtimeType ||
        dateRange != other.dateRange ||
        location != other.location ||
        keywords.length != other.keywords.length) {
      return false;
    }
    for (var i = 0; i < keywords.length; i++) {
      if (keywords[i] != other.keywords[i]) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode =>
      Object.hash(dateRange, location, Object.hashAll(keywords));
}

/// 自定义智能相册定义。
class SmartAlbumDefinition {
  /// 创建一个智能相册定义。
  const SmartAlbumDefinition({
    required this.id,
    required this.name,
    required this.rules,
  });

  /// 从 JSON 映射反序列化智能相册定义。
  factory SmartAlbumDefinition.fromJson(Map<String, dynamic> json) {
    return SmartAlbumDefinition(
      id: json['id'] as String,
      name: json['name'] as String,
      rules: AlbumRules.fromJson(
        (json['rules'] as Map<String, dynamic>?) ?? const <String, dynamic>{},
      ),
    );
  }

  /// 唯一标识。
  final String id;

  /// 相册名称。
  final String name;

  /// 过滤规则集合。
  final AlbumRules rules;

  /// 序列化为 JSON 映射。
  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'rules': rules.toJson(),
      };

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is SmartAlbumDefinition &&
            runtimeType == other.runtimeType &&
            id == other.id &&
            name == other.name &&
            rules == other.rules;
  }

  @override
  int get hashCode => Object.hash(id, name, rules);
}
