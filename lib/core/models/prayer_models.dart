/// Prayer and Sunnah windows supported by the offline schedule engine.
enum PrayerWindow {
  suhoor,
  imsak,
  fajr,
  sunrise,
  ishraq,
  duha,
  dhuhr,
  asr,
  maghrib,
  isha,
  qiyam;

  /// Whether this window is one of the 5 obligatory daily prayers.
  bool get isObligatory =>
      this == PrayerWindow.fajr ||
      this == PrayerWindow.dhuhr ||
      this == PrayerWindow.asr ||
      this == PrayerWindow.maghrib ||
      this == PrayerWindow.isha;

  /// Whether this window is an optional Sunnah / fasting marker.
  bool get isSunnahWindow => !isObligatory;

  /// Human-readable display label.
  String get displayName {
    switch (this) {
      case PrayerWindow.suhoor:
        return 'Suhoor';
      case PrayerWindow.imsak:
        return 'Imsak';
      case PrayerWindow.fajr:
        return 'Fajr';
      case PrayerWindow.sunrise:
        return 'Shuruq';
      case PrayerWindow.ishraq:
        return 'Ishraq';
      case PrayerWindow.duha:
        return 'Duha';
      case PrayerWindow.dhuhr:
        return 'Dhuhr';
      case PrayerWindow.asr:
        return 'Asr';
      case PrayerWindow.maghrib:
        return 'Maghrib';
      case PrayerWindow.isha:
        return 'Isha';
      case PrayerWindow.qiyam:
        return 'Qiyam';
    }
  }

  /// Arabic script label shown alongside prayer names.
  String get arabicName {
    switch (this) {
      case PrayerWindow.suhoor:
        return 'السحور';
      case PrayerWindow.imsak:
        return 'الإمساك';
      case PrayerWindow.fajr:
        return 'الفجر';
      case PrayerWindow.sunrise:
        return 'الشروق';
      case PrayerWindow.ishraq:
        return 'الإشراق';
      case PrayerWindow.duha:
        return 'الضحى';
      case PrayerWindow.dhuhr:
        return 'الظهر';
      case PrayerWindow.asr:
        return 'العصر';
      case PrayerWindow.maghrib:
        return 'المغرب';
      case PrayerWindow.isha:
        return 'العشاء';
      case PrayerWindow.qiyam:
        return 'قيام الليل';
    }
  }

  static PrayerWindow? tryParse(String? raw) {
    if (raw == null) return null;
    for (final value in PrayerWindow.values) {
      if (value.name == raw) return value;
    }
    return null;
  }
}

/// Official regional religious authorities with localized timetables & parameters.
enum RegionalAuthority {
  none,
  jakim,
  muis,
  kheu,
  kemenag,
  fianz;

  String get shortLabel {
    switch (this) {
      case RegionalAuthority.none:
        return 'Global';
      case RegionalAuthority.jakim:
        return 'JAKIM';
      case RegionalAuthority.muis:
        return 'MUIS';
      case RegionalAuthority.kheu:
        return 'KHEU';
      case RegionalAuthority.kemenag:
        return 'KEMENAG';
      case RegionalAuthority.fianz:
        return 'FIANZ';
    }
  }

  String get fullName {
    switch (this) {
      case RegionalAuthority.none:
        return 'Global Astronomical Method';
      case RegionalAuthority.jakim:
        return 'JAKIM (Malaysia)';
      case RegionalAuthority.muis:
        return 'MUIS (Singapore)';
      case RegionalAuthority.kheu:
        return 'KHEU (Brunei Darussalam)';
      case RegionalAuthority.kemenag:
        return 'KEMENAG (Indonesia)';
      case RegionalAuthority.fianz:
        return 'FIANZ (New Zealand)';
    }
  }

  CalculationMethod get defaultMethod {
    switch (this) {
      case RegionalAuthority.none:
        return CalculationMethod.mwl;
      case RegionalAuthority.jakim:
        return CalculationMethod.jakimOfficial;
      case RegionalAuthority.muis:
        return CalculationMethod.muisOfficial;
      case RegionalAuthority.kheu:
        return CalculationMethod.kheuOfficial;
      case RegionalAuthority.kemenag:
        return CalculationMethod.kemenagOfficial;
      case RegionalAuthority.fianz:
        return CalculationMethod.fianzOfficial;
    }
  }

  static RegionalAuthority fromName(String? raw) {
    for (final value in RegionalAuthority.values) {
      if (value.name == raw) return value;
    }
    return RegionalAuthority.none;
  }
}

/// Supported global, regional, and custom prayer calculation presets.
enum CalculationMethod {
  mwl,
  ummAlQura,
  egyptian,
  karachi,
  moonsightingCommittee,
  dubai,
  kuwait,
  qatar,
  jakimOfficial,
  muisOfficial,
  kheuOfficial,
  kemenagOfficial,
  fianzOfficial,
  custom;

  String get displayName {
    switch (this) {
      case CalculationMethod.mwl:
        return 'Muslim World League (MWL)';
      case CalculationMethod.ummAlQura:
        return 'Umm al-Qura University, Makkah';
      case CalculationMethod.egyptian:
        return 'Egyptian General Authority';
      case CalculationMethod.karachi:
        return 'University of Islamic Sciences, Karachi';
      case CalculationMethod.moonsightingCommittee:
        return 'Moonsighting Committee Worldwide';
      case CalculationMethod.dubai:
        return 'Dubai (IACAD)';
      case CalculationMethod.kuwait:
        return 'Kuwait';
      case CalculationMethod.qatar:
        return 'Qatar';
      case CalculationMethod.jakimOfficial:
        return 'JAKIM Official (Malaysia)';
      case CalculationMethod.muisOfficial:
        return 'MUIS Official (Singapore)';
      case CalculationMethod.kheuOfficial:
        return 'KHEU Official (Brunei)';
      case CalculationMethod.kemenagOfficial:
        return 'KEMENAG Official (Indonesia)';
      case CalculationMethod.fianzOfficial:
        return 'FIANZ Official (New Zealand)';
      case CalculationMethod.custom:
        return 'Custom Angles & Offsets';
    }
  }

  RegionalAuthority get linkedAuthority {
    switch (this) {
      case CalculationMethod.jakimOfficial:
        return RegionalAuthority.jakim;
      case CalculationMethod.muisOfficial:
        return RegionalAuthority.muis;
      case CalculationMethod.kheuOfficial:
        return RegionalAuthority.kheu;
      case CalculationMethod.kemenagOfficial:
        return RegionalAuthority.kemenag;
      case CalculationMethod.fianzOfficial:
        return RegionalAuthority.fianz;
      default:
        return RegionalAuthority.none;
    }
  }

  static CalculationMethod fromName(String? raw) {
    for (final value in CalculationMethod.values) {
      if (value.name == raw) return value;
    }
    return CalculationMethod.mwl;
  }
}

/// Juristic school for Asr shadow factor.
enum AsrMadhab {
  shafi, // Shadow factor 1 (Shafi'i, Maliki, Hanbali)
  hanafi; // Shadow factor 2

  String get displayName =>
      this == AsrMadhab.shafi ? 'Shafi\'i / Standard (1x)' : 'Hanafi (2x)';

  int get shadowFactor => this == AsrMadhab.shafi ? 1 : 2;

  static AsrMadhab fromName(String? raw) =>
      raw == AsrMadhab.hanafi.name ? AsrMadhab.hanafi : AsrMadhab.shafi;
}

/// High-latitude night-portion fallback rule for twilight beyond 48 deg.
enum HighLatitudeRule {
  none,
  middleOfNight,
  seventhOfNight,
  twilightAngle;

  String get displayName {
    switch (this) {
      case HighLatitudeRule.none:
        return 'None';
      case HighLatitudeRule.middleOfNight:
        return 'Middle of the Night (1/2)';
      case HighLatitudeRule.seventhOfNight:
        return 'Seventh of the Night (1/7)';
      case HighLatitudeRule.twilightAngle:
        return 'Twilight Angle Ratio (A/60)';
    }
  }

  static HighLatitudeRule fromName(String? raw) {
    for (final value in HighLatitudeRule.values) {
      if (value.name == raw) return value;
    }
    return HighLatitudeRule.seventhOfNight;
  }
}

/// Custom angle, Sunnah lead/lag, and per-prayer minute offsets.
class CustomCalculationParams {
  final double fajrAngle;
  final double ishaAngle;
  final int? ishaIntervalMinutes;
  final AsrMadhab madhab;
  final HighLatitudeRule highLatitudeRule;
  final Map<PrayerWindow, int> manualOffsetsMinutes;
  final int suhoorLeadMinutes;
  final int imsakLeadMinutes;
  final int ishraqLagMinutes;
  final int duhaLagMinutes;

  const CustomCalculationParams({
    this.fajrAngle = 18.0,
    this.ishaAngle = 17.0,
    this.ishaIntervalMinutes,
    this.madhab = AsrMadhab.shafi,
    this.highLatitudeRule = HighLatitudeRule.seventhOfNight,
    this.manualOffsetsMinutes = const {},
    this.suhoorLeadMinutes = 35,
    this.imsakLeadMinutes = 10,
    this.ishraqLagMinutes = 15,
    this.duhaLagMinutes = 25,
  });

  int offsetFor(PrayerWindow window) => manualOffsetsMinutes[window] ?? 0;

  CustomCalculationParams copyWith({
    double? fajrAngle,
    double? ishaAngle,
    int? ishaIntervalMinutes,
    bool clearIshaInterval = false,
    AsrMadhab? madhab,
    HighLatitudeRule? highLatitudeRule,
    Map<PrayerWindow, int>? manualOffsetsMinutes,
    int? suhoorLeadMinutes,
    int? imsakLeadMinutes,
    int? ishraqLagMinutes,
    int? duhaLagMinutes,
  }) {
    return CustomCalculationParams(
      fajrAngle: fajrAngle ?? this.fajrAngle,
      ishaAngle: ishaAngle ?? this.ishaAngle,
      ishaIntervalMinutes: clearIshaInterval
          ? null
          : (ishaIntervalMinutes ?? this.ishaIntervalMinutes),
      madhab: madhab ?? this.madhab,
      highLatitudeRule: highLatitudeRule ?? this.highLatitudeRule,
      manualOffsetsMinutes: manualOffsetsMinutes ?? this.manualOffsetsMinutes,
      suhoorLeadMinutes: suhoorLeadMinutes ?? this.suhoorLeadMinutes,
      imsakLeadMinutes: imsakLeadMinutes ?? this.imsakLeadMinutes,
      ishraqLagMinutes: ishraqLagMinutes ?? this.ishraqLagMinutes,
      duhaLagMinutes: duhaLagMinutes ?? this.duhaLagMinutes,
    );
  }

  Map<String, dynamic> toJson() => {
        'fajrAngle': fajrAngle,
        'ishaAngle': ishaAngle,
        'ishaIntervalMinutes': ishaIntervalMinutes,
        'madhab': madhab.name,
        'highLatitudeRule': highLatitudeRule.name,
        'manualOffsetsMinutes': {
          for (final entry in manualOffsetsMinutes.entries)
            entry.key.name: entry.value,
        },
        'suhoorLeadMinutes': suhoorLeadMinutes,
        'imsakLeadMinutes': imsakLeadMinutes,
        'ishraqLagMinutes': ishraqLagMinutes,
        'duhaLagMinutes': duhaLagMinutes,
      };

  factory CustomCalculationParams.fromJson(Map<String, dynamic> json) {
    final rawOffsets = json['manualOffsetsMinutes'];
    final parsedOffsets = <PrayerWindow, int>{};
    if (rawOffsets is Map) {
      for (final entry in rawOffsets.entries) {
        final w = PrayerWindow.tryParse(entry.key.toString());
        if (w != null && entry.value is num) {
          parsedOffsets[w] = (entry.value as num).toInt();
        }
      }
    }
    return CustomCalculationParams(
      fajrAngle: (json['fajrAngle'] as num?)?.toDouble() ?? 18.0,
      ishaAngle: (json['ishaAngle'] as num?)?.toDouble() ?? 17.0,
      ishaIntervalMinutes: (json['ishaIntervalMinutes'] as num?)?.toInt(),
      madhab: AsrMadhab.fromName(json['madhab']?.toString()),
      highLatitudeRule:
          HighLatitudeRule.fromName(json['highLatitudeRule']?.toString()),
      manualOffsetsMinutes: parsedOffsets,
      suhoorLeadMinutes: (json['suhoorLeadMinutes'] as num?)?.toInt() ?? 35,
      imsakLeadMinutes: (json['imsakLeadMinutes'] as num?)?.toInt() ?? 10,
      ishraqLagMinutes: (json['ishraqLagMinutes'] as num?)?.toInt() ?? 15,
      duhaLagMinutes: (json['duhaLagMinutes'] as num?)?.toInt() ?? 25,
    );
  }
}

/// Origin of a computed or cached daily schedule.
enum PrayerScheduleSource {
  officialRegionalTable,
  authorityCalibrated,
  astronomicalGlobal;

  String get badgeLabel {
    switch (this) {
      case PrayerScheduleSource.officialRegionalTable:
        return 'Official Timetable';
      case PrayerScheduleSource.authorityCalibrated:
        return 'Authority Calibrated';
      case PrayerScheduleSource.astronomicalGlobal:
        return 'Astronomical Offline';
    }
  }

  static PrayerScheduleSource fromName(String? raw) {
    for (final value in PrayerScheduleSource.values) {
      if (value.name == raw) return value;
    }
    return PrayerScheduleSource.astronomicalGlobal;
  }
}

/// Complete daily schedule for all obligatory prayers and Sunnah windows.
class DailyPrayerSchedule {
  final String dateIso; // YYYY-MM-DD
  final Map<PrayerWindow, DateTime> times;
  final CalculationMethod method;
  final RegionalAuthority authority;
  final String? zoneCode;
  final PrayerScheduleSource source;

  const DailyPrayerSchedule({
    required this.dateIso,
    required this.times,
    required this.method,
    required this.authority,
    required this.zoneCode,
    required this.source,
  });

  DateTime? timeOf(PrayerWindow window) => times[window];

  /// Returns the next upcoming prayer window after [now], or null if all today's
  /// windows have passed (caller can inspect tomorrow's Fajr).
  PrayerWindow? nextPrayer(
    DateTime now, {
    Set<PrayerWindow>? activeWindows,
  }) {
    final filter = activeWindows ??
        const {
          PrayerWindow.fajr,
          PrayerWindow.dhuhr,
          PrayerWindow.asr,
          PrayerWindow.maghrib,
          PrayerWindow.isha,
        };
    PrayerWindow? best;
    DateTime? bestTime;
    for (final window in PrayerWindow.values) {
      if (!filter.contains(window)) continue;
      final t = times[window];
      if (t == null) continue;
      if (t.isAfter(now)) {
        if (bestTime == null || t.isBefore(bestTime)) {
          best = window;
          bestTime = t;
        }
      }
    }
    return best;
  }

  /// Returns the most recent obligatory prayer window at or before [now].
  PrayerWindow? currentPrayer(DateTime now) {
    PrayerWindow? latest;
    DateTime? latestTime;
    for (final window in const [
      PrayerWindow.fajr,
      PrayerWindow.sunrise,
      PrayerWindow.dhuhr,
      PrayerWindow.asr,
      PrayerWindow.maghrib,
      PrayerWindow.isha,
    ]) {
      final t = times[window];
      if (t == null) continue;
      if (!t.isAfter(now)) {
        if (latestTime == null || t.isAfter(latestTime)) {
          latest = window;
          latestTime = t;
        }
      }
    }
    return latest;
  }

  /// Normalized progress [0.0..1.0] between previous obligatory/sunrise milestone
  /// and the next obligatory prayer window.
  double progressToNext(DateTime now, {DateTime? tomorrowFajr}) {
    final ordered = <DateTime>[];
    for (final w in const [
      PrayerWindow.fajr,
      PrayerWindow.dhuhr,
      PrayerWindow.asr,
      PrayerWindow.maghrib,
      PrayerWindow.isha,
    ]) {
      final t = times[w];
      if (t != null) ordered.add(t);
    }
    if (ordered.isEmpty) return 0.0;

    DateTime? prev;
    DateTime? next;
    for (final t in ordered) {
      if (!t.isAfter(now)) {
        prev = t;
      } else {
        next ??= t;
      }
    }
    if (next == null && tomorrowFajr != null) {
      next = tomorrowFajr;
    }
    if (prev == null || next == null) return 0.0;
    final total = next.difference(prev).inSeconds;
    if (total <= 0) return 0.0;
    final elapsed = now.difference(prev).inSeconds;
    return (elapsed / total).clamp(0.0, 1.0);
  }

  Map<String, dynamic> toJson() => {
        'dateIso': dateIso,
        'times': {
          for (final entry in times.entries)
            entry.key.name: entry.value.millisecondsSinceEpoch,
        },
        'method': method.name,
        'authority': authority.name,
        'zoneCode': zoneCode,
        'source': source.name,
      };

  factory DailyPrayerSchedule.fromJson(Map<String, dynamic> json) {
    final rawTimes = json['times'] as Map<String, dynamic>? ?? const {};
    final parsedTimes = <PrayerWindow, DateTime>{};
    for (final entry in rawTimes.entries) {
      final w = PrayerWindow.tryParse(entry.key);
      if (w != null && entry.value is num) {
        parsedTimes[w] =
            DateTime.fromMillisecondsSinceEpoch((entry.value as num).toInt());
      }
    }
    return DailyPrayerSchedule(
      dateIso: json['dateIso']?.toString() ?? '',
      times: parsedTimes,
      method: CalculationMethod.fromName(json['method']?.toString()),
      authority: RegionalAuthority.fromName(json['authority']?.toString()),
      zoneCode: json['zoneCode']?.toString(),
      source: PrayerScheduleSource.fromName(json['source']?.toString()),
    );
  }
}
