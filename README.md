# Azan Minimal — Privacy-First Offline Islamic Prayer App

A minimalist, zero-clutter, privacy-first Islamic prayer times (Azan) and daily worship mobile application built with Flutter, inspired by **iman Pro**.

## Key Capabilities
- **Zero Clutter & Privacy-First:** No ads, no social feeds, no telemetry. All preferences, location coordinates, Quran bookmarks, Tasbih counters, and annual schedules reside strictly on-device.
- **Offline-First Engine:** Precomputes and caches 365/366-day prayer timetables into a local SQLite database (`sqflite`) so schedules, alerts, and Home Screen widgets continue working offline.
- **Official Regional & Global Methods:**
  - Regional authorities: **JAKIM** (Malaysia), **MUIS** (Singapore), **KHEU** (Brunei), **KEMENAG** (Indonesia), and **FIANZ** (New Zealand).
  - Global methods: **MWL**, **Umm al-Qura**, **Egyptian**, **Karachi**, **Moonsighting Committee**, **Dubai**, **Kuwait**, **Qatar**, and **Custom** twilight angles & per-prayer minute offsets.
  - Displays the 5 obligatory prayers plus configurable **Suhoor**, **Imsak**, **Shuruq**, **Ishraq**, **Duha**, and **Qiyam**.
- **Deep Customization & Home Widget Sync:** Customize Header, Body Accent, and Body Surface colors (including OLED Black), reorder or hide Dashboard cards, and automatically sync colors + transparent glass opacity to Android (`AzanHomeWidgetProvider`) and iOS (`AzanWidget`) Home Screen widgets.
- **Offline Local Notifications & Audio:** Rolling 6-day offline exact-alarm queue (`<= 56` notifications to respect iOS limits), Pre-Solah early reminders, Sunnah alerts, subtle chimes, short takbir clips, and foreground full Azan modal playback.
- **Daily Worship Suite:**
  - **Digital Al-Quran** (114-surah offline index, Arabic font slider, English/Malay/Indonesian translations, per-ayah bookmarks, pinned surahs, and global Last Read marker).
  - **Qibla Compass** (magnetometer + accelerometer tilt compensation, circular unit-vector smoothing, magnetic interference alerts, and Figure-8 calibration).
  - **Tasbih & Readings** (haptic Tasbih counter, *Al-Mathurat*, *Manzil*, *Hisnul Muslim*, *After-Solah Remembrance*, and *Daily Dzikr*).
  - **Hijri Calendar & Tools** (`+/-` moon-sighting offset, Sunnah/prohibited fasting indicators, Hijri age calculator, one-tap Google Maps handoff for Masjids & Halal eateries, dimmable OLED Night Mode clock, and opt-in anonymous Open-Meteo weather).

---

## Quick Start

```bash
flutter pub get
flutter test
flutter run
```

## Optional Full Studio Muazzin MP3s
See [assets/audio/README_AUDIO.md](assets/audio/README_AUDIO.md) for placing optional full-length Muazzin MP3 files (`makkah_full.mp3`, `madinah_full.mp3`, `alafasy_full.mp3`, `nusantara_full.mp3`) into the app's local `azan_voices/` documents directory.

## Architecture
See [ARCHITECTURE.md](ARCHITECTURE.md) for the complete module map, domain models, and unidirectional Riverpod state flow.
