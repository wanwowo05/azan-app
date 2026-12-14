import 'dart:convert';

import 'package:azan_app/state/app_providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class SurahSummary {
  final int number;
  final String arabicName;
  final String transliteration;
  final String englishTitle;
  final String revelationType;
  final int ayahCount;

  const SurahSummary({
    required this.number,
    required this.arabicName,
    required this.transliteration,
    required this.englishTitle,
    required this.revelationType,
    required this.ayahCount,
  });

  factory SurahSummary.fromJson(Map<String, dynamic> json) {
    return SurahSummary(
      number: (json['number'] as num?)?.toInt() ?? 1,
      arabicName: json['arabicName']?.toString() ?? '',
      transliteration: json['transliteration']?.toString() ?? '',
      englishTitle: json['englishTitle']?.toString() ?? '',
      revelationType: json['revelationType']?.toString() ?? 'Makki',
      ayahCount: (json['ayahCount'] as num?)?.toInt() ?? 1,
    );
  }
}

class AyahEntry {
  final int number;
  final String arabic;
  final String en;
  final String ms;
  final String id;

  const AyahEntry({
    required this.number,
    required this.arabic,
    required this.en,
    required this.ms,
    required this.id,
  });

  String translationFor(String lang) {
    switch (lang) {
      case 'ms':
        return ms.isNotEmpty ? ms : en;
      case 'id':
        return id.isNotEmpty ? id : en;
      default:
        return en;
    }
  }

  factory AyahEntry.fromJson(Map<String, dynamic> json) {
    return AyahEntry(
      number: (json['number'] as num?)?.toInt() ?? 1,
      arabic: json['arabic']?.toString() ?? '',
      en: json['en']?.toString() ?? '',
      ms: json['ms']?.toString() ?? '',
      id: json['id']?.toString() ?? '',
    );
  }
}

class QuranOfflineData {
  final List<SurahSummary> surahs;
  final Map<int, List<AyahEntry>> ayahsBySurah;

  const QuranOfflineData({
    required this.surahs,
    required this.ayahsBySurah,
  });

  SurahSummary? surahByNumber(int number) {
    for (final s in surahs) {
      if (s.number == number) return s;
    }
    return null;
  }
}

/// Offline repository loading `assets/quran/quran_offline.json` and any
/// user-imported extended Quran JSON pack stored locally.
class QuranRepository {
  Future<QuranOfflineData> load({String? importedQuranJson}) async {
    final raw = await rootBundle.loadString('assets/quran/quran_offline.json');
    final decoded = jsonDecode(raw) as Map<String, dynamic>;

    final surahs = (decoded['surahs'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(SurahSummary.fromJson)
        .toList();

    final ayahsBySurah = <int, List<AyahEntry>>{};
    void mergeAyahMap(dynamic rawAyahs) {
      if (rawAyahs is! Map) return;
      for (final entry in rawAyahs.entries) {
        final surahNum = int.tryParse(entry.key.toString());
        if (surahNum == null || entry.value is! List) continue;
        final list = (entry.value as List)
            .whereType<Map<String, dynamic>>()
            .map(AyahEntry.fromJson)
            .toList();
        if (list.isNotEmpty) {
          ayahsBySurah[surahNum] = list;
        }
      }
    }

    mergeAyahMap(decoded['ayahs']);

    if (importedQuranJson != null && importedQuranJson.isNotEmpty) {
      try {
        final extra = jsonDecode(importedQuranJson);
        if (extra is Map<String, dynamic>) {
          mergeAyahMap(extra['ayahs']);
        }
      } catch (_) {}
    }

    return QuranOfflineData(surahs: surahs, ayahsBySurah: ayahsBySurah);
  }
}

final quranRepositoryProvider = Provider<QuranRepository>((ref) {
  return QuranRepository();
});

final quranOfflineDataProvider = FutureProvider<QuranOfflineData>((ref) async {
  final store = ref.watch(preferencesStoreProvider);
  final repo = ref.watch(quranRepositoryProvider);
  return repo.load(importedQuranJson: store.loadImportedQuranJson());
});
