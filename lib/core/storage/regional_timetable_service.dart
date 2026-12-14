import 'dart:convert';

import 'package:azan_app/core/calculations/prayer_calculator.dart';
import 'package:azan_app/core/models/app_settings.dart';
import 'package:azan_app/core/models/location_models.dart';
import 'package:azan_app/core/models/prayer_models.dart';
import 'package:flutter/services.dart';

class RegionalZoneOption {
  final RegionalAuthority authority;
  final String code;
  final String description;

  const RegionalZoneOption({
    required this.authority,
    required this.code,
    required this.description,
  });
}

/// Loads bundled offline city directory and official regional timetable databases
/// (JAKIM, MUIS, KHEU, KEMENAG, FIANZ), plus optional user-imported annual JSON packs.
class RegionalTimetableService {
  List<OfflineCity> _cities = const [];
  final Map<String, Map<String, Map<String, String>>> _officialTables = {};
  final Map<RegionalAuthority, List<RegionalZoneOption>> _zonesByAuthority = {};
  bool _loaded = false;

  bool get isLoaded => _loaded;
  List<OfflineCity> get cities => _cities;

  Future<void> ensureLoaded({String? importedRegionalJson}) async {
    if (_loaded && importedRegionalJson == null) return;

    try {
      final rawCities =
          await rootBundle.loadString('assets/data/offline_cities.json');
      final decodedCities = jsonDecode(rawCities);
      if (decodedCities is List) {
        _cities = decodedCities
            .whereType<Map<String, dynamic>>()
            .map(OfflineCity.fromJson)
            .toList();
      }
    } catch (_) {
      _cities = const [];
    }

    try {
      final rawRegional = await rootBundle
          .loadString('assets/timetables/regional_official_2026.json');
      _parseRegionalDataset(rawRegional);
    } catch (_) {}

    if (importedRegionalJson != null && importedRegionalJson.isNotEmpty) {
      try {
        _parseRegionalDataset(importedRegionalJson);
      } catch (_) {}
    }

    _loaded = true;
  }

  /// Imports an external annual official JSON timetable pack for offline use.
  int importCustomRegionalJson(String jsonText) {
    final decoded = jsonDecode(jsonText);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Root JSON must be an object.');
    }
    _parseRegionalDataset(jsonText);
    final schedules = decoded['officialSchedules'];
    if (schedules is Map) {
      var count = 0;
      for (final zoneEntry in schedules.values) {
        if (zoneEntry is Map) count += zoneEntry.length;
      }
      return count;
    }
    return 0;
  }

  void _parseRegionalDataset(String rawJson) {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) return;

    final authorities = decoded['authorities'];
    if (authorities is Map) {
      for (final entry in authorities.entries) {
        final authority = RegionalAuthority.fromName(entry.key.toString());
        if (authority == RegionalAuthority.none) continue;
        final val = entry.value;
        if (val is Map && val['zones'] is Map) {
          final zonesMap = val['zones'] as Map;
          final list = <RegionalZoneOption>[];
          for (final z in zonesMap.entries) {
            list.add(RegionalZoneOption(
              authority: authority,
              code: z.key.toString(),
              description: z.value.toString(),
            ));
          }
          _zonesByAuthority[authority] = list;
        }
      }
    }

    final schedules = decoded['officialSchedules'];
    if (schedules is Map) {
      for (final zoneEntry in schedules.entries) {
        final zoneCode = zoneEntry.key.toString();
        final daysMap = zoneEntry.value;
        if (daysMap is! Map) continue;
        final target = _officialTables.putIfAbsent(zoneCode, () => {});
        for (final dayEntry in daysMap.entries) {
          final dateIso = dayEntry.key.toString();
          final timesRaw = dayEntry.value;
          if (timesRaw is! Map) continue;
          target[dateIso] = {
            for (final t in timesRaw.entries)
              t.key.toString(): t.value.toString(),
          };
        }
      }
    }
  }

  List<RegionalZoneOption> zonesFor(RegionalAuthority authority) {
    return _zonesByAuthority[authority] ?? const [];
  }

  List<OfflineCity> searchCities(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return _cities;
    return _cities.where((c) {
      return c.name.toLowerCase().contains(q) ||
          c.country.toLowerCase().contains(q) ||
          (c.regionalZoneCode?.toLowerCase().contains(q) ?? false);
    }).toList();
  }

  /// Resolves a [DailyPrayerSchedule] by checking exact official regional rows
  /// first, and seamlessly falling back to authority-calibrated astronomical math
  /// for every day of the year.
  DailyPrayerSchedule resolveSchedule({
    required DateTime date,
    required AppSettings settings,
  }) {
    final baseDate = DateTime(date.year, date.month, date.day);
    final dateIso = PrayerCalculator.formatDateIso(baseDate);
    final zoneCode = settings.location.regionalZoneCode;
    final linkedAuth = settings.calculationMethod.linkedAuthority;

    if (linkedAuth != RegionalAuthority.none &&
        zoneCode != null &&
        _officialTables[zoneCode]?[dateIso] != null) {
      final row = _officialTables[zoneCode]![dateIso]!;
      final parsed = _parseOfficialRow(
        baseDate: baseDate,
        dateIso: dateIso,
        row: row,
        settings: settings,
        linkedAuth: linkedAuth,
        zoneCode: zoneCode,
      );
      if (parsed != null) return parsed;
    }

    return PrayerCalculator.calculateDay(
      date: baseDate,
      location: settings.location,
      method: settings.calculationMethod,
      params: settings.customParams,
      hijriOffsetDays: settings.hijriOffsetDays,
    );
  }

  DailyPrayerSchedule? _parseOfficialRow({
    required DateTime baseDate,
    required String dateIso,
    required Map<String, String> row,
    required AppSettings settings,
    required RegionalAuthority linkedAuth,
    required String zoneCode,
  }) {
    DateTime? parseHm(String key) {
      final raw = row[key];
      if (raw == null) return null;
      final parts = raw.split(':');
      if (parts.length < 2) return null;
      final h = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      if (h == null || m == null) return null;
      return DateTime(baseDate.year, baseDate.month, baseDate.day, h, m);
    }

    final fajr = parseHm('fajr');
    final sunrise = parseHm('sunrise');
    final dhuhr = parseHm('dhuhr');
    final asr = parseHm('asr');
    final maghrib = parseHm('maghrib');
    final isha = parseHm('isha');
    if (fajr == null ||
        sunrise == null ||
        dhuhr == null ||
        asr == null ||
        maghrib == null ||
        isha == null) {
      return null;
    }

    final params = settings.customParams;
    DateTime applyOffset(DateTime dt, PrayerWindow w) =>
        dt.add(Duration(minutes: params.offsetFor(w)));

    final fajrAdj = applyOffset(fajr, PrayerWindow.fajr);
    final sunriseAdj = applyOffset(sunrise, PrayerWindow.sunrise);
    final dhuhrAdj = applyOffset(dhuhr, PrayerWindow.dhuhr);
    final asrAdj = applyOffset(asr, PrayerWindow.asr);
    final maghribAdj = applyOffset(maghrib, PrayerWindow.maghrib);
    final ishaAdj = applyOffset(isha, PrayerWindow.isha);

    final imsakBase = parseHm('imsak') ??
        fajrAdj.subtract(Duration(minutes: params.imsakLeadMinutes));
    final imsakAdj = applyOffset(imsakBase, PrayerWindow.imsak);
    final suhoorAdj = fajrAdj.subtract(
      Duration(
        minutes: params.suhoorLeadMinutes - params.offsetFor(PrayerWindow.suhoor),
      ),
    );
    final ishraqAdj = sunriseAdj.add(
      Duration(
        minutes: params.ishraqLagMinutes + params.offsetFor(PrayerWindow.ishraq),
      ),
    );
    final duhaAdj = sunriseAdj.add(
      Duration(
        minutes: params.duhaLagMinutes + params.offsetFor(PrayerWindow.duha),
      ),
    );

    // Compute tomorrow's Fajr astronomically for exact last-third Qiyam
    final tomorrow = PrayerCalculator.calculateDay(
      date: baseDate.add(const Duration(days: 1)),
      location: settings.location,
      method: settings.calculationMethod,
      params: params,
      hijriOffsetDays: settings.hijriOffsetDays,
    );
    final nextFajr = tomorrow.timeOf(PrayerWindow.fajr) ??
        fajrAdj.add(const Duration(hours: 24));
    final nightSecs = nextFajr.difference(maghribAdj).inSeconds;
    final qiyamAdj = maghribAdj
        .add(Duration(seconds: (nightSecs * 2) ~/ 3))
        .add(Duration(minutes: params.offsetFor(PrayerWindow.qiyam)));

    return DailyPrayerSchedule(
      dateIso: dateIso,
      times: {
        PrayerWindow.suhoor: suhoorAdj,
        PrayerWindow.imsak: imsakAdj,
        PrayerWindow.fajr: fajrAdj,
        PrayerWindow.sunrise: sunriseAdj,
        PrayerWindow.ishraq: ishraqAdj,
        PrayerWindow.duha: duhaAdj,
        PrayerWindow.dhuhr: dhuhrAdj,
        PrayerWindow.asr: asrAdj,
        PrayerWindow.maghrib: maghribAdj,
        PrayerWindow.isha: ishaAdj,
        PrayerWindow.qiyam: qiyamAdj,
      },
      method: settings.calculationMethod,
      authority: linkedAuth,
      zoneCode: zoneCode,
      source: PrayerScheduleSource.officialRegionalTable,
    );
  }
}
