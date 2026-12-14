import 'package:azan_app/core/calculations/astronomical_math.dart';
import 'package:azan_app/core/calculations/hijri_calculator.dart';
import 'package:azan_app/core/models/location_models.dart';
import 'package:azan_app/core/models/prayer_models.dart';

class _MethodSpec {
  final double fajrAngle;
  final double ishaAngle;
  final int? ishaIntervalMinutes;
  final int? ramadanIshaIntervalMinutes;
  final Map<PrayerWindow, int> ihtiyatMinutes;
  final HighLatitudeRule defaultHighLat;

  const _MethodSpec({
    required this.fajrAngle,
    required this.ishaAngle,
    this.ishaIntervalMinutes,
    this.ramadanIshaIntervalMinutes,
    this.ihtiyatMinutes = const {},
    this.defaultHighLat = HighLatitudeRule.seventhOfNight,
  });
}

/// Offline prayer time & Sunnah window calculation engine supporting
/// JAKIM, MUIS, KHEU, KEMENAG, FIANZ, 8 global methods, and Custom mode.
class PrayerCalculator {
  static _MethodSpec _specFor(
    CalculationMethod method,
    CustomCalculationParams custom,
    String? zoneCode,
  ) {
    switch (method) {
      case CalculationMethod.mwl:
        return const _MethodSpec(fajrAngle: 18.0, ishaAngle: 17.0);
      case CalculationMethod.ummAlQura:
        return const _MethodSpec(
          fajrAngle: 18.5,
          ishaAngle: 0.0,
          ishaIntervalMinutes: 90,
          ramadanIshaIntervalMinutes: 120,
        );
      case CalculationMethod.egyptian:
        return const _MethodSpec(fajrAngle: 19.5, ishaAngle: 17.5);
      case CalculationMethod.karachi:
        return const _MethodSpec(fajrAngle: 18.0, ishaAngle: 18.0);
      case CalculationMethod.moonsightingCommittee:
        return const _MethodSpec(
          fajrAngle: 18.0,
          ishaAngle: 18.0,
          ihtiyatMinutes: {PrayerWindow.dhuhr: 5, PrayerWindow.maghrib: 3},
        );
      case CalculationMethod.dubai:
        return const _MethodSpec(fajrAngle: 18.2, ishaAngle: 18.2);
      case CalculationMethod.kuwait:
        return const _MethodSpec(fajrAngle: 18.0, ishaAngle: 17.5);
      case CalculationMethod.qatar:
        return const _MethodSpec(
          fajrAngle: 18.0,
          ishaAngle: 0.0,
          ishaIntervalMinutes: 90,
        );
      case CalculationMethod.jakimOfficial:
      case CalculationMethod.muisOfficial:
        return const _MethodSpec(
          fajrAngle: 20.0,
          ishaAngle: 18.0,
          ihtiyatMinutes: {
            PrayerWindow.fajr: 2,
            PrayerWindow.sunrise: -1,
            PrayerWindow.dhuhr: 2,
            PrayerWindow.asr: 1,
            PrayerWindow.maghrib: 2,
            PrayerWindow.isha: 2,
          },
        );
      case CalculationMethod.kheuOfficial:
        final districtOffset =
            zoneCode == 'BRN03' ? 3 : (zoneCode == 'BRN02' ? 1 : 0);
        return _MethodSpec(
          fajrAngle: 20.0,
          ishaAngle: 18.0,
          ihtiyatMinutes: {
            PrayerWindow.fajr: 2 + districtOffset,
            PrayerWindow.sunrise: -1 + districtOffset,
            PrayerWindow.dhuhr: 2 + districtOffset,
            PrayerWindow.asr: 1 + districtOffset,
            PrayerWindow.maghrib: 2 + districtOffset,
            PrayerWindow.isha: 2 + districtOffset,
          },
        );
      case CalculationMethod.kemenagOfficial:
        return const _MethodSpec(
          fajrAngle: 20.0,
          ishaAngle: 18.0,
          ihtiyatMinutes: {
            PrayerWindow.fajr: 2,
            PrayerWindow.sunrise: -2,
            PrayerWindow.dhuhr: 2,
            PrayerWindow.asr: 2,
            PrayerWindow.maghrib: 2,
            PrayerWindow.isha: 2,
          },
        );
      case CalculationMethod.fianzOfficial:
        return const _MethodSpec(
          fajrAngle: 18.0,
          ishaAngle: 18.0,
          defaultHighLat: HighLatitudeRule.seventhOfNight,
          ihtiyatMinutes: {
            PrayerWindow.dhuhr: 1,
            PrayerWindow.maghrib: 1,
          },
        );
      case CalculationMethod.custom:
        return _MethodSpec(
          fajrAngle: custom.fajrAngle,
          ishaAngle: custom.ishaAngle,
          ishaIntervalMinutes: custom.ishaIntervalMinutes,
          defaultHighLat: custom.highLatitudeRule,
        );
    }
  }

  /// Calculates a complete [DailyPrayerSchedule] for [date].
  static DailyPrayerSchedule calculateDay({
    required DateTime date,
    required UserLocation location,
    required CalculationMethod method,
    required CustomCalculationParams params,
    int hijriOffsetDays = 0,
    int? hijriMonthOverride,
  }) {
    final spec = _specFor(method, params, location.regionalZoneCode);
    final dayCore = _computeCoreHours(
      date: date,
      location: location,
      method: method,
      params: params,
      spec: spec,
      hijriOffsetDays: hijriOffsetDays,
      hijriMonthOverride: hijriMonthOverride,
    );

    final nextDate =
        DateTime(date.year, date.month, date.day).add(const Duration(days: 1));
    final nextDayCore = _computeCoreHours(
      date: nextDate,
      location: location,
      method: method,
      params: params,
      spec: spec,
      hijriOffsetDays: hijriOffsetDays,
      hijriMonthOverride: hijriMonthOverride,
    );

    final baseDate = DateTime(date.year, date.month, date.day);
    final fajrDt = _hoursToDateTime(baseDate, dayCore[PrayerWindow.fajr]!);
    final sunriseDt =
        _hoursToDateTime(baseDate, dayCore[PrayerWindow.sunrise]!);
    final dhuhrDt = _hoursToDateTime(baseDate, dayCore[PrayerWindow.dhuhr]!);
    final asrDt = _hoursToDateTime(baseDate, dayCore[PrayerWindow.asr]!);
    final maghribDt =
        _hoursToDateTime(baseDate, dayCore[PrayerWindow.maghrib]!);
    final ishaDt = _hoursToDateTime(baseDate, dayCore[PrayerWindow.isha]!);

    final nextFajrDt =
        _hoursToDateTime(nextDate, nextDayCore[PrayerWindow.fajr]!);

    // Sunnah & Fasting windows
    final imsakDt = fajrDt.subtract(Duration(
      minutes: params.imsakLeadMinutes - params.offsetFor(PrayerWindow.imsak),
    ));
    final suhoorDt = fajrDt.subtract(Duration(
      minutes: params.suhoorLeadMinutes - params.offsetFor(PrayerWindow.suhoor),
    ));
    final ishraqDt = sunriseDt.add(Duration(
      minutes: params.ishraqLagMinutes + params.offsetFor(PrayerWindow.ishraq),
    ));
    final duhaDt = sunriseDt.add(Duration(
      minutes: params.duhaLagMinutes + params.offsetFor(PrayerWindow.duha),
    ));

    // Last third of the Islamic night (Maghrib -> Next Day's Fajr)
    final nightDuration = nextFajrDt.difference(maghribDt);
    final qiyamDt = maghribDt
        .add(Duration(seconds: (nightDuration.inSeconds * 2) ~/ 3))
        .add(Duration(minutes: params.offsetFor(PrayerWindow.qiyam)));

    final authority = method.linkedAuthority != RegionalAuthority.none
        ? method.linkedAuthority
        : location.regionalAuthority;

    final source = authority != RegionalAuthority.none &&
            method.linkedAuthority != RegionalAuthority.none
        ? PrayerScheduleSource.authorityCalibrated
        : PrayerScheduleSource.astronomicalGlobal;

    return DailyPrayerSchedule(
      dateIso: formatDateIso(baseDate),
      times: {
        PrayerWindow.suhoor: suhoorDt,
        PrayerWindow.imsak: imsakDt,
        PrayerWindow.fajr: fajrDt,
        PrayerWindow.sunrise: sunriseDt,
        PrayerWindow.ishraq: ishraqDt,
        PrayerWindow.duha: duhaDt,
        PrayerWindow.dhuhr: dhuhrDt,
        PrayerWindow.asr: asrDt,
        PrayerWindow.maghrib: maghribDt,
        PrayerWindow.isha: ishaDt,
        PrayerWindow.qiyam: qiyamDt,
      },
      method: method,
      authority: authority,
      zoneCode: location.regionalZoneCode,
      source: source,
    );
  }

  static Map<PrayerWindow, double> _computeCoreHours({
    required DateTime date,
    required UserLocation location,
    required CalculationMethod method,
    required CustomCalculationParams params,
    required _MethodSpec spec,
    required int hijriOffsetDays,
    int? hijriMonthOverride,
  }) {
    final jd = AstronomicalMath.julianDay(date.year, date.month, date.day);
    final solar = AstronomicalMath.solarPosition(jd);
    final noon = AstronomicalMath.solarTransitHours(
      longitudeDeg: location.longitude,
      utcOffsetHours: location.utcOffsetHours,
      eqtHours: solar.equationOfTimeHours,
    );

    final sunDep = AstronomicalMath.sunriseDepressionDeg(location.elevation);
    final sunriseHa = AstronomicalMath.hourAngleForDepressionDeg(
          latitudeDeg: location.latitude,
          declinationRad: solar.declinationRad,
          depressionDeg: sunDep,
        ) ??
        6.0;

    final rawSunrise = noon - sunriseHa;
    final rawSunset = noon + sunriseHa;

    final fajrHa = AstronomicalMath.hourAngleForDepressionDeg(
      latitudeDeg: location.latitude,
      declinationRad: solar.declinationRad,
      depressionDeg: spec.fajrAngle,
    );
    final ishaHa = spec.ishaAngle > 0
        ? AstronomicalMath.hourAngleForDepressionDeg(
            latitudeDeg: location.latitude,
            declinationRad: solar.declinationRad,
            depressionDeg: spec.ishaAngle,
          )
        : null;

    final asrHa = AstronomicalMath.asrHourAngleHours(
          latitudeDeg: location.latitude,
          declinationRad: solar.declinationRad,
          shadowFactor: params.madhab.shadowFactor,
        ) ??
        3.5;

    final nightHours = 24.0 - (rawSunset - rawSunrise);
    final effectiveHighLat = method == CalculationMethod.custom
        ? params.highLatitudeRule
        : (params.highLatitudeRule != HighLatitudeRule.none
            ? params.highLatitudeRule
            : spec.defaultHighLat);

    // Compute raw Fajr & Isha with high-latitude safety clamping
    double rawFajr = fajrHa != null ? (noon - fajrHa) : (rawSunrise - 1.5);
    if (effectiveHighLat != HighLatitudeRule.none &&
        (location.latitude.abs() >= 45.0 || fajrHa == null)) {
      final capPortion = AstronomicalMath.nightPortion(
        rule: effectiveHighLat,
        angleDeg: spec.fajrAngle,
        nightDurationHours: nightHours,
      );
      if (fajrHa == null || (rawSunrise - rawFajr) > capPortion) {
        rawFajr = rawSunrise - capPortion;
      }
    }

    // Special seasonal latitude adjustment for Moonsighting Committee
    if (method == CalculationMethod.moonsightingCommittee) {
      final dy = _dayOfYear(date);
      final latAbs = location.latitude.abs();
      final a = 75.0 + 28.65 / 55.0 * latAbs;
      final b = 75.0 + 19.44 / 55.0 * latAbs;
      final c = 75.0 + 32.74 / 55.0 * latAbs;
      final d = 75.0 + 48.10 / 55.0 * latAbs;
      final dyy = location.latitude >= 0
          ? _daysSinceDec21(date)
          : _daysSinceJun21(date, dy);
      double fajrDiffMin;
      if (dyy < 91) {
        fajrDiffMin = a + (b - a) / 91.0 * dyy;
      } else if (dyy < 137) {
        fajrDiffMin = b + (c - b) / 46.0 * (dyy - 91);
      } else if (dyy < 183) {
        fajrDiffMin = c + (d - c) / 46.0 * (dyy - 137);
      } else if (dyy < 229) {
        fajrDiffMin = d + (c - d) / 46.0 * (dyy - 183);
      } else if (dyy < 275) {
        fajrDiffMin = c + (b - c) / 46.0 * (dyy - 229);
      } else {
        fajrDiffMin = b + (a - b) / 91.0 * (dyy - 275);
      }
      final seasonalFajr = rawSunrise - (fajrDiffMin / 60.0);
      if (seasonalFajr > rawFajr) {
        rawFajr = seasonalFajr;
      }
    }

    double rawIsha;
    if (spec.ishaIntervalMinutes != null) {
      final hijriMonth = hijriMonthOverride ??
          HijriCalculator.fromGregorian(date, offsetDays: hijriOffsetDays)
              .month;
      final intervalMin =
          (hijriMonth == 9 && spec.ramadanIshaIntervalMinutes != null)
              ? spec.ramadanIshaIntervalMinutes!
              : spec.ishaIntervalMinutes!;
      rawIsha = rawSunset + (intervalMin / 60.0);
    } else {
      rawIsha = ishaHa != null ? (noon + ishaHa) : (rawSunset + 1.5);
      if (effectiveHighLat != HighLatitudeRule.none &&
          (location.latitude.abs() >= 45.0 || ishaHa == null)) {
        final capPortion = AstronomicalMath.nightPortion(
          rule: effectiveHighLat,
          angleDeg: spec.ishaAngle,
          nightDurationHours: nightHours,
        );
        if (ishaHa == null || (rawIsha - rawSunset) > capPortion) {
          rawIsha = rawSunset + capPortion;
        }
      }
    }

    double applyMinutes(double hours, PrayerWindow window) {
      final ihtiyat = spec.ihtiyatMinutes[window] ?? 0;
      final manual = params.offsetFor(window);
      return hours + (ihtiyat + manual) / 60.0;
    }

    return {
      PrayerWindow.fajr: applyMinutes(rawFajr, PrayerWindow.fajr),
      PrayerWindow.sunrise: applyMinutes(rawSunrise, PrayerWindow.sunrise),
      PrayerWindow.dhuhr: applyMinutes(noon, PrayerWindow.dhuhr),
      PrayerWindow.asr: applyMinutes(noon + asrHa, PrayerWindow.asr),
      PrayerWindow.maghrib: applyMinutes(rawSunset, PrayerWindow.maghrib),
      PrayerWindow.isha: applyMinutes(rawIsha, PrayerWindow.isha),
    };
  }

  static DateTime _hoursToDateTime(DateTime dateOnly, double hours) {
    final totalMinutes = (hours * 60.0).round();
    return DateTime(dateOnly.year, dateOnly.month, dateOnly.day)
        .add(Duration(minutes: totalMinutes));
  }

  static int _dayOfYear(DateTime d) =>
      d.difference(DateTime(d.year, 1, 1)).inDays + 1;

  static int _daysSinceDec21(DateTime d) {
    final dec21 = DateTime(d.year - 1, 12, 21);
    final diff = d.difference(dec21).inDays;
    return diff >= 365 ? diff - 365 : diff;
  }

  static int _daysSinceJun21(DateTime d, int dy) {
    final jun21 = DateTime(d.year, 6, 21);
    final diff = d.difference(jun21).inDays;
    return diff < 0 ? dy + 173 : diff;
  }

  static String formatDateIso(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }
}
