import 'dart:ui';

/// 应用程序支持的语言枚举。
enum AppLanguage {
  english('en', 'English'),
  simplifiedChinese('zh-SC', '简体中文'),
  traditionalChinese('zh-TC', '繁体中文'),
  korean('ko', '한국어'),
  japanese('ja', '日本語'),
  french('fr', 'Français'),
  german('de', 'Deutsch'),
  italian('it', 'Italiano'),
  portuguese('pt', 'Português'),
  spanish('es', 'Español'),
  russian('ru', 'Русский'),
  thai('th', 'ไทย'),
  vietnamese('vi', 'Tiếng Việt'),
  indonesian('id', 'Bahasa Indonesia'),
  arabic('ar', 'العربية');

  const AppLanguage(this.code, this.displayName);

  /// 语言代码标识符。
  final String code;

  /// 语言原生名称展示文本。
  final String displayName;

  /// 根据持久化语言码解析语言枚举，兼容历史中文代码格式。
  static AppLanguage fromCode(String? code) {
    if (code == null || code.isEmpty) {
      return AppLanguage.english;
    }
    final normalizedCode = switch (code) {
      'zh-CN' => 'zh-SC',
      'zh-TW' => 'zh-TC',
      _ => code,
    };
    for (final lang in AppLanguage.values) {
      if (lang.code == normalizedCode) {
        return lang;
      }
    }
    return AppLanguage.english;
  }

  /// 根据系统语言环境匹配对应的应用语言枚举。
  static AppLanguage fromPlatformLocale(Locale locale) {
    switch (locale.languageCode) {
      case 'zh':
        final country = locale.countryCode?.toUpperCase();
        final script = locale.scriptCode;
        if (script == 'Hant' ||
            country == 'TW' ||
            country == 'HK' ||
            country == 'MO') {
          return AppLanguage.traditionalChinese;
        }
        return AppLanguage.simplifiedChinese;
      case 'ko':
        return AppLanguage.korean;
      case 'ja':
        return AppLanguage.japanese;
      case 'fr':
        return AppLanguage.french;
      case 'de':
        return AppLanguage.german;
      case 'it':
        return AppLanguage.italian;
      case 'pt':
        return AppLanguage.portuguese;
      case 'es':
        return AppLanguage.spanish;
      case 'ru':
        return AppLanguage.russian;
      case 'th':
        return AppLanguage.thai;
      case 'vi':
        return AppLanguage.vietnamese;
      case 'id':
        return AppLanguage.indonesian;
      case 'ar':
        return AppLanguage.arabic;
      default:
        return AppLanguage.english;
    }
  }

  /// 转换为对应的 Flutter [Locale]。
  Locale toLocale() {
    return switch (this) {
      AppLanguage.simplifiedChinese => const Locale('zh'),
      AppLanguage.traditionalChinese =>
        const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
      _ => Locale(code),
    };
  }

  /// 映射到当前已生成本地化资源支持的 [Locale]，未覆盖语种回退至英文。
  Locale toSupportedLocale(Iterable<Locale> supportedLocales) {
    final target = toLocale();
    for (final locale in supportedLocales) {
      if (locale.languageCode == target.languageCode &&
          locale.scriptCode == target.scriptCode) {
        return locale;
      }
    }
    if (this == AppLanguage.simplifiedChinese) {
      for (final locale in supportedLocales) {
        if (locale.languageCode == 'zh') {
          return locale;
        }
      }
    }
    return const Locale('en');
  }
}
