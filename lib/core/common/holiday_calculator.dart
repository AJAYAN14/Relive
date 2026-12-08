import 'lunar_calendar.dart';

/// 节日与农历特殊日期计算工具。
abstract final class HolidayCalculator {
  /// 根据公历日期计算对应的节日标准标识键，无节日时返回 null。
  static String? getHolidayKey(DateTime date) {
    final month = date.month;
    final day = date.day;

    if (month == 1 && day == 1) {
      return "New Year's Day";
    }
    if (month == 2 && day == 14) {
      return "Valentine's Day";
    }
    if (month == 5 && day >= 1 && day <= 5) {
      return 'Labor Day Holiday';
    }
    if (month == 6 && day == 1) {
      return "Children's Day";
    }
    if (month == 10 && day >= 1 && day <= 7) {
      return 'National Day Holiday';
    }

    final lunar = LunarCalendar.fromSolar(date);
    if (lunar != null && !lunar.isLeapMonth) {
      if (lunar.month == 1 && lunar.day >= 1 && lunar.day <= 7) {
        return 'Spring Festival';
      }
      if (lunar.month == 5 && lunar.day == 5) {
        return 'Dragon Boat Festival';
      }
      if (lunar.month == 8 && lunar.day == 15) {
        return 'Mid-Autumn Festival';
      }
    }

    return null;
  }
}
