import 'dart:math' as math;

/// 媒体元数据格式化方法集合。
extension MediaStringFormatExtension on String {
  /// 将快门数值字符串格式化为易读格式（例如 "1/100s" 或 "2s"）。
  String toFormattedShutterSpeed() {
    if (this == '--') {
      return '--';
    }
    final value = double.tryParse(this);
    if (value == null) {
      return this;
    }
    if (value < 1.0 && value > 0) {
      final reciprocal = (1.0 / value).round();
      return '1/${reciprocal}s';
    }
    final text = value % 1.0 == 0.0 ? value.toInt().toString() : value.toString();
    return '${text}s';
  }
}

/// 文件体积字节数格式化方法集合。
extension MediaFileSizeExtension on int {
  /// 将字节数格式化为易读的文件体积单位（B、KB、MB、GB 等）。
  String toFormattedFileSize() {
    if (this <= 0) {
      return '0 B';
    }
    if (this < 1024) {
      return '$this B';
    }
    const unit = 1024;
    final exp = (math.log(toDouble()) / math.log(unit)).floor();
    const prefixes = 'KMGTPE';
    final prefix = prefixes[exp - 1];
    final value = this / math.pow(unit, exp);
    return '${value.toStringAsFixed(1)} ${prefix}B';
  }
}
