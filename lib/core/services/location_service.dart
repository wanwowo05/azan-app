import 'dart:async';
import 'dart:math' as math;

import 'package:azan_app/core/models/location_models.dart';
import 'package:azan_app/core/models/prayer_models.dart';
import 'package:geolocator/geolocator.dart';

class LocationDetectResult {
  final UserLocation? location;
  final OfflineCity? nearestCity;
  final String? errorMessage;

  const LocationDetectResult({
    this.location,
    this.nearestCity,
    this.errorMessage,
  });
}

/// On-device GPS detector & offline spatial city matcher.
/// Never sends coordinates to third-party geocoders.
class LocationService {
  /// Attempts a local GPS fix and matches the nearest city from [offlineCities]
  /// purely on-device via Haversine distance.
  Future<LocationDetectResult> detectCurrentLocation({
    required List<OfflineCity> offlineCities,
  }) async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const LocationDetectResult(
          errorMessage:
              'Location services are turned off. Enable GPS or use Fixed Offline Location.',
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return const LocationDetectResult(
          errorMessage:
              'Location permission denied. You can choose an offline city or enter coordinates manually.',
        );
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 10),
        ),
      );

      final nearest = findNearestCity(
        latitude: pos.latitude,
        longitude: pos.longitude,
        cities: offlineCities,
      );
      final nowOffset = DateTime.now().timeZoneOffset.inMinutes / 60.0;
      final useRegional = nearest.distanceKm <= 85.0 &&
          nearest.city != null &&
          nearest.city!.regionalAuthority != RegionalAuthority.none;

      final label = nearest.city != null && nearest.distanceKm <= 120.0
          ? nearest.city!.name
          : 'GPS (${pos.latitude.toStringAsFixed(2)}°, ${pos.longitude.toStringAsFixed(2)}°)';

      final loc = UserLocation(
        mode: LocationMode.automaticGps,
        label: label,
        country: nearest.city?.country ?? 'Detected Position',
        latitude: pos.latitude,
        longitude: pos.longitude,
        elevation: pos.altitude.isFinite ? math.max(0.0, pos.altitude) : 0.0,
        utcOffsetHours: nowOffset,
        timezoneId: DateTime.now().timeZoneName,
        regionalAuthority: useRegional
            ? nearest.city!.regionalAuthority
            : RegionalAuthority.none,
        regionalZoneCode: useRegional ? nearest.city!.regionalZoneCode : null,
        updatedAt: DateTime.now(),
      );

      return LocationDetectResult(
        location: loc,
        nearestCity: nearest.city,
      );
    } catch (e) {
      return LocationDetectResult(
        errorMessage: 'Unable to acquire GPS fix offline ($e).',
      );
    }
  }

  /// Watches significant travel movements (> 5 km) when Automatic GPS mode is active.
  Stream<Position> watchTravelUpdates() {
    return Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.low,
        distanceFilter: 5000,
      ),
    );
  }

  /// Pure-Dart Haversine search over bundled [offlineCities].
  static ({OfflineCity? city, double distanceKm}) findNearestCity({
    required double latitude,
    required double longitude,
    required List<OfflineCity> cities,
  }) {
    if (cities.isEmpty) return (city: null, distanceKm: double.infinity);
    OfflineCity? best;
    var bestKm = double.infinity;
    for (final c in cities) {
      final d = haversineKm(latitude, longitude, c.latitude, c.longitude);
      if (d < bestKm) {
        bestKm = d;
        best = c;
      }
    }
    return (city: best, distanceKm: bestKm);
  }

  static double haversineKm(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    const r = 6371.0088;
    const rad = math.pi / 180.0;
    final dLat = (lat2 - lat1) * rad;
    final dLng = (lng2 - lng1) * rad;
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1 * rad) *
            math.cos(lat2 * rad) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    return 2 * r * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }
}
