import 'package:azan_app/core/calculations/prayer_calculator.dart';
import 'package:azan_app/core/models/location_models.dart';
import 'package:azan_app/core/models/prayer_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PrayerCalculator', () {
    test('Kuala Lumpur JAKIM schedule maintains strict chronological order', () {
      final kl = UserLocation.defaultKualaLumpur();
      final schedule = PrayerCalculator.calculateDay(
        date: DateTime(2026, 12, 14),
        location: kl,
        method: CalculationMethod.jakimOfficial,
        params: const CustomCalculationParams(),
      );

      final ordered = [
        PrayerWindow.suhoor,
        PrayerWindow.imsak,
        PrayerWindow.fajr,
        PrayerWindow.sunrise,
        PrayerWindow.ishraq,
        PrayerWindow.duha,
        PrayerWindow.dhuhr,
        PrayerWindow.asr,
        PrayerWindow.maghrib,
        PrayerWindow.isha,
        PrayerWindow.qiyam,
      ];

      for (var i = 0; i < ordered.length - 1; i++) {
        final a = schedule.timeOf(ordered[i])!;
        final b = schedule.timeOf(ordered[i + 1])!;
        expect(
          a.isBefore(b),
          isTrue,
          reason: '${ordered[i]} ($a) should be before ${ordered[i + 1]} ($b)',
        );
      }

      final fajr = schedule.timeOf(PrayerWindow.fajr)!;
      final dhuhr = schedule.timeOf(PrayerWindow.dhuhr)!;
      final maghrib = schedule.timeOf(PrayerWindow.maghrib)!;

      expect(fajr.hour, inInclusiveRange(5, 6));
      expect(dhuhr.hour, 13);
      expect(maghrib.hour, 19);
    });

    test('Umm al-Qura uses 90 min normally and 120 min in Ramadan', () {
      final makkah = UserLocation(
        mode: LocationMode.fixedOffline,
        label: 'Makkah',
        country: 'Saudi Arabia',
        latitude: 21.3891,
        longitude: 39.8579,
        elevation: 277.0,
        utcOffsetHours: 3.0,
        timezoneId: 'Asia/Riyadh',
        regionalAuthority: RegionalAuthority.none,
        regionalZoneCode: null,
        updatedAt: DateTime(2026, 1, 1),
      );

      final normalDay = PrayerCalculator.calculateDay(
        date: DateTime(2026, 12, 14),
        location: makkah,
        method: CalculationMethod.ummAlQura,
        params: const CustomCalculationParams(),
        hijriMonthOverride: 7,
      );
      final ramadanDay = PrayerCalculator.calculateDay(
        date: DateTime(2026, 12, 14),
        location: makkah,
        method: CalculationMethod.ummAlQura,
        params: const CustomCalculationParams(),
        hijriMonthOverride: 9,
      );

      final normalDiff = normalDay
          .timeOf(PrayerWindow.isha)!
          .difference(normalDay.timeOf(PrayerWindow.maghrib)!)
          .inMinutes;
      final ramadanDiff = ramadanDay
          .timeOf(PrayerWindow.isha)!
          .difference(ramadanDay.timeOf(PrayerWindow.maghrib)!)
          .inMinutes;

      expect(normalDiff, 90);
      expect(ramadanDiff, 120);
    });

    test('High-latitude FIANZ Dunedin summer produces valid non-null times', () {
      final dunedin = UserLocation(
        mode: LocationMode.fixedOffline,
        label: 'Dunedin',
        country: 'New Zealand',
        latitude: -45.8788,
        longitude: 170.5028,
        elevation: 15.0,
        utcOffsetHours: 13.0,
        timezoneId: 'Pacific/Auckland',
        regionalAuthority: RegionalAuthority.fianz,
        regionalZoneCode: 'NZ-DUD',
        updatedAt: DateTime(2026, 1, 1),
      );

      final summer = PrayerCalculator.calculateDay(
        date: DateTime(2026, 12, 21),
        location: dunedin,
        method: CalculationMethod.fianzOfficial,
        params: const CustomCalculationParams(
          highLatitudeRule: HighLatitudeRule.seventhOfNight,
        ),
      );

      for (final w in PrayerWindow.values) {
        expect(summer.timeOf(w), isNotNull);
      }
      expect(
        summer.timeOf(PrayerWindow.fajr)!.isBefore(
              summer.timeOf(PrayerWindow.sunrise)!,
            ),
        isTrue,
      );
    });

    test('Custom manual offsets shift prayer times deterministically', () {
      final kl = UserLocation.defaultKualaLumpur();
      final base = PrayerCalculator.calculateDay(
        date: DateTime(2026, 12, 14),
        location: kl,
        method: CalculationMethod.custom,
        params: const CustomCalculationParams(fajrAngle: 18.0, ishaAngle: 17.0),
      );
      final shifted = PrayerCalculator.calculateDay(
        date: DateTime(2026, 12, 14),
        location: kl,
        method: CalculationMethod.custom,
        params: const CustomCalculationParams(
          fajrAngle: 18.0,
          ishaAngle: 17.0,
          manualOffsetsMinutes: {PrayerWindow.fajr: 5},
        ),
      );

      expect(
        shifted
            .timeOf(PrayerWindow.fajr)!
            .difference(base.timeOf(PrayerWindow.fajr)!)
            .inMinutes,
        5,
      );
    });
  });
}
