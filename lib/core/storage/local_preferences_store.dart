import 'dart:convert';

import 'package:azan_app/core/models/app_settings.dart';
import 'package:azan_app/core/models/travel_models.dart';
import 'package:azan_app/core/models/weather_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

class QuranLastRead {
  final int surahNumber;
  final int ayahNumber;
  final String surahName;
  final DateTime updatedAt;

  const QuranLastRead({
    required this.surahNumber,
    required this.ayahNumber,
    required this.surahName,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() => {
        'surahNumber': surahNumber,
        'ayahNumber': ayahNumber,
        'surahName': surahName,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory QuranLastRead.fromJson(Map<String, dynamic> json) {
    return QuranLastRead(
      surahNumber: (json['surahNumber'] as num?)?.toInt() ?? 1,
      ayahNumber: (json['ayahNumber'] as num?)?.toInt() ?? 1,
      surahName: json['surahName']?.toString() ?? 'Al-Fatihah',
      updatedAt: DateTime.tryParse(json['updatedAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

class TasbihState {
  final int count;
  final int target;
  final int laps;
  final int lifetimeTotal;
  final int phraseIndex;

  const TasbihState({
    this.count = 0,
    this.target = 33,
    this.laps = 0,
    this.lifetimeTotal = 0,
    this.phraseIndex = 0,
  });

  TasbihState copyWith({
    int? count,
    int? target,
    int? laps,
    int? lifetimeTotal,
    int? phraseIndex,
  }) {
    return TasbihState(
      count: count ?? this.count,
      target: target ?? this.target,
      laps: laps ?? this.laps,
      lifetimeTotal: lifetimeTotal ?? this.lifetimeTotal,
      phraseIndex: phraseIndex ?? this.phraseIndex,
    );
  }

  Map<String, dynamic> toJson() => {
        'count': count,
        'target': target,
        'laps': laps,
        'lifetimeTotal': lifetimeTotal,
        'phraseIndex': phraseIndex,
      };

  factory TasbihState.fromJson(Map<String, dynamic> json) {
    return TasbihState(
      count: (json['count'] as num?)?.toInt() ?? 0,
      target: (json['target'] as num?)?.toInt() ?? 33,
      laps: (json['laps'] as num?)?.toInt() ?? 0,
      lifetimeTotal: (json['lifetimeTotal'] as num?)?.toInt() ?? 0,
      phraseIndex: (json['phraseIndex'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Strictly on-device persistence wrapper backed by [SharedPreferences].
/// Zero cloud sync, zero analytics, zero external tracking identifiers.
class LocalPreferencesStore {
  static const String _kSettings = 'azan_app_settings_v1';
  static const String _kLastRead = 'azan_quran_last_read_v1';
  static const String _kBookmarks = 'azan_quran_bookmarks_v1';
  static const String _kPinnedSurahs = 'azan_quran_pinned_v1';
  static const String _kTasbih = 'azan_tasbih_state_v1';
  static const String _kWeatherCache = 'azan_weather_cache_v1';
  static const String _kLastTimezoneOffset = 'azan_last_tz_offset_min_v1';
  static const String _kLastTimezoneName = 'azan_last_tz_name_v1';
  static const String _kImportedRegionalJson = 'azan_imported_regional_json_v1';
  static const String _kImportedQuranJson = 'azan_imported_quran_json_v1';
  static const String _kTravelPacks = 'azan_travel_packs_v1';

  final SharedPreferences _prefs;

  LocalPreferencesStore(this._prefs);

  static Future<LocalPreferencesStore> open() async {
    final prefs = await SharedPreferences.getInstance();
    return LocalPreferencesStore(prefs);
  }

  AppSettings loadSettings() {
    final raw = _prefs.getString(_kSettings);
    if (raw == null || raw.isEmpty) return AppSettings.defaults();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return AppSettings.fromJson(decoded);
      }
    } catch (_) {
      // Fall back safely on corrupted local string.
    }
    return AppSettings.defaults();
  }

  Future<void> saveSettings(AppSettings settings) async {
    await _prefs.setString(_kSettings, jsonEncode(settings.toJson()));
  }

  QuranLastRead? loadLastRead() {
    final raw = _prefs.getString(_kLastRead);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return QuranLastRead.fromJson(decoded);
      }
    } catch (_) {}
    return null;
  }

  Future<void> saveLastRead(QuranLastRead lastRead) async {
    await _prefs.setString(_kLastRead, jsonEncode(lastRead.toJson()));
  }

  /// Bookmarks are stored as `surahNumber:ayahNumber` keys.
  Set<String> loadQuranBookmarks() {
    final list = _prefs.getStringList(_kBookmarks);
    return list != null ? list.toSet() : <String>{};
  }

  Future<void> saveQuranBookmarks(Set<String> keys) async {
    await _prefs.setStringList(_kBookmarks, keys.toList()..sort());
  }

  List<int> loadPinnedSurahs() {
    final raw = _prefs.getStringList(_kPinnedSurahs);
    if (raw == null) return const [18, 67, 36, 56]; // Al-Kahf, Al-Mulk, Ya-Sin, Al-Waqi'ah
    final parsed = <int>[];
    for (final s in raw) {
      final n = int.tryParse(s);
      if (n != null && n >= 1 && n <= 114) parsed.add(n);
    }
    return parsed;
  }

  Future<void> savePinnedSurahs(List<int> surahNumbers) async {
    await _prefs.setStringList(
      _kPinnedSurahs,
      surahNumbers.map((e) => e.toString()).toList(),
    );
  }

  TasbihState loadTasbihState() {
    final raw = _prefs.getString(_kTasbih);
    if (raw == null || raw.isEmpty) return const TasbihState();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return TasbihState.fromJson(decoded);
      }
    } catch (_) {}
    return const TasbihState();
  }

  Future<void> saveTasbihState(TasbihState state) async {
    await _prefs.setString(_kTasbih, jsonEncode(state.toJson()));
  }

  WeatherCachePayload? loadWeatherCache() {
    final raw = _prefs.getString(_kWeatherCache);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return WeatherCachePayload.fromJson(decoded);
      }
    } catch (_) {}
    return null;
  }

  Future<void> saveWeatherCache(WeatherCachePayload payload) async {
    await _prefs.setString(_kWeatherCache, jsonEncode(payload.toJson()));
  }

  Future<void> clearWeatherCache() async {
    await _prefs.remove(_kWeatherCache);
  }

  int? loadLastTimezoneOffsetMinutes() => _prefs.getInt(_kLastTimezoneOffset);
  String? loadLastTimezoneName() => _prefs.getString(_kLastTimezoneName);

  Future<void> saveLastTimezoneSnapshot(int offsetMinutes, String name) async {
    await _prefs.setInt(_kLastTimezoneOffset, offsetMinutes);
    await _prefs.setString(_kLastTimezoneName, name);
  }

  String? loadImportedRegionalJson() =>
      _prefs.getString(_kImportedRegionalJson);

  Future<void> saveImportedRegionalJson(String jsonText) async {
    await _prefs.setString(_kImportedRegionalJson, jsonText);
  }

  String? loadImportedQuranJson() => _prefs.getString(_kImportedQuranJson);

  Future<void> saveImportedQuranJson(String jsonText) async {
    await _prefs.setString(_kImportedQuranJson, jsonText);
  }

  List<OfflineTravelPack> loadTravelPacks() {
    final raw = _prefs.getString(_kTravelPacks);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .whereType<Map<String, dynamic>>()
            .map(OfflineTravelPack.fromJson)
            .toList();
      }
    } catch (_) {}
    return const [];
  }

  Future<void> saveTravelPacks(List<OfflineTravelPack> packs) async {
    await _prefs.setString(
      _kTravelPacks,
      jsonEncode(packs.map((e) => e.toJson()).toList()),
    );
  }

  /// Exports all user preferences & worship progress to a single local JSON string.
  String exportBackupJson() {
    final map = <String, dynamic>{
      'exportedAt': DateTime.now().toIso8601String(),
      'settings': loadSettings().toJson(),
      'lastRead': loadLastRead()?.toJson(),
      'bookmarks': loadQuranBookmarks().toList(),
      'pinnedSurahs': loadPinnedSurahs(),
      'tasbih': loadTasbihState().toJson(),
      'travelPacks': loadTravelPacks().map((e) => e.toJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(map);
  }

  /// Wipes all locally stored user data cleanly.
  Future<void> wipeAllLocalData() async {
    await _prefs.clear();
  }
}
