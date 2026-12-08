import 'package:flutter_test/flutter_test.dart';
import 'package:relive/core/common/holiday_calculator.dart';
import 'package:relive/core/common/lunar_calendar.dart';
import 'package:relive/core/common/media_format_extensions.dart';

void main() {
  group('HolidayCalculator & LunarCalendar', () {
    test('detects solar holidays accurately', () {
      expect(
        HolidayCalculator.getHolidayKey(DateTime(2026, 1, 1)),
        equals("New Year's Day"),
      );
      expect(
        HolidayCalculator.getHolidayKey(DateTime(2026, 2, 14)),
        equals("Valentine's Day"),
      );
      expect(
        HolidayCalculator.getHolidayKey(DateTime(2026, 5, 3)),
        equals('Labor Day Holiday'),
      );
      expect(
        HolidayCalculator.getHolidayKey(DateTime(2026, 6, 1)),
        equals("Children's Day"),
      );
      expect(
        HolidayCalculator.getHolidayKey(DateTime(2026, 10, 5)),
        equals('National Day Holiday'),
      );
    });

    test('detects lunar holidays and ignores leap months', () {
      expect(
        HolidayCalculator.getHolidayKey(DateTime(2023, 1, 22)),
        equals('Spring Festival'),
      );
      expect(
        HolidayCalculator.getHolidayKey(DateTime(2023, 1, 28)),
        equals('Spring Festival'),
      );
      expect(HolidayCalculator.getHolidayKey(DateTime(2023, 1, 29)), isNull);

      final leapFeb2023 = LunarCalendar.fromSolar(DateTime(2023, 3, 22));
      expect(leapFeb2023?.month, equals(2));
      expect(leapFeb2023?.day, equals(1));
      expect(leapFeb2023?.isLeapMonth, isTrue);

      expect(
        HolidayCalculator.getHolidayKey(DateTime(2023, 6, 22)),
        equals('Dragon Boat Festival'),
      );
      expect(
        HolidayCalculator.getHolidayKey(DateTime(2023, 9, 29)),
        equals('Mid-Autumn Festival'),
      );

      expect(
        HolidayCalculator.getHolidayKey(DateTime(2025, 1, 29)),
        equals('Spring Festival'),
      );
      final leapJune2025 = LunarCalendar.fromSolar(DateTime(2025, 7, 25));
      expect(leapJune2025?.month, equals(6));
      expect(leapJune2025?.isLeapMonth, isTrue);
      final midAutumn2025 = LunarCalendar.fromSolar(DateTime(2025, 10, 6));
      expect(midAutumn2025?.month, equals(8));
      expect(midAutumn2025?.day, equals(15));
      expect(midAutumn2025?.isLeapMonth, isFalse);
      expect(
        HolidayCalculator.getHolidayKey(DateTime(2025, 10, 6)),
        equals('National Day Holiday'),
      );

      expect(
        HolidayCalculator.getHolidayKey(DateTime(2026, 2, 17)),
        equals('Spring Festival'),
      );
      expect(
        HolidayCalculator.getHolidayKey(DateTime(2026, 6, 19)),
        equals('Dragon Boat Festival'),
      );
      expect(
        HolidayCalculator.getHolidayKey(DateTime(2026, 9, 25)),
        equals('Mid-Autumn Festival'),
      );
    });
  });

  group('Media format extensions', () {
    test('formats shutter speed identically to original helper', () {
      expect('--'.toFormattedShutterSpeed(), equals('--'));
      expect('0.01'.toFormattedShutterSpeed(), equals('1/100s'));
      expect('0.004'.toFormattedShutterSpeed(), equals('1/250s'));
      expect('2.0'.toFormattedShutterSpeed(), equals('2s'));
      expect('1.5'.toFormattedShutterSpeed(), equals('1.5s'));
      expect('invalid'.toFormattedShutterSpeed(), equals('invalid'));
    });

    test('formats file size identically to original helper', () {
      expect(0.toFormattedFileSize(), equals('0 B'));
      expect(512.toFormattedFileSize(), equals('512 B'));
      expect(1024.toFormattedFileSize(), equals('1.0 KB'));
      expect((1536 * 1024).toFormattedFileSize(), equals('1.5 MB'));
    });
  });
}
