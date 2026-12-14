import 'package:azan_app/core/models/prayer_models.dart';

/// How the app obtains the user's geographic coordinates.
enum LocationMode {
  automaticGps,
  fixedOffline;

  String get displayName => this == LocationMode.automaticGps
      ? 'Automatic GPS (Travel Updates)'
      : 'Fixed Offline Location';

  static LocationMode fromName(String? raw) =>
      raw == LocationMode.automaticGps.name
          ? LocationMode.automaticGps
          : LocationMode.fixedOffline;
}

/// Pre-bundled offline city & regional zone entry from `offline_cities.json`.
class OfflineCity {
  final String id;
  final String name;
  final String country;
  final double latitude;
  final double longitude;
  final double elevation;
  final double utcOffsetHours;
  final String timezoneId;
  final RegionalAuthority regionalAuthority;
  final String? regionalZoneCode;
  final CalculationMethod recommendedMethod;

  const OfflineCity({
    required this.id,
    required this.name,
    required this.country,
    required this.latitude,
    required this.longitude,
    required this.elevation,
    required this.utcOffsetHours,
    required this.timezoneId,
    required this.regionalAuthority,
    required this.regionalZoneCode,
    required this.recommendedMethod,
  });

  factory OfflineCity.fromJson(Map<String, dynamic> json) {
    return OfflineCity(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Unknown',
      country: json['country']?.toString() ?? '',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      elevation: (json['elevation'] as num?)?.toDouble() ?? 0.0,
      utcOffsetHours: (json['utcOffsetHours'] as num?)?.toDouble() ?? 0.0,
      timezoneId: json['timezoneId']?.toString() ?? 'UTC',
      regionalAuthority:
          RegionalAuthority.fromName(json['regionalAuthority']?.toString()),
      regionalZoneCode: json['regionalZoneCode']?.toString(),
      recommendedMethod:
          CalculationMethod.fromName(json['recommendedMethod']?.toString()),
    );
  }

  UserLocation toUserLocation({
    LocationMode mode = LocationMode.fixedOffline,
  }) {
    return UserLocation(
      mode: mode,
      label: name,
      country: country,
      latitude: latitude,
      longitude: longitude,
      elevation: elevation,
      utcOffsetHours: utcOffsetHours,
      timezoneId: timezoneId,
      regionalAuthority: regionalAuthority,
      regionalZoneCode: regionalZoneCode,
      updatedAt: DateTime.now(),
    );
  }
}

/// Active on-device location state (stored strictly locally).
class UserLocation {
  final LocationMode mode;
  final String label;
  final String country;
  final double latitude;
  final double longitude;
  final double elevation;
  final double utcOffsetHours;
  final String timezoneId;
  final RegionalAuthority regionalAuthority;
  final String? regionalZoneCode;
  final DateTime updatedAt;

  const UserLocation({
    required this.mode,
    required this.label,
    required this.country,
    required this.latitude,
    required this.longitude,
    required this.elevation,
    required this.utcOffsetHours,
    required this.timezoneId,
    required this.regionalAuthority,
    required this.regionalZoneCode,
    required this.updatedAt,
  });

  /// Default privacy-first offline location (Kuala Lumpur, JAKIM WLY01).
  factory UserLocation.defaultKualaLumpur() {
    return UserLocation(
      mode: LocationMode.fixedOffline,
      label: 'Kuala Lumpur',
      country: 'Malaysia',
      latitude: 3.1390,
      longitude: 101.6869,
      elevation: 22.0,
      utcOffsetHours: 8.0,
      timezoneId: 'Asia/Kuala_Lumpur',
      regionalAuthority: RegionalAuthority.jakim,
      regionalZoneCode: 'WLY01',
      updatedAt: DateTime(2026, 1, 1),
    );
  }

  /// Stable SQLite cache key combining zone or 0.01-degree rounded coordinates.
  String get cacheKey {
    if (regionalAuthority != RegionalAuthority.none &&
        regionalZoneCode != null &&
        regionalZoneCode!.isNotEmpty) {
      return '${regionalAuthority.name}_${regionalZoneCode}_off${utcOffsetHours.toStringAsFixed(1)}';
    }
    final lat = latitude.toStringAsFixed(2);
    final lng = longitude.toStringAsFixed(2);
    return 'geo_${lat}_${lng}_off${utcOffsetHours.toStringAsFixed(1)}';
  }

  String get displaySubtitle {
    if (regionalAuthority != RegionalAuthority.none &&
        regionalZoneCode != null &&
        regionalZoneCode!.isNotEmpty) {
      return '${regionalAuthority.shortLabel} • $regionalZoneCode';
    }
    return country.isNotEmpty
        ? country
        : '${latitude.toStringAsFixed(2)}°, ${longitude.toStringAsFixed(2)}°';
  }

  UserLocation copyWith({
    LocationMode? mode,
    String? label,
    String? country,
    double? latitude,
    double? longitude,
    double? elevation,
    double? utcOffsetHours,
    String? timezoneId,
    RegionalAuthority? regionalAuthority,
    String? regionalZoneCode,
    bool clearZoneCode = false,
    DateTime? updatedAt,
  }) {
    return UserLocation(
      mode: mode ?? this.mode,
      label: label ?? this.label,
      country: country ?? this.country,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      elevation: elevation ?? this.elevation,
      utcOffsetHours: utcOffsetHours ?? this.utcOffsetHours,
      timezoneId: timezoneId ?? this.timezoneId,
      regionalAuthority: regionalAuthority ?? this.regionalAuthority,
      regionalZoneCode:
          clearZoneCode ? null : (regionalZoneCode ?? this.regionalZoneCode),
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'mode': mode.name,
        'label': label,
        'country': country,
        'latitude': latitude,
        'longitude': longitude,
        'elevation': elevation,
        'utcOffsetHours': utcOffsetHours,
        'timezoneId': timezoneId,
        'regionalAuthority': regionalAuthority.name,
        'regionalZoneCode': regionalZoneCode,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory UserLocation.fromJson(Map<String, dynamic> json) {
    return UserLocation(
      mode: LocationMode.fromName(json['mode']?.toString()),
      label: json['label']?.toString() ?? 'Kuala Lumpur',
      country: json['country']?.toString() ?? 'Malaysia',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 3.1390,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 101.6869,
      elevation: (json['elevation'] as num?)?.toDouble() ?? 22.0,
      utcOffsetHours: (json['utcOffsetHours'] as num?)?.toDouble() ?? 8.0,
      timezoneId: json['timezoneId']?.toString() ?? 'Asia/Kuala_Lumpur',
      regionalAuthority:
          RegionalAuthority.fromName(json['regionalAuthority']?.toString()),
      regionalZoneCode: json['regionalZoneCode']?.toString(),
      updatedAt: DateTime.tryParse(json['updatedAt']?.toString() ?? '') ??
          DateTime(2026, 1, 1),
    );
  }
}
