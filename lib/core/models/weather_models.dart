/// Hourly weather data point cached from opt-in Open-Meteo queries.
class HourlyWeatherPoint {
  final DateTime time;
  final double temperatureC;
  final int weatherCode;

  const HourlyWeatherPoint({
    required this.time,
    required this.temperatureC,
    required this.weatherCode,
  });

  String get conditionLabel {
    if (weatherCode == 0) return 'Clear';
    if (weatherCode <= 3) return 'Partly Cloudy';
    if (weatherCode <= 48) return 'Mist / Fog';
    if (weatherCode <= 67) return 'Rain';
    if (weatherCode <= 77) return 'Snow';
    if (weatherCode <= 82) return 'Showers';
    return 'Storm';
  }

  Map<String, dynamic> toJson() => {
        'time': time.toIso8601String(),
        'temperatureC': temperatureC,
        'weatherCode': weatherCode,
      };

  factory HourlyWeatherPoint.fromJson(Map<String, dynamic> json) {
    return HourlyWeatherPoint(
      time: DateTime.tryParse(json['time']?.toString() ?? '') ?? DateTime.now(),
      temperatureC: (json['temperatureC'] as num?)?.toDouble() ?? 0.0,
      weatherCode: (json['weatherCode'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Locally cached 48-hour forecast snapshot tied to 0.1-deg rounded coordinates.
class WeatherCachePayload {
  final DateTime fetchedAt;
  final String coordKey;
  final List<HourlyWeatherPoint> points;

  const WeatherCachePayload({
    required this.fetchedAt,
    required this.coordKey,
    required this.points,
  });

  bool isFreshFor(String key) {
    if (coordKey != key) return false;
    return DateTime.now().difference(fetchedAt).inHours < 6;
  }

  HourlyWeatherPoint? closestTo(DateTime target) {
    if (points.isEmpty) return null;
    HourlyWeatherPoint best = points.first;
    int bestDiff = best.time.difference(target).inMinutes.abs();
    for (final p in points.skip(1)) {
      final diff = p.time.difference(target).inMinutes.abs();
      if (diff < bestDiff) {
        best = p;
        bestDiff = diff;
      }
    }
    return bestDiff <= 90 ? best : null;
  }

  Map<String, dynamic> toJson() => {
        'fetchedAt': fetchedAt.toIso8601String(),
        'coordKey': coordKey,
        'points': points.map((p) => p.toJson()).toList(),
      };

  factory WeatherCachePayload.fromJson(Map<String, dynamic> json) {
    final raw = json['points'] as List<dynamic>? ?? const [];
    return WeatherCachePayload(
      fetchedAt: DateTime.tryParse(json['fetchedAt']?.toString() ?? '') ??
          DateTime(2000),
      coordKey: json['coordKey']?.toString() ?? '',
      points: raw
          .whereType<Map<String, dynamic>>()
          .map(HourlyWeatherPoint.fromJson)
          .toList(),
    );
  }
}
