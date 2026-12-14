import 'dart:convert';

import 'package:azan_app/core/calculations/prayer_calculator.dart';
import 'package:azan_app/core/models/app_settings.dart';
import 'package:azan_app/core/models/prayer_models.dart';
import 'package:azan_app/core/storage/regional_timetable_service.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Offline SQLite annual prayer cache storing 365/366 days per location & method.
/// Falls back cleanly to an in-memory map if native SQLite is unavailable (tests).
class AnnualPrayerCacheDb {
  static const String _dbName = 'azan_offline_v1.db';
  static const String _table = 'annual_prayer_cache';

  Database? _db;
  bool _sqliteUnavailable = false;
  final Map<String, Map<String, DailyPrayerSchedule>> _memoryCache = {};

  Future<Database?> _openDb() async {
    if (_sqliteUnavailable) return null;
    if (_db != null) return _db;
    try {
      final dbDir = await getDatabasesPath();
      final dbPath = p.join(dbDir, _dbName);
      _db = await openDatabase(
        dbPath,
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE $_table (
              cache_scope TEXT NOT NULL,
              year INTEGER NOT NULL,
              date_iso TEXT NOT NULL,
              payload_json TEXT NOT NULL,
              PRIMARY KEY (cache_scope, date_iso)
            )
          ''');
          await db.execute(
            'CREATE INDEX idx_scope_year ON $_table (cache_scope, year)',
          );
        },
      );
      return _db;
    } catch (_) {
      _sqliteUnavailable = true;
      return null;
    }
  }

  /// Ensures all 365/366 days of [year] are cached locally for the active settings.
  /// Returns total days cached for ([settings.scheduleCacheScope], [year]).
  Future<int> ensureYearCached({
    required int year,
    required AppSettings settings,
    required RegionalTimetableService timetableService,
  }) async {
    final scope = settings.scheduleCacheScope;
    final expectedDays = _isLeapYear(year) ? 366 : 365;
    final db = await _openDb();

    if (db == null) {
      final bucket = _memoryCache.putIfAbsent(scope, () => {});
      final prefix = '$year-';
      final existing = bucket.keys.where((k) => k.startsWith(prefix)).length;
      if (existing >= expectedDays) return existing;

      var cursor = DateTime(year, 1, 1);
      for (var i = 0; i < expectedDays; i++) {
        final schedule = timetableService.resolveSchedule(
          date: cursor,
          settings: settings,
        );
        bucket[schedule.dateIso] = schedule;
        cursor = cursor.add(const Duration(days: 1));
      }
      return expectedDays;
    }

    final countRes = await db.rawQuery(
      'SELECT COUNT(*) AS cnt FROM $_table WHERE cache_scope = ? AND year = ?',
      [scope, year],
    );
    final existingCount = (countRes.first['cnt'] as int?) ?? 0;
    if (existingCount >= expectedDays) {
      return existingCount;
    }

    final batch = db.batch();
    var cursor = DateTime(year, 1, 1);
    final memBucket = _memoryCache.putIfAbsent(scope, () => {});
    for (var i = 0; i < expectedDays; i++) {
      final schedule = timetableService.resolveSchedule(
        date: cursor,
        settings: settings,
      );
      memBucket[schedule.dateIso] = schedule;
      batch.insert(
        _table,
        {
          'cache_scope': scope,
          'year': year,
          'date_iso': schedule.dateIso,
          'payload_json': jsonEncode(schedule.toJson()),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      cursor = cursor.add(const Duration(days: 1));
    }
    await batch.commit(noResult: true);
    return expectedDays;
  }

  /// Fetches a single day from cache (auto-computing and saving if missing).
  Future<DailyPrayerSchedule> getScheduleForDate({
    required DateTime date,
    required AppSettings settings,
    required RegionalTimetableService timetableService,
  }) async {
    final dateOnly = DateTime(date.year, date.month, date.day);
    final dateIso = PrayerCalculator.formatDateIso(dateOnly);
    final scope = settings.scheduleCacheScope;

    final memHit = _memoryCache[scope]?[dateIso];
    if (memHit != null) return memHit;

    final db = await _openDb();
    if (db != null) {
      final rows = await db.query(
        _table,
        columns: ['payload_json'],
        where: 'cache_scope = ? AND date_iso = ?',
        whereArgs: [scope, dateIso],
        limit: 1,
      );
      if (rows.isNotEmpty) {
        final raw = rows.first['payload_json']?.toString();
        if (raw != null) {
          final parsed =
              DailyPrayerSchedule.fromJson(jsonDecode(raw) as Map<String, dynamic>);
          _memoryCache.putIfAbsent(scope, () => {})[dateIso] = parsed;
          return parsed;
        }
      }
    }

    final computed = timetableService.resolveSchedule(
      date: dateOnly,
      settings: settings,
    );
    _memoryCache.putIfAbsent(scope, () => {})[dateIso] = computed;
    if (db != null) {
      await db.insert(
        _table,
        {
          'cache_scope': scope,
          'year': dateOnly.year,
          'date_iso': dateIso,
          'payload_json': jsonEncode(computed.toJson()),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    return computed;
  }

  /// Clears all cached rows (used when user imports new official timetable or wipes vault).
  Future<void> clearAll() async {
    _memoryCache.clear();
    final db = await _openDb();
    if (db != null) {
      await db.delete(_table);
    }
  }

  static bool _isLeapYear(int year) =>
      (year % 4 == 0 && year % 100 != 0) || (year % 400 == 0);
}
