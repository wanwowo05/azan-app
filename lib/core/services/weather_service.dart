import 'dart:convert';

import 'package:azan_app/core/models/location_models.dart';
import 'package:azan_app/core/models/weather_models.dart';
import 'package:azan_app/core/storage/local_preferences_store.dart';
import 'package:http/http.dart' as http;

/// Strictly opt-in anonymous weather fetcher backed by Open-Meteo.
/// Coordinates are rounded to 0.1 deg (~11 km) and cached locally for 6 hours.
class WeatherService {
  final LocalPreferencesStore _store;

  WeatherService(this._store);

  Future<WeatherCachePayload?> fetchIfEnabled({
    required bool enabled,
    required UserLocation location,
  }) async {
    if (!enabled) return null;

    final latRound = (location.latitude * 10).round() / 10.0;
    final lngRound = (location.longitude * 10).round() / 10.0;
    final coordKey = '${latRound.toStringAsFixed(1)}_${lngRound.toStringAsFixed(1)}';

    final cached = _store.loadWeatherCache();
    if (cached != null && cached.isFreshFor(coordKey)) {
      return cached;
    }

    try {
      final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
        'latitude': latRound.toStringAsFixed(1),
        'longitude': lngRound.toStringAsFixed(1),
        'hourly': 'temperature_2m,weathercode',
        'forecast_days': '2',
        'timezone': 'auto',
      });
      final resp = await http.get(uri).timeout(const Duration(seconds: 6));
      if (resp.statusCode != 200) return cached;

      final decoded = jsonDecode(resp.body);
      if (decoded is! Map<String, dynamic>) return cached;

      final hourly = decoded['hourly'];
      if (hourly is! Map<String, dynamic>) return cached;
      final times = hourly['time'] as List<dynamic>? ?? const [];
      final temps = hourly['temperature_2m'] as List<dynamic>? ?? const [];
      final codes = hourly['weathercode'] as List<dynamic>? ?? const [];

      final points = <HourlyWeatherPoint>[];
      final count = [times.length, temps.length, codes.length]
          .reduce((a, b) => a < b ? a : b);
      for (var i = 0; i < count; i++) {
        final t = DateTime.tryParse(times[i]?.toString() ?? '');
        final temp = (temps[i] as num?)?.toDouble();
        final code = (codes[i] as num?)?.toInt();
        if (t != null && temp != null && code != null) {
          points.add(HourlyWeatherPoint(
            time: t,
            temperatureC: temp,
            weatherCode: code,
          ));
        }
      }

      if (points.isEmpty) return cached;
      final payload = WeatherCachePayload(
        fetchedAt: DateTime.now(),
        coordKey: coordKey,
        points: points,
      );
      await _store.saveWeatherCache(payload);
      return payload;
    } catch (_) {
      return cached;
    }
  }
}
