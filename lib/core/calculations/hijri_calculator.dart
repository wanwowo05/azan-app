/// Hijri (Islamic Lunar) date representation.
class HijriDate {
  final int year;
  final int month; // 1..12
  final int day; // 1..30

  const HijriDate({
    required this.year,
    required this.month,
    required this.day,
  });

  static const List<String> monthNames = [
    'Muharram',
    'Safar',
    'Rabi\'ul Awwal',
    'Rabi\'ul Akhir',
    'Jumadil Awwal',
    'Jumadil Akhir',
    'Rajab',
    'Sha\'ban',
    'Ramadan',
    'Shawwal',
    'Dhul Qa\'dah',
    'Dhul Hijjah',
  ];

  static const List<String> arabicMonthNames = [
    'محرم',
    'صفر',
    'ربيع الأول',
    'ربيع الآخر',
    'جمادى الأولى',
    'جمادى الآخرة',
    'رجب',
    'شعبان',
    'رمضان',
    'شوال',
    'ذو القعدة',
    'ذو الحجة',
  ];

  String get monthName => monthNames[(month - 1).clamp(0, 11)];
  String get arabicMonthName => arabicMonthNames[(month - 1).clamp(0, 11)];

  String formatLong() => '$day $monthName $year H';
  String formatShort() => '$day ${monthName.split(' ').first} $year';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HijriDate &&
          year == other.year &&
          month == other.month &&
          day == other.day;

  @override
  int get hashCode => Object.hash(year, month, day);
}

enum FastingCategory {
  none,
  obligatoryRamadan,
  sunnahRecommended,
  prohibited,
}

class FastingDayInfo {
  final FastingCategory category;
  final List<String> badges;
  final String? advisoryNote;

  const FastingDayInfo({
    required this.category,
    required this.badges,
    this.advisoryNote,
  });

  bool get hasNotice => category != FastingCategory.none;
}

class HijriAgeReport {
  final HijriDate hijriBirthDate;
  final HijriDate hijriToday;
  final int years;
  final int months;
  final int days;
  final DateTime nextHijriBirthdayGregorian;

  const HijriAgeReport({
    required this.hijriBirthDate,
    required this.hijriToday,
    required this.years,
    required this.months,
    required this.days,
    required this.nextHijriBirthdayGregorian,
  });
}

/// Offline tabular Hijri calendar converter, fasting evaluator, and age calculator.
class HijriCalculator {
  static const int _islamicEpochJdn = 1948440;

  /// Converts a Gregorian date to a Hijri date with manual [offsetDays] (-2..+2).
  static HijriDate fromGregorian(DateTime date, {int offsetDays = 0}) {
    final shifted = DateTime(date.year, date.month, date.day)
        .add(Duration(days: offsetDays));
    final jdn = _gregorianToJdn(shifted.year, shifted.month, shifted.day);
    return _jdnToHijri(jdn);
  }

  /// Converts a Hijri date back to an approximate Gregorian local DateTime.
  static DateTime toGregorian(HijriDate hijri, {int offsetDays = 0}) {
    final jdn = _hijriToJdn(hijri.year, hijri.month, hijri.day);
    final greg = _jdnToGregorian(jdn);
    return greg.subtract(Duration(days: offsetDays));
  }

  /// Number of days in a Hijri month (29 or 30) in the tabular calendar.
  static int daysInHijriMonth(int year, int month) {
    if (month < 1 || month > 12) return 29;
    if (month.isOdd) return 30;
    if (month == 12 && isHijriLeapYear(year)) return 30;
    return 29;
  }

  /// Standard 11-in-30-year tabular Islamic leap year rule.
  static bool isHijriLeapYear(int year) {
    return ((11 * year + 14) % 30) < 11;
  }

  /// Evaluates Sunnah, obligatory, or prohibited fasting status for [gregorian].
  /// Prohibited days (Eid & Days of Tashriq) take strict precedence over Sunnah days.
  static FastingDayInfo evaluateFastingDay(
    DateTime gregorian, {
    int offsetDays = 0,
  }) {
    final hijri = fromGregorian(gregorian, offsetDays: offsetDays);
    final weekday = gregorian.weekday; // 1=Mon, 4=Thu

    // 1. Prohibited fasting days (Eid al-Fitr, Eid al-Adha, Days of Tashriq 11-13)
    if (hijri.month == 10 && hijri.day == 1) {
      return const FastingDayInfo(
        category: FastingCategory.prohibited,
        badges: ['Eid al-Fitr (Fasting Prohibited)'],
        advisoryNote: 'Fasting is forbidden on 1 Shawwal.',
      );
    }
    if (hijri.month == 12 && hijri.day == 10) {
      return const FastingDayInfo(
        category: FastingCategory.prohibited,
        badges: ['Eid al-Adha (Fasting Prohibited)'],
        advisoryNote: 'Fasting is forbidden on 10 Dhul Hijjah.',
      );
    }
    if (hijri.month == 12 && hijri.day >= 11 && hijri.day <= 13) {
      return const FastingDayInfo(
        category: FastingCategory.prohibited,
        badges: ['Days of Tashriq (Fasting Prohibited)'],
        advisoryNote:
            '11–13 Dhul Hijjah are Days of Tashriq; fasting is prohibited.',
      );
    }

    // 2. Obligatory Ramadan
    if (hijri.month == 9) {
      return FastingDayInfo(
        category: FastingCategory.obligatoryRamadan,
        badges: ['Ramadan Day ${hijri.day}'],
        advisoryNote: 'Obligatory fast of Ramadan.',
      );
    }

    // 3. Sunnah fasting indicators
    final badges = <String>[];
    if (hijri.month == 12 && hijri.day == 9) {
      badges.add('Day of Arafah');
    } else if (hijri.month == 12 && hijri.day >= 1 && hijri.day <= 8) {
      badges.add('First 9 Days of Dhul Hijjah');
    }

    if (hijri.month == 1 && hijri.day == 9) {
      badges.add('Tasu\'a (9 Muharram)');
    } else if (hijri.month == 1 && hijri.day == 10) {
      badges.add('Ashura (10 Muharram)');
    } else if (hijri.month == 1 && hijri.day == 11) {
      badges.add('11 Muharram');
    }

    if (hijri.month == 10 && hijri.day >= 2) {
      badges.add('Six Days of Shawwal Window');
    }

    if (hijri.day >= 13 && hijri.day <= 15) {
      badges.add('Ayyamul Bidh (${hijri.day}th)');
    }

    if (weekday == DateTime.monday) {
      badges.add('Monday Sunnah Fast');
    } else if (weekday == DateTime.thursday) {
      badges.add('Thursday Sunnah Fast');
    }

    if (badges.isEmpty) {
      return const FastingDayInfo(
        category: FastingCategory.none,
        badges: [],
      );
    }

    return FastingDayInfo(
      category: FastingCategory.sunnahRecommended,
      badges: badges,
    );
  }

  /// Calculates Hijri birth date, exact Hijri age (years, months, days), and
  /// next Gregorian anniversary of the Hijri birthday.
  static HijriAgeReport calculateHijriBirthdayAndAge({
    required DateTime birthDate,
    required DateTime today,
    int offsetDays = 0,
  }) {
    final hBirth = fromGregorian(birthDate, offsetDays: offsetDays);
    final hToday = fromGregorian(today, offsetDays: offsetDays);

    var years = hToday.year - hBirth.year;
    var months = hToday.month - hBirth.month;
    var days = hToday.day - hBirth.day;

    if (days < 0) {
      months -= 1;
      var prevMonth = hToday.month - 1;
      var prevYear = hToday.year;
      if (prevMonth < 1) {
        prevMonth = 12;
        prevYear -= 1;
      }
      days += daysInHijriMonth(prevYear, prevMonth);
    }
    if (months < 0) {
      years -= 1;
      months += 12;
    }
    if (years < 0) {
      years = 0;
      months = 0;
      days = 0;
    }

    // Next Hijri birthday occurrence
    var nextYear = hToday.year;
    final passedThisYear = (hToday.month > hBirth.month) ||
        (hToday.month == hBirth.month && hToday.day > hBirth.day);
    if (passedThisYear) {
      nextYear += 1;
    }
    final clampedDay = hBirth.day.clamp(1, daysInHijriMonth(nextYear, hBirth.month));
    final nextGreg = toGregorian(
      HijriDate(year: nextYear, month: hBirth.month, day: clampedDay),
      offsetDays: offsetDays,
    );

    return HijriAgeReport(
      hijriBirthDate: hBirth,
      hijriToday: hToday,
      years: years,
      months: months,
      days: days,
      nextHijriBirthdayGregorian: nextGreg,
    );
  }

  static int _gregorianToJdn(int year, int month, int day) {
    final a = (14 - month) ~/ 12;
    final y = year + 4800 - a;
    final m = month + 12 * a - 3;
    return day +
        ((153 * m + 2) ~/ 5) +
        365 * y +
        (y ~/ 4) -
        (y ~/ 100) +
        (y ~/ 400) -
        32045;
  }

  static DateTime _jdnToGregorian(int jdn) {
    final a = jdn + 32044;
    final b = (4 * a + 3) ~/ 146097;
    final c = a - ((146097 * b) ~/ 4);
    final d = (4 * c + 3) ~/ 1461;
    final e = c - ((1461 * d) ~/ 4);
    final m = (5 * e + 2) ~/ 153;
    final day = e - ((153 * m + 2) ~/ 5) + 1;
    final month = m + 3 - 12 * (m ~/ 10);
    final year = 100 * b + d - 4800 + (m ~/ 10);
    return DateTime(year, month, day);
  }

  static int _hijriToJdn(int year, int month, int day) {
    return day +
        (29.5 * (month - 1)).ceil() +
        (year - 1) * 354 +
        ((3 + 11 * year) ~/ 30) +
        _islamicEpochJdn -
        1;
  }

  static HijriDate _jdnToHijri(int jdn) {
    final l = jdn - _islamicEpochJdn + 10632;
    final n = (l - 1) ~/ 10631;
    final l1 = l - 10631 * n + 354;
    final j = ((10985 - l1) ~/ 5316) * ((50 * l1) ~/ 17719) +
        (l1 ~/ 5670) * ((43 * l1) ~/ 15238);
    final l2 = l1 -
        ((30 - j) ~/ 15) * ((17719 * j) ~/ 50) -
        (j ~/ 16) * ((15238 * j) ~/ 43) +
        29;
    final month = (24 * l2) ~/ 709;
    final day = l2 - ((709 * month) ~/ 24);
    final year = 30 * n + j - 30;
    return HijriDate(year: year, month: month, day: day);
  }
}
