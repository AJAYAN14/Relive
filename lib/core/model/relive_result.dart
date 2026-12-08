/// 统一业务异常模型。
class ReliveException implements Exception {
  /// 创建一个业务异常实例。
  const ReliveException({
    required this.code,
    required this.message,
    this.cause,
  });

  /// 结构化错误编码。
  final String code;

  /// 错误描述信息。
  final String message;

  /// 原始底层异常对象。
  final Object? cause;

  @override
  String toString() => 'ReliveException(code: $code, message: $message)';
}

/// 跨层统一操作结果密封类。
sealed class ReliveResult<T> {
  const ReliveResult();
}

/// 操作成功结果。
final class ReliveSuccess<T> extends ReliveResult<T> {
  /// 创建成功结果包装。
  const ReliveSuccess(this.value);

  /// 成功载荷数据。
  final T value;
}

/// 操作失败结果。
final class ReliveFailure<T> extends ReliveResult<T> {
  /// 创建失败结果包装。
  const ReliveFailure(this.exception);

  /// 结构化异常对象。
  final ReliveException exception;
}
