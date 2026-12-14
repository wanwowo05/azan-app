import 'package:azan_app/core/calculations/musafir_calculator.dart';
import 'package:azan_app/core/calculations/prayer_calculator.dart';
import 'package:azan_app/core/models/app_settings.dart';
import 'package:azan_app/core/models/location_models.dart';
import 'package:azan_app/core/models/prayer_models.dart';
import 'package:azan_app/core/models/travel_models.dart';
import 'package:azan_app/core/storage/local_preferences_store.dart';
import 'package:azan_app/core/theme/app_theme.dart';
import 'package:azan_app/core/theme/design_tokens.dart';
import 'package:azan_app/state/app_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Curated themes and AppThemeEngine', () {
    test('exposes all 5 curated palettes with Parchment & Terracotta default', () {
      expect(AppThemeEngine.presets.length, 5);
      expect(
        AppThemeEngine.presets.map((p) => p.id).toList(),
        [
          'parchment_terracotta',
          'olive_sand',
          'morning_sky_ochre',
          'rosewater_cedar',
          'quiet_ink',
        ],
      );

      expect(
        CuratedPalettes.defaultPalette.paletteId,
        AppPaletteId.parchmentTerracotta,
      );
      expect(const ThemeConfig().presetId, 'parchment_terracotta');
      expect(AppSettings.defaults().theme.presetId, 'parchment_terracotta');
    });

    test('Quiet Ink and all theme swatches avoid pure #000000', () {
      const pureBlack = Color(0xFF000000);
      const quiet = CuratedPalettes.quietInk;

      expect(quiet.isDark, isTrue);
      expect(quiet.bgArgb, 0xFF1A1816);
      expect(quiet.bg, isNot(pureBlack));
      expect(quiet.surface, isNot(pureBlack));
      expect(quiet.header, isNot(pureBlack));
      expect(quiet.hairline, isNot(pureBlack));

      for (final swatch in AppThemeEngine.colorSwatches) {
        expect(swatch & 0x00FFFFFF, isNot(0));
      }
      for (final surface in AppThemeEngine.bodySurfaceSwatches) {
        expect(surface & 0x00FFFFFF, isNot(0));
      }

      final darkTheme = AppThemeEngine.buildThemeData(
        quiet.toThemeConfig().copyWith(
              brightnessMode: ThemeBrightnessMode.oledBlack,
            ),
      );
      final imanColors = darkTheme.extension<ImanThemeColors>()!;
      expect(darkTheme.scaffoldBackgroundColor, isNot(pureBlack));
      expect(imanColors.bodyBackground, isNot(pureBlack));
      expect(imanColors.cardSurface, isNot(pureBlack));
    });
  });

  group('MusafirCalculator', () {
    test('computes Haversine distance and 81 km threshold eligibility', () {
      const klHome = HomeBaseLocation(
        label: 'Kuala Lumpur',
        country: 'Malaysia',
        latitude: 3.1390,
        longitude: 101.6869,
      );
      final ipoh = UserLocation(
        mode: LocationMode.fixedOffline,
        label: 'Ipoh',
        country: 'Malaysia',
        latitude: 4.5975,
        longitude: 101.0901,
        elevation: 22.0,
        utcOffsetHours: 8.0,
        timezoneId: 'Asia/Kuala_Lumpur',
        regionalAuthority: RegionalAuthority.jakim,
        regionalZoneCode: 'PRK02',
        updatedAt: DateTime(2026, 12, 14),
      );
      final petalingJaya = UserLocation(
        mode: LocationMode.fixedOffline,
        label: 'Petaling Jaya',
        country: 'Malaysia',
        latitude: 3.1073,
        longitude: 101.6067,
        elevation: 30.0,
        utcOffsetHours: 8.0,
        timezoneId: 'Asia/Kuala_Lumpur',
        regionalAuthority: RegionalAuthority.jakim,
        regionalZoneCode: 'SGR01',
        updatedAt: DateTime(2026, 12, 14),
      );

      final klToIpohKm = MusafirCalculator.distanceKm(
        homeBase: klHome,
        currentLocation: ipoh,
      );
      final klToPjKm = MusafirCalculator.distanceKm(
        homeBase: klHome,
        currentLocation: petalingJaya,
      );

      expect(MusafirCalculator.defaultThresholdKm, 81.0);
      expect(const TravelSettings().distanceThresholdKm, 81.0);
      expect(klToIpohKm, inInclusiveRange(170.0, 185.0));
      expect(MusafirCalculator.isEligibleForMusafir(klToIpohKm, 81.0), isTrue);

      expect(klToPjKm, lessThan(20.0));
      expect(MusafirCalculator.isEligibleForMusafir(klToPjKm, 81.0), isFalse);

      expect(MusafirCalculator.isEligibleForMusafir(81.0, 81.0), isTrue);
      expect(MusafirCalculator.isEligibleForMusafir(80.99, 81.0), isFalse);
    });

    test('computes Jamak Taqdim and Jamak Takhir windows across the day', () {
      final kl = UserLocation.defaultKualaLumpur();
      final schedule = PrayerCalculator.calculateDay(
        date: DateTime(2026, 12, 14),
        location: kl,
        method: CalculationMethod.jakimOfficial,
        params: const CustomCalculationParams(),
      );
      final tomorrowFajr = PrayerCalculator.calculateDay(
        date: DateTime(2026, 12, 15),
        location: kl,
        method: CalculationMethod.jakimOfficial,
        params: const CustomCalculationParams(),
      ).timeOf(PrayerWindow.fajr)!;

      final fajr = schedule.timeOf(PrayerWindow.fajr)!;
      final dhuhr = schedule.timeOf(PrayerWindow.dhuhr)!;
      final asr = schedule.timeOf(PrayerWindow.asr)!;
      final maghrib = schedule.timeOf(PrayerWindow.maghrib)!;
      final isha = schedule.timeOf(PrayerWindow.isha)!;

      // Between Fajr and Dhuhr -> no active Jamak pair
      expect(
        MusafirCalculator.computeJamakWindow(
          schedule: schedule,
          now: fajr.add(const Duration(hours: 2)),
          tomorrowFajr: tomorrowFajr,
        ),
        isNull,
      );

      // Dhuhr -> Asr: Jamak Taqdim (Dhuhr + Asr)
      final taqdimDhuhr = MusafirCalculator.computeJamakWindow(
        schedule: schedule,
        now: dhuhr.add(const Duration(minutes: 20)),
        tomorrowFajr: tomorrowFajr,
      )!;
      expect(taqdimDhuhr.type, JamakType.taqdim);
      expect(taqdimDhuhr.pair, JamakPair.dhuhrAsr);
      expect(taqdimDhuhr.windowStart, dhuhr);
      expect(taqdimDhuhr.windowEnd, asr);

      // Asr -> Maghrib: Jamak Ta'khir (Dhuhr + Asr)
      final takhirAsr = MusafirCalculator.computeJamakWindow(
        schedule: schedule,
        now: asr.add(const Duration(minutes: 20)),
        tomorrowFajr: tomorrowFajr,
      )!;
      expect(takhirAsr.type, JamakType.takhir);
      expect(takhirAsr.pair, JamakPair.dhuhrAsr);
      expect(takhirAsr.windowStart, asr);
      expect(takhirAsr.windowEnd, maghrib);

      // Maghrib -> Isha: Jamak Taqdim (Maghrib + Isha)
      final taqdimMaghrib = MusafirCalculator.computeJamakWindow(
        schedule: schedule,
        now: maghrib.add(const Duration(minutes: 15)),
        tomorrowFajr: tomorrowFajr,
      )!;
      expect(taqdimMaghrib.type, JamakType.taqdim);
      expect(taqdimMaghrib.pair, JamakPair.maghribIsha);
      expect(taqdimMaghrib.windowStart, maghrib);
      expect(taqdimMaghrib.windowEnd, isha);

      // Isha -> tomorrow Fajr: Jamak Ta'khir (Maghrib + Isha)
      final takhirIsha = MusafirCalculator.computeJamakWindow(
        schedule: schedule,
        now: isha.add(const Duration(minutes: 30)),
        tomorrowFajr: tomorrowFajr,
      )!;
      expect(takhirIsha.type, JamakType.takhir);
      expect(takhirIsha.pair, JamakPair.maghribIsha);
      expect(takhirIsha.windowStart, isha);
      expect(takhirIsha.windowEnd, tomorrowFajr);
    });

    test('returns 2/2/2/3/2 Qasr rakaat reminders', () {
      final reminders = MusafirCalculator.qasrReminders();
      expect(reminders.length, 5);
      expect(
        reminders.map((r) => r.prayer).toList(),
        [
          PrayerWindow.fajr,
          PrayerWindow.dhuhr,
          PrayerWindow.asr,
          PrayerWindow.maghrib,
          PrayerWindow.isha,
        ],
      );
      expect(reminders.map((r) => r.qasrRakaat).toList(), [2, 2, 2, 3, 2]);
      expect(reminders.map((r) => r.originalRakaat).toList(), [2, 4, 4, 3, 4]);
      expect(
        reminders.map((r) => r.isShortened).toList(),
        [false, true, true, false, true],
      );
    });
  });

  group('QuietModeState and NotificationPreferences', () {
    test('QuietModeState.isActiveAt checks boundaries accurately', () {
      const inactive = QuietModeState();
      final now = DateTime(2026, 12, 14, 14, 0);
      expect(inactive.isActiveAt(now), isFalse);

      final until = DateTime(2026, 12, 14, 15, 0);
      final active = QuietModeState(
        until: until,
        vibrateOnly: true,
        label: '1 hour',
      );
      expect(active.isActiveAt(now), isTrue);
      expect(active.isActiveAt(until), isFalse);
      expect(active.isActiveAt(until.add(const Duration(minutes: 1))), isFalse);
    });

    test('enabling and clearing Quiet Mode preserves NotificationPreferences',
        () async {
      SharedPreferences.setMockInitialValues({});
      final store = await LocalPreferencesStore.open();
      final container = ProviderContainer(
        overrides: [
          preferencesStoreProvider.overrideWithValue(store),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(appSettingsProvider.notifier);
      const customNotifs = NotificationPreferences(
        masterEnabled: true,
        muazzinVoice: MuazzinVoice.madinahNabawi,
        subtleTone: SubtleToneId.dewDrop,
        prayerModes: {
          PrayerWindow.fajr: PrayerSoundMode.fullAzan,
          PrayerWindow.dhuhr: PrayerSoundMode.shortAzan,
          PrayerWindow.asr: PrayerSoundMode.subtleTone,
          PrayerWindow.maghrib: PrayerSoundMode.fullAzan,
          PrayerWindow.isha: PrayerSoundMode.vibrateOnly,
        },
        preSolahReminderEnabled: {
          PrayerWindow.fajr: true,
          PrayerWindow.dhuhr: true,
          PrayerWindow.asr: false,
          PrayerWindow.maghrib: true,
          PrayerWindow.isha: false,
        },
        preSolahLeadMinutes: 15,
      );
      await notifier.updateNotifications(customNotifs);

      final until = DateTime.now().add(const Duration(hours: 2));
      await notifier.enableQuietMode(
        until: until,
        vibrateOnly: false,
        label: '2 hours',
      );

      final duringQuiet = container.read(appSettingsProvider);
      expect(duringQuiet.quietMode.isActiveAt(DateTime.now()), isTrue);
      expect(duringQuiet.quietMode.vibrateOnly, isFalse);
      expect(duringQuiet.quietMode.label, '2 hours');
      expect(duringQuiet.notifications.toJson(), customNotifs.toJson());

      final roundTripped = AppSettings.fromJson(duringQuiet.toJson());
      expect(roundTripped.quietMode.until?.toIso8601String(),
          until.toIso8601String());
      expect(roundTripped.notifications.toJson(), customNotifs.toJson());

      await notifier.clearQuietMode();
      final afterQuiet = container.read(appSettingsProvider);
      expect(afterQuiet.quietMode.isActiveAt(DateTime.now()), isFalse);
      expect(afterQuiet.notifications.toJson(), customNotifs.toJson());
    });
  });

  group('OfflineTravelPack serialization', () {
    test('JSON and LocalPreferencesStore round-trip preserves all fields',
        () async {
      final savedAt = DateTime(2026, 12, 14, 10, 30, 0);
      final pack = OfflineTravelPack(
        cityId: 'sg-sin',
        cityName: 'Singapore',
        country: 'Singapore',
        latitude: 1.3521,
        longitude: 103.8198,
        elevation: 15.0,
        utcOffsetHours: 8.0,
        timezoneId: 'Asia/Singapore',
        method: CalculationMethod.muisOfficial,
        authority: RegionalAuthority.muis,
        zoneCode: 'SG01',
        cachedYear: 2026,
        cachedDaysCount: 365,
        savedAt: savedAt,
      );

      final decoded = OfflineTravelPack.fromJson(pack.toJson());
      expect(decoded.cityId, pack.cityId);
      expect(decoded.cityName, pack.cityName);
      expect(decoded.country, pack.country);
      expect(decoded.latitude, pack.latitude);
      expect(decoded.longitude, pack.longitude);
      expect(decoded.elevation, pack.elevation);
      expect(decoded.utcOffsetHours, pack.utcOffsetHours);
      expect(decoded.timezoneId, pack.timezoneId);
      expect(decoded.method, pack.method);
      expect(decoded.authority, pack.authority);
      expect(decoded.zoneCode, pack.zoneCode);
      expect(decoded.cachedYear, pack.cachedYear);
      expect(decoded.cachedDaysCount, pack.cachedDaysCount);
      expect(decoded.savedAt, savedAt);

      final loc = decoded.toUserLocation();
      expect(loc.label, 'Singapore');
      expect(loc.regionalAuthority, RegionalAuthority.muis);
      expect(loc.regionalZoneCode, 'SG01');

      SharedPreferences.setMockInitialValues({});
      final store = await LocalPreferencesStore.open();
      await store.saveTravelPacks([pack]);
      final loaded = store.loadTravelPacks();
      expect(loaded.length, 1);
      expect(loaded.first.cityId, 'sg-sin');
      expect(loaded.first.cachedDaysCount, 365);
    });
  });
}
