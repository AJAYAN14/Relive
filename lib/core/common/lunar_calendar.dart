/// 农历日期结构体。
class LunarDate {
  /// 创建一个农历日期实例。
  const LunarDate({
    required this.year,
    required this.month,
    required this.day,
    required this.isLeapMonth,
  });

  /// 农历年份（1900–2100）。
  final int year;

  /// 农历月份（1–12）。
  final int month;

  /// 农历日期（1–30）。
  final int day;

  /// 是否处于闰月。
  final bool isLeapMonth;
}

/// 1900–2100 年中国农历公历转换工具。
abstract final class LunarCalendar {
  // 每条 20 位编码：[16] 闰月是否大月(30天)，[15..4] 1~12月大小(1=30,0=29)，[3..0] 闰月月份(0=无)
  static const List<int> _lunarInfo = <int>[
    0x04bd8, 0x04ae0, 0x0a570, 0x054d5, 0x0d260, 0x0d950, 0x16554, 0x056a0,
    0x09ad0, 0x055d2, 0x04ae0, 0x0a5b6, 0x0a4d0, 0x0d250, 0x1d255, 0x0b540,
    0x0d6a0, 0x0ada2, 0x095b0, 0x14977, 0x04970, 0x0a4b0, 0x0b4b5, 0x06a50,
    0x06d40, 0x1ab54, 0x02b60, 0x09570, 0x052f2, 0x04970, 0x06566, 0x0d4a0,
    0x0ea50, 0x06e95, 0x05ad0, 0x02b60, 0x186e3, 0x092e0, 0x1c8d7, 0x0c950,
    0x0d4a0, 0x1d8a6, 0x0b550, 0x056a0, 0x1a5b4, 0x025d0, 0x092d0, 0x0d2b2,
    0x0a950, 0x0b557, 0x06ca0, 0x0b550, 0x15355, 0x04da0, 0x0a5b0, 0x14573,
    0x052b0, 0x0a9a8, 0x0e950, 0x06aa0, 0x0aea6, 0x0ab50, 0x04b60, 0x0aae4,
    0x0a570, 0x05260, 0x0f263, 0x0d950, 0x05b57, 0x056a0, 0x096d0, 0x04dd5,
    0x04ad0, 0x0a4d0, 0x0d4d4, 0x0d250, 0x0d558, 0x0b540, 0x0b6a0, 0x195a6,
    0x095b0, 0x049b0, 0x0a974, 0x0a4b0, 0x0b27a, 0x06a50, 0x06d40, 0x0af46,
    0x0ab60, 0x09570, 0x04af5, 0x04970, 0x064b0, 0x074a3, 0x0ea50, 0x06b58,
    0x055c0, 0x0ab60, 0x096d5, 0x092e0, 0x0c960, 0x0d954, 0x0d4a0, 0x0da50,
    0x07552, 0x056a0, 0x0abb7, 0x025d0, 0x092d0, 0x0cab5, 0x0a950, 0x0b4a0,
    0x0baa4, 0x0ad50, 0x055d9, 0x04ba0, 0x0a5b0, 0x15176, 0x052b0, 0x0a930,
    0x07954, 0x06aa0, 0x0ad50, 0x05b52, 0x04b60, 0x0a6e6, 0x0a4e0, 0x0d260,
    0x0ea65, 0x0d530, 0x05aa0, 0x076a3, 0x096d0, 0x04afb, 0x04ad0, 0x0a4d0,
    0x1d0b6, 0x0d250, 0x0d520, 0x0dd45, 0x0b5a0, 0x056d0, 0x055b2, 0x049b0,
    0x0a577, 0x0a4b0, 0x0aa50, 0x1b255, 0x06d20, 0x0ada0, 0x14b63, 0x09370,
    0x049f8, 0x04970, 0x064b0, 0x168a6, 0x0ea50, 0x06b20, 0x1a6c4, 0x0aae0,
    0x0a2e0, 0x0d2e3, 0x0c960, 0x0d557, 0x0d4a0, 0x0da50, 0x05d55, 0x056a0,
    0x0a6d0, 0x055d4, 0x052d0, 0x0a9b8, 0x0a950, 0x0b4a0, 0x0b6a6, 0x0ad50,
    0x055a0, 0x0aba4, 0x0a5b0, 0x052b0, 0x0b273, 0x06930, 0x07337, 0x06aa0,
    0x0ad50, 0x14b55, 0x04b60, 0x0a570, 0x054e4, 0x0d160, 0x0e968, 0x0d520,
    0x0daa0, 0x16aa6, 0x056d0, 0x04ae0, 0x0a9d4, 0x0a2d0, 0x0d150, 0x0f252,
    0x0d520,
  ];

  static final DateTime _baseUtc = DateTime.utc(1900, 1, 31);

  /// 将公历日期转换为对应的农历日期；超出 1900–2100 范围时返回 null。
  static LunarDate? fromSolar(DateTime date) {
    final targetUtc = DateTime.utc(date.year, date.month, date.day);
    var offset = targetUtc.difference(_baseUtc).inDays;
    if (offset < 0) {
      return null;
    }

    var year = 1900;
    while (year <= 2100) {
      final daysInYear = _lunarYearDays(year);
      if (offset < daysInYear) {
        break;
      }
      offset -= daysInYear;
      year++;
    }
    if (year > 2100) {
      return null;
    }

    final leapMonth = _leapMonth(year);
    var isLeap = false;
    var month = 1;

    while (month <= 12) {
      final monthDays = _monthDays(year, month);
      if (offset < monthDays) {
        isLeap = false;
        break;
      }
      offset -= monthDays;

      if (leapMonth == month) {
        final leapDays = _leapMonthDays(year);
        if (offset < leapDays) {
          isLeap = true;
          break;
        }
        offset -= leapDays;
      }

      month++;
    }

    return LunarDate(
      year: year,
      month: month,
      day: offset + 1,
      isLeapMonth: isLeap,
    );
  }

  static int _lunarYearDays(int year) {
    var sum = 348;
    final info = _lunarInfo[year - 1900];
    for (var mask = 0x8000; mask > 0x8; mask >>= 1) {
      if ((info & mask) != 0) {
        sum += 1;
      }
    }
    return sum + _leapMonthDays(year);
  }

  static int _leapMonth(int year) => _lunarInfo[year - 1900] & 0xf;

  static int _leapMonthDays(int year) {
    if (_leapMonth(year) == 0) {
      return 0;
    }
    return (_lunarInfo[year - 1900] & 0x10000) != 0 ? 30 : 29;
  }

  static int _monthDays(int year, int month) {
    return (_lunarInfo[year - 1900] & (0x10000 >> month)) != 0 ? 30 : 29;
  }
}
