import 'package:azan_app/core/calculations/hijri_calculator.dart';
import 'package:azan_app/core/calculations/qibla_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('QiblaCalculator', () {
    test('Calculates accurate bearings from major global cities', () {
      final kl = QiblaCalculator.qiblaBearingDegrees(
        latitude: 3.1390,
        longitude: 101.6869,
      );
      final london = QiblaCalculator.qiblaBearingDegrees(
        latitude: 51.5074,
        longitude: -0.1278,
      );
      final tokyo = QiblaCalculator.qiblaBearingDegrees(
        latitude: 35.6762,
        longitude: 139.6503,
      );

      expect(kl, closeTo(292.5, 1.5));
      expect(london, closeTo(118.9, 1.5));
      expect(tokyo, closeTo(293.0, 1.5));
    });

    test('CircularAngleSmoother handles 358 -> 2 degree wraparound cleanly', () {
      final smoother = CircularAngleSmoother(alpha: 0.5);
      smoother.update(358.0);
      final next = smoother.update(2.0);
      // Should be near 0 / 360, never ~180
      final distFromNorth = next > 180 ? 360 - next : next;
      expect(distFromNorth, lessThan(3.0));
    });

    test('Classifies magnetic interference thresholds properly', () {
      expect(
        QiblaCalculator.classifyMagneticHealth(45.0),
        MagneticFieldHealth.normal,
      );
      expect(
        QiblaCalculator.classifyMagneticHealth(19.0),
        MagneticFieldHealth.weakInterference,
      );
      expect(
        QiblaCalculator.classifyMagneticHealth(12.0),
        MagneticFieldHealth.strongInterference,
      );
      expect(
        QiblaCalculator.classifyMagneticHealth(90.0),
        MagneticFieldHealth.strongInterference,
      );
    });
  });

  group('HijriCalculator', () {
    test('Applies manual Hijri day offset cleanly', () {
      final base = HijriCalculator.fromGregorian(DateTime(2026, 12, 14));
      final plusOne = HijriCalculator.fromGregorian(
        DateTime(2026, 12, 14),
        offsetDays: 1,
      );
      expect(plusOne.day != base.day || plusOne.month != base.month, isTrue);
    });

    test('13 Dhul Hijjah Tashriq prohibits fasting even though day is 13', () {
      final tashriq13 = HijriCalculator.toGregorian(
        const HijriDate(year: 1447, month: 12, day: 13),
      );
      final info = HijriCalculator.evaluateFastingDay(tashriq13);
      expect(info.category, FastingCategory.prohibited);
    });

    test('Calculates Hijri birthday and exact Hijri age', () {
      final report = HijriCalculator.calculateHijriBirthdayAndAge(
        birthDate: DateTime(1995, 6, 15),
        today: DateTime(2026, 12, 14),
      );
      expect(report.years, greaterThanOrEqualTo(31));
      expect(report.nextHijriBirthdayGregorian.isAfter(DateTime(2026, 12, 13)),
          isTrue);
    });
  });
}
