import 'dart:math' as math;

enum MagneticFieldHealth {
  normal,
  weakInterference,
  strongInterference,
}

/// Pure-Dart circular unit-vector smoother preventing 359 deg <-> 1 deg glitches.
class CircularAngleSmoother {
  final double alpha;
  double? _sinAvg;
  double? _cosAvg;

  CircularAngleSmoother({this.alpha = 0.22});

  double update(double degrees) {
    final rad = degrees * (math.pi / 180.0);
    final s = math.sin(rad);
    final c = math.cos(rad);
    if (_sinAvg == null || _cosAvg == null) {
      _sinAvg = s;
      _cosAvg = c;
    } else {
      _sinAvg = (1.0 - alpha) * _sinAvg! + alpha * s;
      _cosAvg = (1.0 - alpha) * _cosAvg! + alpha * c;
    }
    var deg = math.atan2(_sinAvg!, _cosAvg!) * (180.0 / math.pi);
    if (deg < 0) deg += 360.0;
    return deg;
  }

  void reset() {
    _sinAvg = null;
    _cosAvg = null;
  }
}

/// Offline Qibla bearing, distance, tilt-compensated heading, and interference checks.
class QiblaCalculator {
  // Sacred Kaaba coordinates (Masjid al-Haram, Makkah)
  static const double kaabaLatitude = 21.422487;
  static const double kaabaLongitude = 39.826206;
  static const double _earthRadiusKm = 6371.0088;

  /// Great-circle initial bearing from ([latitude], [longitude]) to the Kaaba [0..360).
  static double qiblaBearingDegrees({
    required double latitude,
    required double longitude,
  }) {
    const rad = math.pi / 180.0;
    final phi1 = latitude * rad;
    const phi2 = kaabaLatitude * rad;
    final deltaLambda = (kaabaLongitude - longitude) * rad;

    final y = math.sin(deltaLambda) * math.cos(phi2);
    final x = math.cos(phi1) * math.sin(phi2) -
        math.sin(phi1) * math.cos(phi2) * math.cos(deltaLambda);

    var bearing = math.atan2(y, x) * (180.0 / math.pi);
    if (bearing < 0) bearing += 360.0;
    return bearing;
  }

  /// Haversine surface distance in kilometers to the Kaaba.
  static double distanceToKaabaKm({
    required double latitude,
    required double longitude,
  }) {
    const rad = math.pi / 180.0;
    final dLat = (kaabaLatitude - latitude) * rad;
    final dLng = (kaabaLongitude - longitude) * rad;
    final lat1 = latitude * rad;
    const lat2 = kaabaLatitude * rad;

    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1) *
            math.cos(lat2) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return _earthRadiusKm * c;
  }

  /// Lightweight offline magnetic declination estimate (degrees East positive)
  /// to improve true-north alignment when device sensors report magnetic north.
  static double estimateDeclinationDegrees({
    required double latitude,
    required double longitude,
  }) {
    // Low-order dipole geomagnetic approximation accurate to ~2-3 deg globally
    const poleLat = 80.65 * math.pi / 180.0;
    const poleLng = -72.68 * math.pi / 180.0;
    final latR = latitude * math.pi / 180.0;
    final lngR = longitude * math.pi / 180.0;
    final dLng = poleLng - lngR;
    final decl = math.atan2(
          math.cos(poleLat) * math.sin(dLng),
          math.cos(latR) * math.sin(poleLat) -
              math.sin(latR) * math.cos(poleLat) * math.cos(dLng),
        ) *
        (180.0 / math.pi);
    return decl.clamp(-30.0, 30.0);
  }

  /// Tilt-compensated magnetic heading in degrees [0..360) from magnetometer (uT)
  /// and accelerometer (m/s^2) axes.
  static double tiltCompensatedHeading({
    required double mx,
    required double my,
    required double mz,
    required double ax,
    required double ay,
    required double az,
    double declinationDeg = 0.0,
  }) {
    final normA = math.sqrt(ax * ax + ay * ay + az * az);
    double xh;
    double yh;
    if (normA > 0.5) {
      final nax = ax / normA;
      final nay = ay / normA;
      final naz = az / normA;
      final pitch = math.asin((-nax).clamp(-1.0, 1.0));
      final roll = math.atan2(nay, naz);

      xh = mx * math.cos(pitch) + mz * math.sin(pitch);
      yh = mx * math.sin(roll) * math.sin(pitch) +
          my * math.cos(roll) -
          mz * math.sin(roll) * math.cos(pitch);
    } else {
      xh = mx;
      yh = my;
    }

    var heading = math.atan2(-yh, xh) * (180.0 / math.pi) + declinationDeg;
    heading = heading % 360.0;
    if (heading < 0) heading += 360.0;
    return heading;
  }

  /// Signed shortest angular difference [-180..+180] from [currentHeading] to [qiblaBearing].
  static double shortestDeltaDegrees({
    required double currentHeading,
    required double qiblaBearing,
  }) {
    var diff = (qiblaBearing - currentHeading) % 360.0;
    if (diff > 180.0) diff -= 360.0;
    if (diff < -180.0) diff += 360.0;
    return diff;
  }

  /// Evaluates total magnetic field magnitude (uT) against Earth's ambient range (22..68 uT).
  static MagneticFieldHealth classifyMagneticHealth(double magnitudeUt) {
    if (magnitudeUt < 16.0 || magnitudeUt > 80.0) {
      return MagneticFieldHealth.strongInterference;
    }
    if (magnitudeUt < 22.0 || magnitudeUt > 68.0) {
      return MagneticFieldHealth.weakInterference;
    }
    return MagneticFieldHealth.normal;
  }

  static double fieldMagnitude(double mx, double my, double mz) =>
      math.sqrt(mx * mx + my * my + mz * mz);
}
