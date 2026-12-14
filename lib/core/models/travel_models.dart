import 'package:azan_app/core/models/location_models.dart';
import 'package:azan_app/core/models/prayer_models.dart';

/// User's designated home base coordinates used to measure Musafir travel distance.
class HomeBaseLocation {
  final String label;
  final String country;
  final double latitude;
  final double longitude;

  const HomeBaseLocation({
    required this.label,
    required this.country,
    required this.latitude,
    required this.longitude,
  });

  factory HomeBaseLocation.fromUserLocation(UserLocation location) {
    return HomeBaseLocation(
      label: location.label,
      country: location.country,
      latitude: location.latitude,
      longitude: location.longitude,
    );
  }

  HomeBaseLocation copyWith({
    String? label,
    String? country,
    double? latitude,
    double? longitude,
  }) {
    return HomeBaseLocation(
      label: label ?? this.label,
      country: country ?? this.country,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
    );
  }

  Map<String, dynamic> toJson() => {
        'label': label,
        'country': country,
        'latitude': latitude,
        'longitude': longitude,
      };

  factory HomeBaseLocation.fromJson(Map<String, dynamic> json) {
    return HomeBaseLocation(
      label: json['label']?.toString() ?? 'Home Base',
      country: json['country']?.toString() ?? '',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

/// Persisted Musafir (travel prayer) preferences.
class TravelSettings {
  final HomeBaseLocation? homeBase;
  final double distanceThresholdKm;
  final bool musafirModeEnabled;
  final bool autoSuggestPromptDismissed;

  const TravelSettings({
    this.homeBase,
    this.distanceThresholdKm = 81.0,
    this.musafirModeEnabled = false,
    this.autoSuggestPromptDismissed = false,
  });

  TravelSettings copyWith({
    HomeBaseLocation? homeBase,
    bool clearHomeBase = false,
    double? distanceThresholdKm,
    bool? musafirModeEnabled,
    bool? autoSuggestPromptDismissed,
  }) {
    return TravelSettings(
      homeBase: clearHomeBase ? null : (homeBase ?? this.homeBase),
      distanceThresholdKm: distanceThresholdKm ?? this.distanceThresholdKm,
      musafirModeEnabled: musafirModeEnabled ?? this.musafirModeEnabled,
      autoSuggestPromptDismissed:
          autoSuggestPromptDismissed ?? this.autoSuggestPromptDismissed,
    );
  }

  Map<String, dynamic> toJson() => {
        'homeBase': homeBase?.toJson(),
        'distanceThresholdKm': distanceThresholdKm,
        'musafirModeEnabled': musafirModeEnabled,
        'autoSuggestPromptDismissed': autoSuggestPromptDismissed,
      };

  factory TravelSettings.fromJson(Map<String, dynamic> json) {
    return TravelSettings(
      homeBase: json['homeBase'] is Map<String, dynamic>
          ? HomeBaseLocation.fromJson(json['homeBase'] as Map<String, dynamic>)
          : null,
      distanceThresholdKm:
          ((json['distanceThresholdKm'] as num?)?.toDouble() ?? 81.0)
              .clamp(1.0, 500.0),
      musafirModeEnabled: json['musafirModeEnabled'] as bool? ?? false,
      autoSuggestPromptDismissed:
          json['autoSuggestPromptDismissed'] as bool? ?? false,
    );
  }
}

/// Locally cached destination city pack for offline travel readiness.
class OfflineTravelPack {
  final String cityId;
  final String cityName;
  final String country;
  final double latitude;
  final double longitude;
  final double elevation;
  final double utcOffsetHours;
  final String timezoneId;
  final CalculationMethod method;
  final RegionalAuthority authority;
  final String? zoneCode;
  final int cachedYear;
  final int cachedDaysCount;
  final DateTime savedAt;

  const OfflineTravelPack({
    required this.cityId,
    required this.cityName,
    required this.country,
    required this.latitude,
    required this.longitude,
    required this.elevation,
    required this.utcOffsetHours,
    required this.timezoneId,
    required this.method,
    required this.authority,
    required this.zoneCode,
    required this.cachedYear,
    required this.cachedDaysCount,
    required this.savedAt,
  });

  UserLocation toUserLocation({
    LocationMode mode = LocationMode.fixedOffline,
  }) {
    return UserLocation(
      mode: mode,
      label: cityName,
      country: country,
      latitude: latitude,
      longitude: longitude,
      elevation: elevation,
      utcOffsetHours: utcOffsetHours,
      timezoneId: timezoneId,
      regionalAuthority: authority,
      regionalZoneCode: zoneCode,
      updatedAt: DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'cityId': cityId,
        'cityName': cityName,
        'country': country,
        'latitude': latitude,
        'longitude': longitude,
        'elevation': elevation,
        'utcOffsetHours': utcOffsetHours,
        'timezoneId': timezoneId,
        'method': method.name,
        'authority': authority.name,
        'zoneCode': zoneCode,
        'cachedYear': cachedYear,
        'cachedDaysCount': cachedDaysCount,
        'savedAt': savedAt.toIso8601String(),
      };

  factory OfflineTravelPack.fromJson(Map<String, dynamic> json) {
    return OfflineTravelPack(
      cityId: json['cityId']?.toString() ?? '',
      cityName: json['cityName']?.toString() ?? 'Unknown City',
      country: json['country']?.toString() ?? '',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      elevation: (json['elevation'] as num?)?.toDouble() ?? 0.0,
      utcOffsetHours: (json['utcOffsetHours'] as num?)?.toDouble() ?? 0.0,
      timezoneId: json['timezoneId']?.toString() ?? 'UTC',
      method: CalculationMethod.fromName(json['method']?.toString()),
      authority: RegionalAuthority.fromName(json['authority']?.toString()),
      zoneCode: json['zoneCode']?.toString(),
      cachedYear: (json['cachedYear'] as num?)?.toInt() ?? DateTime.now().year,
      cachedDaysCount: (json['cachedDaysCount'] as num?)?.toInt() ?? 0,
      savedAt:
          DateTime.tryParse(json['savedAt']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}

/// Temporary override silencing or softening Azan notifications until [until].
class QuietModeState {
  final DateTime? until;
  final bool vibrateOnly;
  final String label;

  const QuietModeState({
    this.until,
    this.vibrateOnly = true,
    this.label = '',
  });

  bool isActiveAt(DateTime now) => until != null && now.isBefore(until!);

  QuietModeState copyWith({
    DateTime? until,
    bool clearUntil = false,
    bool? vibrateOnly,
    String? label,
  }) {
    return QuietModeState(
      until: clearUntil ? null : (until ?? this.until),
      vibrateOnly: vibrateOnly ?? this.vibrateOnly,
      label: label ?? this.label,
    );
  }

  Map<String, dynamic> toJson() => {
        'until': until?.toIso8601String(),
        'vibrateOnly': vibrateOnly,
        'label': label,
      };

  factory QuietModeState.fromJson(Map<String, dynamic> json) {
    final rawUntil = json['until']?.toString();
    return QuietModeState(
      until: rawUntil != null && rawUntil.isNotEmpty
          ? DateTime.tryParse(rawUntil)
          : null,
      vibrateOnly: json['vibrateOnly'] as bool? ?? true,
      label: json['label']?.toString() ?? '',
    );
  }
}
