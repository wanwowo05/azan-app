import 'dart:math' as math;

import 'package:azan_app/core/models/location_models.dart';
import 'package:azan_app/core/models/prayer_models.dart';
import 'package:azan_app/core/models/travel_models.dart';

enum JamakType {
  taqdim,
  takhir;

  String get displayName =>
      this == JamakType.taqdim ? 'Jamak Taqdim' : "Jamak Ta'khir";
}

enum JamakPair {
  dhuhrAsr,
  maghribIsha;

  String get displayName =>
      this == JamakPair.dhuhrAsr ? 'Dhuhr + Asr' : 'Maghrib + Isha';
}

/// Active Jamak (combined prayer) window for travelers.
class JamakWindowSummary {
  final JamakType type;
  final JamakPair pair;
  final String title;
  final String description;
  final DateTime windowStart;
  final DateTime windowEnd;

  const JamakWindowSummary({
    required this.type,
    required this.pair,
    required this.title,
    required this.description,
    required this.windowStart,
    required this.windowEnd,
  });

  Duration remaining(DateTime now) {
    final diff = windowEnd.difference(now);
    return diff.isNegative ? Duration.zero : diff;
  }
}

/// Rakaat guidance for each obligatory prayer under Musafir (Qasr) rules.
class QasrRakaatReminder {
  final PrayerWindow prayer;
  final int originalRakaat;
  final int qasrRakaat;
  final bool isShortened;
  final String label;

  const QasrRakaatReminder({
    required this.prayer,
    required this.originalRakaat,
    required this.qasrRakaat,
    required this.isShortened,
    required this.label,
  });
}

/// Aggregated Musafir eligibility, distance, active Jamak window, and Qasr guidance.
class MusafirStatus {
  final bool hasHomeBase;
  final double? distanceFromHomeKm;
  final double thresholdKm;
  final bool isDistanceEligible;
  final bool isMusafirActive;
  final bool shouldSuggestEnabling;
  final JamakWindowSummary? activeJamakWindow;
  final List<QasrRakaatReminder> qasrReminders;

  const MusafirStatus({
    required this.hasHomeBase,
    required this.distanceFromHomeKm,
    required this.thresholdKm,
    required this.isDistanceEligible,
    required this.isMusafirActive,
    required this.shouldSuggestEnabling,
    required this.activeJamakWindow,
    required this.qasrReminders,
  });
}

/// Pure-Dart Musafir distance, Jamak window, and Qasr rakaat calculations.
abstract final class MusafirCalculator {
  static const double _earthRadiusKm = 6371.0088;
  static const double defaultThresholdKm = 81.0;

  /// Great-circle Haversine distance in kilometers between [homeBase] and [currentLocation].
  static double distanceKm({
    required HomeBaseLocation homeBase,
    required UserLocation currentLocation,
  }) {
    const rad = math.pi / 180.0;
    final dLat = (currentLocation.latitude - homeBase.latitude) * rad;
    final dLng = (currentLocation.longitude - homeBase.longitude) * rad;
    final lat1 = homeBase.latitude * rad;
    final lat2 = currentLocation.latitude * rad;

    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1) *
            math.cos(lat2) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return _earthRadiusKm * c;
  }

  /// Returns true when travel distance meets or exceeds [thresholdKm].
  static bool isEligibleForMusafir(double distanceKm, double thresholdKm) {
    return distanceKm >= thresholdKm;
  }

  /// Computes the active Jamak Taqdim or Jamak Ta'khir window at [now], or null outside Jamak pairs.
  static JamakWindowSummary? computeJamakWindow({
    required DailyPrayerSchedule schedule,
    required DateTime now,
    DateTime? tomorrowFajr,
  }) {
    final fajr = schedule.timeOf(PrayerWindow.fajr);
    final dhuhr = schedule.timeOf(PrayerWindow.dhuhr);
    final asr = schedule.timeOf(PrayerWindow.asr);
    final maghrib = schedule.timeOf(PrayerWindow.maghrib);
    final isha = schedule.timeOf(PrayerWindow.isha);

    // Pre-Fajr nocturnal continuation of Isha -> Fajr Jamak Ta'khir.
    if (fajr != null && now.isBefore(fajr)) {
      final start = isha != null
          ? isha.subtract(const Duration(days: 1))
          : DateTime(now.year, now.month, now.day);
      return JamakWindowSummary(
        type: JamakType.takhir,
        pair: JamakPair.maghribIsha,
        title: "Jamak Ta'khir • Maghrib + Isha",
        description:
            'Combine Maghrib and Isha during the night window before Fajr.',
        windowStart: start,
        windowEnd: fajr,
      );
    }

    if (dhuhr != null && asr != null && !now.isBefore(dhuhr) && now.isBefore(asr)) {
      return JamakWindowSummary(
        type: JamakType.taqdim,
        pair: JamakPair.dhuhrAsr,
        title: 'Jamak Taqdim • Dhuhr + Asr',
        description:
            'Perform Dhuhr followed by Asr during the current Dhuhr window.',
        windowStart: dhuhr,
        windowEnd: asr,
      );
    }

    if (asr != null && maghrib != null && !now.isBefore(asr) && now.isBefore(maghrib)) {
      return JamakWindowSummary(
        type: JamakType.takhir,
        pair: JamakPair.dhuhrAsr,
        title: "Jamak Ta'khir • Dhuhr + Asr",
        description:
            'Perform Dhuhr and Asr together during the current Asr window.',
        windowStart: asr,
        windowEnd: maghrib,
      );
    }

    if (maghrib != null && isha != null && !now.isBefore(maghrib) && now.isBefore(isha)) {
      return JamakWindowSummary(
        type: JamakType.taqdim,
        pair: JamakPair.maghribIsha,
        title: 'Jamak Taqdim • Maghrib + Isha',
        description:
            'Perform Maghrib followed by Isha during the current Maghrib window.',
        windowStart: maghrib,
        windowEnd: isha,
      );
    }

    if (isha != null && !now.isBefore(isha)) {
      final end = tomorrowFajr ??
          DateTime(isha.year, isha.month, isha.day)
              .add(const Duration(days: 1))
              .add(Duration(
                hours: fajr?.hour ?? 5,
                minutes: fajr?.minute ?? 30,
              ));
      if (now.isBefore(end)) {
        return JamakWindowSummary(
          type: JamakType.takhir,
          pair: JamakPair.maghribIsha,
          title: "Jamak Ta'khir • Maghrib + Isha",
          description:
              'Perform Maghrib and Isha together during the current Isha window.',
          windowStart: isha,
          windowEnd: end,
        );
      }
    }

    return null;
  }

  /// Standard Qasr rakaat counts for all 5 obligatory daily prayers.
  static List<QasrRakaatReminder> qasrReminders() {
    return const [
      QasrRakaatReminder(
        prayer: PrayerWindow.fajr,
        originalRakaat: 2,
        qasrRakaat: 2,
        isShortened: false,
        label: '2 Rakaat',
      ),
      QasrRakaatReminder(
        prayer: PrayerWindow.dhuhr,
        originalRakaat: 4,
        qasrRakaat: 2,
        isShortened: true,
        label: '2 Qasr from 4',
      ),
      QasrRakaatReminder(
        prayer: PrayerWindow.asr,
        originalRakaat: 4,
        qasrRakaat: 2,
        isShortened: true,
        label: '2 Qasr from 4',
      ),
      QasrRakaatReminder(
        prayer: PrayerWindow.maghrib,
        originalRakaat: 3,
        qasrRakaat: 3,
        isShortened: false,
        label: '3 Rakaat',
      ),
      QasrRakaatReminder(
        prayer: PrayerWindow.isha,
        originalRakaat: 4,
        qasrRakaat: 2,
        isShortened: true,
        label: '2 Qasr from 4',
      ),
    ];
  }

  static QasrRakaatReminder? reminderFor(PrayerWindow window) {
    for (final item in qasrReminders()) {
      if (item.prayer == window) return item;
    }
    return null;
  }
}
