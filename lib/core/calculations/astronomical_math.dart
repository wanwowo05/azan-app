import 'dart:math' as math;

import 'package:azan_app/core/models/prayer_models.dart';

/// Solar ephemeris coordinates for a given Julian Day.
class SolarCoordinates {
  final double declinationRad;
  final double equationOfTimeHours;

  const SolarCoordinates({
    required this.declinationRad,
    required this.equationOfTimeHours,
  });
}

/// Low-level NOAA / Jean Meeus astronomical equations for offline prayer times.
class AstronomicalMath {
  static const double deg2rad = math.pi / 180.0;
  static const double rad2deg = 180.0 / math.pi;

  /// Converts a Gregorian calendar date (0h UT) to Julian Day.
  static double julianDay(int year, int month, int day) {
    var y = year;
    var m = month;
    if (m <= 2) {
      y -= 1;
      m += 12;
    }
    final a = (y / 100).floor();
    final b = 2 - a + (a / 4).floor();
    return (365.25 * (y + 4716)).floorToDouble() +
        (30.6001 * (m + 1)).floorToDouble() +
        day +
        b -
        1524.5;
  }

  /// Computes solar declination (radians) and equation of time (hours)
  /// using the USNO / Meeus low-precision solar ephemeris (~0.01 deg accuracy).
  static SolarCoordinates solarPosition(double jd) {
    final d = jd - 2451545.0; // Days since J2000.0
    final g = _fixAngle(357.529 + 0.98560028 * d) * deg2rad;
    final q = _fixAngle(280.459 + 0.98564736 * d);
    final l = _fixAngle(q + 1.915 * math.sin(g) + 0.020 * math.sin(2 * g)) *
        deg2rad;

    final e = (23.439 - 0.00000036 * d) * deg2rad; // Obliquity of ecliptic
    final sinDecl = math.sin(e) * math.sin(l);
    final decl = math.asin(sinDecl.clamp(-1.0, 1.0));

    final y = math.sin(l) * math.cos(e);
    final x = math.cos(l);
    var raHours = math.atan2(y, x) * rad2deg / 15.0;
    raHours = normalizeHours(raHours);

    var eqt = (q / 15.0) - raHours;
    if (eqt > 12.0) eqt -= 24.0;
    if (eqt < -12.0) eqt += 24.0;

    return SolarCoordinates(
      declinationRad: decl,
      equationOfTimeHours: eqt,
    );
  }

  /// Solar noon (local clock hours) for [longitudeDeg], [utcOffsetHours], and [eqtHours].
  static double solarTransitHours({
    required double longitudeDeg,
    required double utcOffsetHours,
    required double eqtHours,
  }) {
    return 12.0 + utcOffsetHours - (longitudeDeg / 15.0) - eqtHours;
  }

  /// Hour angle (in hours) when the sun reaches depression angle [depressionDeg]
  /// below the horizon. Returns `null` if the sun never reaches that angle.
  static double? hourAngleForDepressionDeg({
    required double latitudeDeg,
    required double declinationRad,
    required double depressionDeg,
  }) {
    final latRad = latitudeDeg * deg2rad;
    final altRad = -depressionDeg * deg2rad;
    final cosH = (math.sin(altRad) - math.sin(latRad) * math.sin(declinationRad)) /
        (math.cos(latRad) * math.cos(declinationRad));

    if (cosH.isNaN || cosH < -1.0 || cosH > 1.0) {
      return null;
    }
    return math.acos(cosH) * rad2deg / 15.0;
  }

  /// Asr hour angle (in hours after solar noon) for [shadowFactor] (1 or 2).
  static double? asrHourAngleHours({
    required double latitudeDeg,
    required double declinationRad,
    required int shadowFactor,
  }) {
    final latRad = latitudeDeg * deg2rad;
    final diff = (latRad - declinationRad).abs();
    final targetAltRad = math.atan(1.0 / (shadowFactor + math.tan(diff)));
    final cosH =
        (math.sin(targetAltRad) - math.sin(latRad) * math.sin(declinationRad)) /
            (math.cos(latRad) * math.cos(declinationRad));
    if (cosH.isNaN || cosH < -1.0 || cosH > 1.0) {
      return null;
    }
    return math.acos(cosH) * rad2deg / 15.0;
  }

  /// Atmospheric refraction + solar radius + elevation dip angle for Sunrise/Sunset.
  static double sunriseDepressionDeg(double elevationMeters) {
    final safeElev = math.max(0.0, elevationMeters);
    return 0.8333 + 0.0347 * math.sqrt(safeElev);
  }

  /// Night-fraction fallback for extreme latitudes when twilight fails or exceeds cap.
  static double nightPortion({
    required HighLatitudeRule rule,
    required double angleDeg,
    required double nightDurationHours,
  }) {
    switch (rule) {
      case HighLatitudeRule.none:
        return 0.0;
      case HighLatitudeRule.middleOfNight:
        return nightDurationHours * 0.5;
      case HighLatitudeRule.seventhOfNight:
        return nightDurationHours / 7.0;
      case HighLatitudeRule.twilightAngle:
        return nightDurationHours * (angleDeg / 60.0);
    }
  }

  static double normalizeHours(double hours) {
    var h = hours % 24.0;
    if (h < 0) h += 24.0;
    return h;
  }

  static double _fixAngle(double deg) {
    var d = deg % 360.0;
    if (d < 0) d += 360.0;
    return d;
  }
}
