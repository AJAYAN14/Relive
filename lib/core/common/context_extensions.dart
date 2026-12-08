import 'package:flutter/widgets.dart';

import '../../l10n/app_localizations.dart';

/// 本地化文案便捷访问扩展。
extension ReliveBuildContextExtension on BuildContext {
  /// 获取当前上下文的多语言文案对象。
  AppLocalizations get l10n => AppLocalizations.of(this);
}
