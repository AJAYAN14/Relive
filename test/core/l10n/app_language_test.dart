import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:relive/core/l10n/app_language.dart';

void main() {
  group('AppLanguage', () {
    test('contains all 15 supported languages', () {
      expect(AppLanguage.values.length, equals(15));
    });

    test('migrates legacy Chinese codes and falls back to English', () {
      expect(
        AppLanguage.fromCode('zh-CN'),
        equals(AppLanguage.simplifiedChinese),
      );
      expect(
        AppLanguage.fromCode('zh-TW'),
        equals(AppLanguage.traditionalChinese),
      );
      expect(AppLanguage.fromCode('ja'), equals(AppLanguage.japanese));
      expect(AppLanguage.fromCode('unknown'), equals(AppLanguage.english));
    });

    test('resolves platform locales accurately', () {
      expect(
        AppLanguage.fromPlatformLocale(const Locale('zh', 'CN')),
        equals(AppLanguage.simplifiedChinese),
      );
      expect(
        AppLanguage.fromPlatformLocale(const Locale('zh', 'TW')),
        equals(AppLanguage.traditionalChinese),
      );
      expect(
        AppLanguage.fromPlatformLocale(const Locale('ko')),
        equals(AppLanguage.korean),
      );
      expect(
        AppLanguage.fromPlatformLocale(const Locale('sv')),
        equals(AppLanguage.english),
      );
    });

    test('maps to supported locales with safe fallback', () {
      const supported = <Locale>[Locale('en'), Locale('zh')];
      expect(
        AppLanguage.simplifiedChinese.toSupportedLocale(supported),
        equals(const Locale('zh')),
      );
      expect(
        AppLanguage.japanese.toSupportedLocale(supported),
        equals(const Locale('en')),
      );
    });
  });
}
