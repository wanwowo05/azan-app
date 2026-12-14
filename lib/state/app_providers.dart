import 'dart:async';

import 'package:azan_app/core/calculations/hijri_calculator.dart';
import 'package:azan_app/core/calculations/musafir_calculator.dart';
import 'package:azan_app/core/models/app_settings.dart';
import 'package:azan_app/core/models/location_models.dart';
import 'package:azan_app/core/models/prayer_models.dart';
import 'package:azan_app/core/models/travel_models.dart';
import 'package:azan_app/core/models/weather_models.dart';
import 'package:azan_app/core/services/home_widget_sync_service.dart';
import 'package:azan_app/core/services/location_service.dart';
import 'package:azan_app/core/services/timezone_guardian.dart';
import 'package:azan_app/core/services/weather_service.dart';
import 'package:azan_app/core/storage/annual_prayer_cache_db.dart';
import 'package:azan_app/core/storage/local_preferences_store.dart';
import 'package:azan_app/core/storage/regional_timetable_service.dart';
import 'package:azan_app/core/theme/design_tokens.dart';
import 'package:azan_app/features/notifications/azan_notification_scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Overridden in `main.dart` and tests with an initialized [LocalPreferencesStore].
final preferencesStoreProvider = Provider<LocalPreferencesStore>((ref) {
  throw UnimplementedError('preferencesStoreProvider must be overridden');
});

final regionalTimetableServiceProvider =
    Provider<RegionalTimetableService>((ref) {
  return RegionalTimetableService();
});

final annualCacheDbProvider = Provider<AnnualPrayerCacheDb>((ref) {
  return AnnualPrayerCacheDb();
});

final locationServiceProvider = Provider<LocationService>((ref) {
  return LocationService();
});

final weatherServiceProvider = Provider<WeatherService>((ref) {
  return WeatherService(ref.watch(preferencesStoreProvider));
});

/// Central Riverpod state notifier managing all persisted user preferences.
class AppSettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() {
    final store = ref.watch(preferencesStoreProvider);
    return store.loadSettings();
  }

  Future<void> _commit(AppSettings next) async {
    state = next;
    await ref.read(preferencesStoreProvider).saveSettings(next);
  }

  Future<void> updateTheme(ThemeConfig theme) async {
    await _commit(state.copyWith(theme: theme));
  }

  Future<void> applyCuratedPalette(String paletteId) async {
    final palette = CuratedPalettes.byId(paletteId);
    await _commit(state.copyWith(
      theme: palette.toThemeConfig(
        widgetTransparent: state.theme.widgetTransparent,
        widgetOpacity: state.theme.widgetOpacity,
      ),
    ));
  }

  Future<void> setHomeBase(HomeBaseLocation? homeBase) async {
    await _commit(state.copyWith(
      travel: state.travel.copyWith(
        homeBase: homeBase,
        clearHomeBase: homeBase == null,
        autoSuggestPromptDismissed: false,
      ),
    ));
  }

  Future<void> setMusafirThresholdKm(double km) async {
    await _commit(state.copyWith(
      travel: state.travel.copyWith(
        distanceThresholdKm: km.clamp(1.0, 500.0),
      ),
    ));
  }

  Future<void> setMusafirMode(bool enabled) async {
    await _commit(state.copyWith(
      travel: state.travel.copyWith(musafirModeEnabled: enabled),
    ));
  }

  Future<void> dismissMusafirPrompt() async {
    await _commit(state.copyWith(
      travel: state.travel.copyWith(autoSuggestPromptDismissed: true),
    ));
  }

  Future<void> enableQuietMode({
    required DateTime until,
    required bool vibrateOnly,
    required String label,
  }) async {
    await _commit(state.copyWith(
      quietMode: QuietModeState(
        until: until,
        vibrateOnly: vibrateOnly,
        label: label,
      ),
    ));
  }

  Future<void> clearQuietMode() async {
    await _commit(state.copyWith(quietMode: const QuietModeState()));
  }

  Future<void> updateLocation(
    UserLocation location, {
    CalculationMethod? recommendedMethod,
  }) async {
    final nextMethod = recommendedMethod ?? state.calculationMethod;
    final nextAuth = nextMethod.linkedAuthority != RegionalAuthority.none
        ? nextMethod.linkedAuthority
        : location.regionalAuthority;
    await _commit(state.copyWith(
      location: location,
      calculationMethod: nextMethod,
      regionalAuthority: nextAuth,
    ));
  }

  Future<void> setCalculationMethod(CalculationMethod method) async {
    final linked = method.linkedAuthority;
    await _commit(state.copyWith(
      calculationMethod: method,
      regionalAuthority:
          linked != RegionalAuthority.none ? linked : RegionalAuthority.none,
    ));
  }

  Future<void> updateCustomParams(CustomCalculationParams params) async {
    await _commit(state.copyWith(customParams: params));
  }

  Future<void> toggleSunnahWindow(PrayerWindow window, bool visible) async {
    final next = Set<PrayerWindow>.from(state.visibleSunnahWindows);
    if (visible) {
      next.add(window);
    } else {
      next.remove(window);
    }
    await _commit(state.copyWith(visibleSunnahWindows: next));
  }

  Future<void> reorderDashboardCards(int oldIndex, int newIndex) async {
    final list = List<DashboardCardId>.from(state.dashboardCardOrder);
    final item = list.removeAt(oldIndex);
    list.insert(newIndex.clamp(0, list.length), item);
    await _commit(state.copyWith(dashboardCardOrder: list));
  }

  Future<void> toggleDashboardCardVisibility(
    DashboardCardId cardId,
    bool visible,
  ) async {
    final hidden = Set<DashboardCardId>.from(state.hiddenDashboardCards);
    if (visible) {
      hidden.remove(cardId);
    } else {
      hidden.add(cardId);
    }
    await _commit(state.copyWith(hiddenDashboardCards: hidden));
  }

  Future<void> updateNotifications(NotificationPreferences prefs) async {
    await _commit(state.copyWith(notifications: prefs));
  }

  Future<void> cyclePrayerSoundMode(PrayerWindow window) async {
    final current = state.notifications.modeFor(window);
    final updatedModes =
        Map<PrayerWindow, PrayerSoundMode>.from(state.notifications.prayerModes);
    updatedModes[window] = current.nextMode;
    await _commit(state.copyWith(
      notifications: state.notifications.copyWith(prayerModes: updatedModes),
    ));
  }

  Future<void> setHijriOffsetDays(int offset) async {
    await _commit(state.copyWith(hijriOffsetDays: offset.clamp(-2, 2)));
  }

  Future<void> setUse24HourFormat(bool value) async {
    await _commit(state.copyWith(use24HourFormat: value));
  }

  Future<void> setQuranArabicFontSize(double size) async {
    await _commit(state.copyWith(quranArabicFontSize: size.clamp(18.0, 44.0)));
  }

  Future<void> setQuranTranslationLang(String lang) async {
    await _commit(state.copyWith(quranTranslationLang: lang));
  }

  Future<void> setWeatherEnabled(bool enabled) async {
    if (!enabled) {
      await ref.read(preferencesStoreProvider).clearWeatherCache();
    }
    await _commit(state.copyWith(weatherEnabled: enabled));
  }

  Future<void> reloadFromStore() async {
    state = ref.read(preferencesStoreProvider).loadSettings();
  }
}

final appSettingsProvider =
    NotifierProvider<AppSettingsNotifier, AppSettings>(AppSettingsNotifier.new);

/// Selected date shown on the dashboard timetable (defaults to today).
class SelectedDateNotifier extends Notifier<DateTime> {
  @override
  DateTime build() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  void setDate(DateTime date) {
    state = DateTime(date.year, date.month, date.day);
  }

  void shiftDays(int delta) {
    state = state.add(Duration(days: delta));
  }

  void resetToToday() {
    final now = DateTime.now();
    state = DateTime(now.year, now.month, now.day);
  }
}

final selectedDateProvider =
    NotifierProvider<SelectedDateNotifier, DateTime>(SelectedDateNotifier.new);

/// Initializes bundled assets, populates the 365/366-day offline SQLite cache,
/// checks timezone consistency, and keeps Home Screen widgets synced.
final annualCacheWarmupProvider = FutureProvider<int>((ref) async {
  final settings = ref.watch(appSettingsProvider);
  final store = ref.watch(preferencesStoreProvider);
  final timetable = ref.watch(regionalTimetableServiceProvider);
  final db = ref.watch(annualCacheDbProvider);

  await TimezoneGuardian.syncAndDetectChange(store);
  await timetable.ensureLoaded(
    importedRegionalJson: store.loadImportedRegionalJson(),
  );

  final now = DateTime.now();
  final count = await db.ensureYearCached(
    year: now.year,
    settings: settings,
    timetableService: timetable,
  );

  final todaySchedule = await db.getScheduleForDate(
    date: now,
    settings: settings,
    timetableService: timetable,
  );
  await HomeWidgetSyncService.sync(
    settings: settings,
    schedule: todaySchedule,
    nowOverride: now,
  );

  return count;
});

/// Resolves today's schedule immediately (synchronously via engine/regional map)
/// while SQLite annual caching runs in parallel.
final todayScheduleProvider = Provider<DailyPrayerSchedule>((ref) {
  final settings = ref.watch(appSettingsProvider);
  final timetable = ref.watch(regionalTimetableServiceProvider);
  ref.watch(annualCacheWarmupProvider);
  return timetable.resolveSchedule(date: DateTime.now(), settings: settings);
});

/// Tomorrow's schedule (for post-Isha countdown & Qiyam duration).
final tomorrowScheduleProvider = Provider<DailyPrayerSchedule>((ref) {
  final settings = ref.watch(appSettingsProvider);
  final timetable = ref.watch(regionalTimetableServiceProvider);
  return timetable.resolveSchedule(
    date: DateTime.now().add(const Duration(days: 1)),
    settings: settings,
  );
});

/// Schedule for the currently scrubbed date on the Dashboard.
final selectedDateScheduleProvider = Provider<DailyPrayerSchedule>((ref) {
  final settings = ref.watch(appSettingsProvider);
  final selectedDate = ref.watch(selectedDateProvider);
  final timetable = ref.watch(regionalTimetableServiceProvider);
  ref.watch(annualCacheWarmupProvider);
  return timetable.resolveSchedule(date: selectedDate, settings: settings);
});

/// 1-second tick stream for smooth glanceable countdowns.
final clockTickProvider = StreamProvider<DateTime>((ref) {
  final controller = StreamController<DateTime>();
  controller.add(DateTime.now());
  final timer = Timer.periodic(const Duration(seconds: 1), (_) {
    if (!controller.isClosed) {
      controller.add(DateTime.now());
    }
  });
  ref.onDispose(() {
    timer.cancel();
    controller.close();
  });
  return controller.stream;
});

/// Active Hijri date reactive to clock & manual Hijri day adjustment.
final todayHijriDateProvider = Provider<HijriDate>((ref) {
  final settings = ref.watch(appSettingsProvider);
  final now = ref.watch(clockTickProvider).valueOrNull ?? DateTime.now();
  return HijriCalculator.fromGregorian(
    now,
    offsetDays: settings.hijriOffsetDays,
  );
});

/// Optional anonymous weather forecast (disabled by default).
final weatherSnapshotProvider = FutureProvider<WeatherCachePayload?>((ref) {
  final settings = ref.watch(appSettingsProvider);
  final weather = ref.watch(weatherServiceProvider);
  return weather.fetchIfEnabled(
    enabled: settings.weatherEnabled,
    location: settings.location,
  );
});

/// Persisted Tasbih counter state.
class TasbihNotifier extends Notifier<TasbihState> {
  @override
  TasbihState build() {
    return ref.watch(preferencesStoreProvider).loadTasbihState();
  }

  Future<bool> increment() async {
    var nextCount = state.count + 1;
    var nextLaps = state.laps;
    var completedLap = false;
    if (state.target > 0 && nextCount >= state.target) {
      nextCount = 0;
      nextLaps += 1;
      completedLap = true;
    }
    final next = state.copyWith(
      count: nextCount,
      laps: nextLaps,
      lifetimeTotal: state.lifetimeTotal + 1,
    );
    state = next;
    await ref.read(preferencesStoreProvider).saveTasbihState(next);
    return completedLap;
  }

  Future<void> resetCurrent() async {
    final next = state.copyWith(count: 0, laps: 0);
    state = next;
    await ref.read(preferencesStoreProvider).saveTasbihState(next);
  }

  Future<void> setTarget(int target) async {
    final next = state.copyWith(target: target, count: 0);
    state = next;
    await ref.read(preferencesStoreProvider).saveTasbihState(next);
  }

  Future<void> setPhraseIndex(int idx) async {
    final next = state.copyWith(phraseIndex: idx);
    state = next;
    await ref.read(preferencesStoreProvider).saveTasbihState(next);
  }
}

final tasbihProvider =
    NotifierProvider<TasbihNotifier, TasbihState>(TasbihNotifier.new);

/// Persisted global Quran Last Read, Bookmarks, and Pinned Surahs.
class QuranUserState {
  final QuranLastRead? lastRead;
  final Set<String> bookmarks;
  final List<int> pinnedSurahs;

  const QuranUserState({
    required this.lastRead,
    required this.bookmarks,
    required this.pinnedSurahs,
  });
}

class QuranUserStateNotifier extends Notifier<QuranUserState> {
  @override
  QuranUserState build() {
    final store = ref.watch(preferencesStoreProvider);
    return QuranUserState(
      lastRead: store.loadLastRead(),
      bookmarks: store.loadQuranBookmarks(),
      pinnedSurahs: store.loadPinnedSurahs(),
    );
  }

  Future<void> setLastRead(int surahNumber, int ayahNumber, String surahName) async {
    final lr = QuranLastRead(
      surahNumber: surahNumber,
      ayahNumber: ayahNumber,
      surahName: surahName,
      updatedAt: DateTime.now(),
    );
    await ref.read(preferencesStoreProvider).saveLastRead(lr);
    state = QuranUserState(
      lastRead: lr,
      bookmarks: state.bookmarks,
      pinnedSurahs: state.pinnedSurahs,
    );
  }

  Future<void> toggleBookmark(int surahNumber, int ayahNumber) async {
    final key = '$surahNumber:$ayahNumber';
    final next = Set<String>.from(state.bookmarks);
    if (next.contains(key)) {
      next.remove(key);
    } else {
      next.add(key);
    }
    await ref.read(preferencesStoreProvider).saveQuranBookmarks(next);
    state = QuranUserState(
      lastRead: state.lastRead,
      bookmarks: next,
      pinnedSurahs: state.pinnedSurahs,
    );
  }

  Future<void> togglePinnedSurah(int surahNumber) async {
    final next = List<int>.from(state.pinnedSurahs);
    if (next.contains(surahNumber)) {
      next.remove(surahNumber);
    } else {
      next.add(surahNumber);
    }
    await ref.read(preferencesStoreProvider).savePinnedSurahs(next);
    state = QuranUserState(
      lastRead: state.lastRead,
      bookmarks: state.bookmarks,
      pinnedSurahs: next,
    );
  }
}

final quranUserStateProvider =
    NotifierProvider<QuranUserStateNotifier, QuranUserState>(
  QuranUserStateNotifier.new,
);

/// Reactive Musafir eligibility, Jamak window, and Qasr rakaat summary.
final musafirStatusProvider = Provider<MusafirStatus>((ref) {
  final settings = ref.watch(appSettingsProvider);
  final schedule = ref.watch(todayScheduleProvider);
  final tomorrow = ref.watch(tomorrowScheduleProvider);
  final now = ref.watch(clockTickProvider).valueOrNull ?? DateTime.now();

  final homeBase = settings.travel.homeBase;
  final thresholdKm = settings.travel.distanceThresholdKm;
  final distanceKm = homeBase == null
      ? null
      : MusafirCalculator.distanceKm(
          homeBase: homeBase,
          currentLocation: settings.location,
        );
  final eligible = distanceKm != null &&
      MusafirCalculator.isEligibleForMusafir(distanceKm, thresholdKm);
  final active = settings.travel.musafirModeEnabled;
  final shouldSuggest =
      eligible && !active && !settings.travel.autoSuggestPromptDismissed;
  final jamak = active
      ? MusafirCalculator.computeJamakWindow(
          schedule: schedule,
          now: now,
          tomorrowFajr: tomorrow.timeOf(PrayerWindow.fajr),
        )
      : null;

  return MusafirStatus(
    hasHomeBase: homeBase != null,
    distanceFromHomeKm: distanceKm,
    thresholdKm: thresholdKm,
    isDistanceEligible: eligible,
    isMusafirActive: active,
    shouldSuggestEnabling: shouldSuggest,
    activeJamakWindow: jamak,
    qasrReminders: MusafirCalculator.qasrReminders(),
  );
});

/// Manages locally cached offline city packs for travel readiness.
class TravelPacksNotifier extends Notifier<List<OfflineTravelPack>> {
  @override
  List<OfflineTravelPack> build() {
    return ref.watch(preferencesStoreProvider).loadTravelPacks();
  }

  Future<void> addAndCachePack(OfflineCity city) async {
    final settings = ref.read(appSettingsProvider);
    final timetable = ref.read(regionalTimetableServiceProvider);
    final db = ref.read(annualCacheDbProvider);
    final store = ref.read(preferencesStoreProvider);

    await timetable.ensureLoaded(
      importedRegionalJson: store.loadImportedRegionalJson(),
    );

    final year = DateTime.now().year;
    final packLocation = city.toUserLocation();
    final tempSettings = settings.copyWith(
      location: packLocation,
      calculationMethod: city.recommendedMethod,
      regionalAuthority: city.recommendedMethod.linkedAuthority != RegionalAuthority.none
          ? city.recommendedMethod.linkedAuthority
          : city.regionalAuthority,
    );

    final cachedDays = await db.ensureYearCached(
      year: year,
      settings: tempSettings,
      timetableService: timetable,
    );

    final pack = OfflineTravelPack(
      cityId: city.id,
      cityName: city.name,
      country: city.country,
      latitude: city.latitude,
      longitude: city.longitude,
      elevation: city.elevation,
      utcOffsetHours: city.utcOffsetHours,
      timezoneId: city.timezoneId,
      method: tempSettings.calculationMethod,
      authority: tempSettings.regionalAuthority,
      zoneCode: city.regionalZoneCode,
      cachedYear: year,
      cachedDaysCount: cachedDays,
      savedAt: DateTime.now(),
    );

    final next = [
      pack,
      ...state.where((p) => p.cityId != city.id),
    ];
    state = next;
    await store.saveTravelPacks(next);
  }

  Future<void> removePack(String cityId) async {
    final next = state.where((p) => p.cityId != cityId).toList();
    state = next;
    await ref.read(preferencesStoreProvider).saveTravelPacks(next);
  }

  Future<void> activatePack(OfflineTravelPack pack) async {
    await ref.read(appSettingsProvider.notifier).updateLocation(
          pack.toUserLocation(),
          recommendedMethod: pack.method,
        );
  }
}

final travelPacksProvider =
    NotifierProvider<TravelPacksNotifier, List<OfflineTravelPack>>(
  TravelPacksNotifier.new,
);

/// Diagnostic health check for local prayer notifications & quiet mode.
final notificationHealthProvider =
    FutureProvider<NotificationHealthStatus>((ref) async {
  final settings = ref.watch(appSettingsProvider);
  final scheduler = ref.watch(azanNotificationSchedulerProvider);
  return scheduler.checkNotificationHealth(settings: settings);
});
