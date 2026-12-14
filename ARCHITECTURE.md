# AzanApp Architecture Blueprint (iman Pro–Inspired, Privacy-First)

## 1. Core Principles
- **Zero Clutter:** Glanceable, calm typography with no ads, analytics, telemetry, or social feeds.
- **Privacy-First:** Zero personal data leaves the device. Location coordinates, bookmarks, Tasbih counts, Hijri adjustments, and preferences remain inside local `SharedPreferences` and `sqflite`. Weather is strictly opt-in and sends only coordinates rounded to `0.1°` (~11 km).
- **Offline-First:** Annual prayer schedules (365/366 days) are precomputed and cached locally in SQLite so the app, notifications, and home screen widgets run reliably without internet.
- **Deep Customization:** Independent Header and Body color theming, OLED dark mode, reorderable/hideable dashboard cards, and automatic color/opacity synchronization to native Android & iOS Home Screen widgets (including transparent glass mode).

---

## 2. Folder Structure

```text
AzanApp/
├── ARCHITECTURE.md
├── README.md
├── pubspec.yaml
├── analysis_options.yaml
├── assets/
│   ├── audio/
│   │   ├── README_AUDIO.md
│   │   ├── short_azan_takbir.wav
│   │   ├── subtle_dew_drop.wav
│   │   └── subtle_wood_chime.wav
│   ├── data/
│   │   └── offline_cities.json
│   ├── quran/
│   │   └── quran_offline.json
│   ├── readings/
│   │   └── worship_readings.json
│   └── timetables/
│       └── regional_official_2026.json
├── android/app/src/main/
│   ├── AndroidManifest.xml
│   ├── kotlin/com/imanminimal/azan_app/
│   │   ├── MainActivity.kt
│   │   └── AzanHomeWidgetProvider.kt
│   └── res/
│       ├── layout/azan_home_widget.xml
│       └── xml/azan_home_widget_info.xml
├── ios/
│   ├── Runner/Info.plist
│   └── AzanWidget/AzanWidget.swift
├── lib/
│   ├── main.dart
│   ├── app.dart
│   ├── core/
│   │   ├── calculations/
│   │   │   ├── astronomical_math.dart
│   │   │   ├── hijri_calculator.dart
│   │   │   ├── prayer_calculator.dart
│   │   │   └── qibla_calculator.dart
│   │   ├── models/
│   │   │   ├── app_settings.dart
│   │   │   ├── location_models.dart
│   │   │   ├── prayer_models.dart
│   │   │   └── weather_models.dart
│   │   ├── services/
│   │   │   ├── home_widget_sync_service.dart
│   │   │   ├── location_service.dart
│   │   │   ├── maps_launcher_service.dart
│   │   │   ├── timezone_guardian.dart
│   │   │   ├── wav_tone_generator.dart
│   │   │   └── weather_service.dart
│   │   ├── storage/
│   │   │   ├── annual_prayer_cache_db.dart
│   │   │   ├── local_preferences_store.dart
│   │   │   └── regional_timetable_service.dart
│   │   └── theme/
│   │       └── app_theme.dart
│   ├── state/
│   │   └── app_providers.dart
│   └── features/
│       ├── dashboard/
│       │   ├── dashboard_screen.dart
│       │   └── widgets/
│       │       ├── dashboard_extra_cards.dart
│       │       ├── prayer_header_banner.dart
│       │       └── timetable_card.dart
│       ├── hijri/
│       │   └── hijri_calendar_screen.dart
│       ├── notifications/
│       │   ├── azan_audio_service.dart
│       │   ├── azan_notification_scheduler.dart
│       │   └── notification_settings_screen.dart
│       ├── qibla/
│       │   └── qibla_compass_screen.dart
│       ├── quran/
│       │   ├── quran_home_screen.dart
│       │   ├── quran_models_and_repo.dart
│       │   └── surah_reader_screen.dart
│       ├── settings/
│       │   ├── location_method_settings_screen.dart
│       │   ├── settings_screen.dart
│       │   └── theme_widget_settings_screen.dart
│       ├── tools/
│       │   ├── night_clock_screen.dart
│       │   └── tools_hub_screen.dart
│       └── worship/
│           ├── reading_detail_screen.dart
│           ├── tasbih_screen.dart
│           └── worship_hub_screen.dart
└── test/
    ├── prayer_calculator_test.dart
    ├── qibla_and_hijri_test.dart
    └── widget_smoke_test.dart
```

---

## 3. Core Domain Models

| Model | File | Responsibility |
| :--- | :--- | :--- |
| `PrayerWindow`, `DailyPrayerSchedule`, `CustomCalculationParams`, `CalculationMethod`, `RegionalAuthority` | `lib/core/models/prayer_models.dart` | Represents the 5 obligatory prayers plus `Suhoor`, `Imsak`, `Shuruq`, `Ishraq`, `Duha`, and `Qiyam`, calculation presets, official regional authority provenance, and active countdown math. |
| `UserLocation`, `OfflineCity`, `LocationMode` | `lib/core/models/location_models.dart` | Encapsulates Automatic GPS vs. Fixed Offline coordinates, regional zone code, UTC offset, and spatial cache key. |
| `AppSettings`, `ThemeConfig`, `NotificationPreferences`, `DashboardCardId` | `lib/core/models/app_settings.dart` | Stores header/body ARGB colors, transparent widget opacity, dashboard card ordering/visibility, audio voices, pre-solah reminders, Quran font/language, and Hijri adjustment. |
| `WeatherCachePayload`, `HourlyWeatherPoint` | `lib/core/models/weather_models.dart` | Optional anonymous Open-Meteo hourly forecast cached for 6 hours. |
| `HijriDate`, `FastingDayInfo`, `HijriBirthdayReport` | `lib/core/calculations/hijri_calculator.dart` | Bidirectional Hijri/Gregorian date conversion, Sunnah/prohibited fasting classification, and Hijri age calculator. |
| `SurahSummary`, `AyahEntry`, `QuranLastRead`, `ReadingCollection` | `lib/features/quran/quran_models_and_repo.dart` | Offline Quran index, translations (`en`/`ms`/`id`), bookmarks, global Last Read marker, and worship reading collections. |

---

## 4. Unidirectional Riverpod State Flow

```text
  [LocalPreferencesStore]       [RegionalTimetableService]       [AnnualPrayerCacheDb (SQLite)]
            |                               |                                  |
            +---------------+---------------+----------------------------------+
                            |
                            v
                 [AppSettingsNotifier]  <--- User Settings / LocationService / TimezoneGuardian
                            |
                            v
                [AnnualScheduleNotifier / todayScheduleProvider]
                            |
          +-----------------+-----------------+-------------------+
          |                                   |                   |
          v                                   v                   v
  [Dashboard & Modules UI]      [HomeWidgetSyncService]    [AzanNotificationScheduler]
  (1s clockTickProvider)        (Android + iOS Widget)     (Rolling 6-day exact alarms)
```

### Lifecycle & Edge-Case Guards
1. **Timezone Changes:** On app resume, `TimezoneGuardian` compares `DateTime.now().timeZoneOffset` and `timeZoneName` against the persisted snapshot, re-initializes `tz.local`, updates location offset if automatic, refreshes the SQLite annual cache if needed, and reschedules local notifications.
2. **Compass Interference:** `QiblaCalculator` applies unit-vector `(sin, cos)` circular smoothing to avoid `358° -> 2°` wrap-around jumps and evaluates ambient flux $|\mathbf{B}|$ against `22..68 µT` to warn users of magnetic interference and offer Figure-8 calibration.
3. **Battery Optimization & iOS Limits:** `AzanNotificationScheduler` caps queued notifications to a rolling 6-day batch (`<= 56` items, safely under iOS's 64-notification ceiling) and `NotificationSettingsScreen` surfaces OEM battery-optimization / exact-alarm guidance.
