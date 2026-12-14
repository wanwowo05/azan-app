import 'package:azan_app/core/models/location_models.dart';
import 'package:azan_app/core/models/prayer_models.dart';
import 'package:azan_app/core/models/travel_models.dart';

/// Modular cards shown on the minimalist Dashboard, user-reorderable & hideable.
enum DashboardCardId {
  prayerTimetable,
  sunnahWindows,
  dailyDzikr,
  quranLastRead,
  hijriFasting,
  quickActions;

  String get title {
    switch (this) {
      case DashboardCardId.prayerTimetable:
        return 'Prayer Timetable';
      case DashboardCardId.sunnahWindows:
        return 'Sunnah & Fasting Windows';
      case DashboardCardId.dailyDzikr:
        return 'Daily Dzikr';
      case DashboardCardId.quranLastRead:
        return 'Al-Quran Progress';
      case DashboardCardId.hijriFasting:
        return 'Hijri & Fasting Today';
      case DashboardCardId.quickActions:
        return 'Qibla, Tasbih & Finders';
    }
  }

  static DashboardCardId? tryParse(String? raw) {
    if (raw == null) return null;
    for (final value in DashboardCardId.values) {
      if (value.name == raw) return value;
    }
    return null;
  }
}

/// Alert behavior per obligatory prayer.
enum PrayerSoundMode {
  silent,
  vibrateOnly,
  subtleTone,
  shortAzan,
  fullAzan;

  String get displayName {
    switch (this) {
      case PrayerSoundMode.silent:
        return 'Silent';
      case PrayerSoundMode.vibrateOnly:
        return 'Vibrate Only';
      case PrayerSoundMode.subtleTone:
        return 'Subtle Chime';
      case PrayerSoundMode.shortAzan:
        return 'Short Azan';
      case PrayerSoundMode.fullAzan:
        return 'Full Azan';
    }
  }

  PrayerSoundMode get nextMode {
    final idx = PrayerSoundMode.values.indexOf(this);
    return PrayerSoundMode.values[(idx + 1) % PrayerSoundMode.values.length];
  }

  static PrayerSoundMode fromName(String? raw) {
    for (final value in PrayerSoundMode.values) {
      if (value.name == raw) return value;
    }
    return PrayerSoundMode.shortAzan;
  }
}

/// Selectable Muazzin voice profiles.
enum MuazzinVoice {
  makkahHaram,
  madinahNabawi,
  misharyAlQuds,
  nusantaraMasjidNegara;

  String get displayName {
    switch (this) {
      case MuazzinVoice.makkahHaram:
        return 'Makkah Al-Mukarramah';
      case MuazzinVoice.madinahNabawi:
        return 'Masjid An-Nabawi, Madinah';
      case MuazzinVoice.misharyAlQuds:
        return 'Al-Quds / Mishary Style';
      case MuazzinVoice.nusantaraMasjidNegara:
        return 'Nusantara (Masjid Negara)';
    }
  }

  String get mp3Filename {
    switch (this) {
      case MuazzinVoice.makkahHaram:
        return 'makkah_full.mp3';
      case MuazzinVoice.madinahNabawi:
        return 'madinah_full.mp3';
      case MuazzinVoice.misharyAlQuds:
        return 'alafasy_full.mp3';
      case MuazzinVoice.nusantaraMasjidNegara:
        return 'nusantara_full.mp3';
    }
  }

  static MuazzinVoice fromName(String? raw) {
    for (final value in MuazzinVoice.values) {
      if (value.name == raw) return value;
    }
    return MuazzinVoice.makkahHaram;
  }
}

/// Bundled gentle notification chime options.
enum SubtleToneId {
  woodChime,
  dewDrop;

  String get displayName =>
      this == SubtleToneId.woodChime ? 'Warm Wood Chime' : 'Soft Dew Drop';

  String get assetPath => this == SubtleToneId.woodChime
      ? 'audio/subtle_wood_chime.wav'
      : 'audio/subtle_dew_drop.wav';

  static SubtleToneId fromName(String? raw) =>
      raw == SubtleToneId.dewDrop.name
          ? SubtleToneId.dewDrop
          : SubtleToneId.woodChime;
}

/// Brightness preference supporting true-black OLED night efficiency.
enum ThemeBrightnessMode {
  system,
  light,
  dark,
  oledBlack;

  String get displayName {
    switch (this) {
      case ThemeBrightnessMode.system:
        return 'Follow System';
      case ThemeBrightnessMode.light:
        return 'Minimal Light';
      case ThemeBrightnessMode.dark:
        return 'Calm Dark';
      case ThemeBrightnessMode.oledBlack:
        return 'True OLED Black';
    }
  }

  static ThemeBrightnessMode fromName(String? raw) {
    for (final value in ThemeBrightnessMode.values) {
      if (value.name == raw) return value;
    }
    return ThemeBrightnessMode.light;
  }
}

/// Theme configuration synced automatically to Home Screen widgets.
class ThemeConfig {
  final String presetId;
  final int headerColorArgb;
  final int bodyAccentColorArgb;
  final int bodySurfaceColorArgb;
  final ThemeBrightnessMode brightnessMode;
  final bool widgetTransparent;
  final double widgetOpacity; // 0.0 (fully clear) .. 1.0 (opaque)

  const ThemeConfig({
    this.presetId = 'parchment_terracotta',
    this.headerColorArgb = 0xFFEFE7DA,
    this.bodyAccentColorArgb = 0xFFB85A3A,
    this.bodySurfaceColorArgb = 0xFFF6F1E7,
    this.brightnessMode = ThemeBrightnessMode.light,
    this.widgetTransparent = false,
    this.widgetOpacity = 0.78,
  });

  ThemeConfig copyWith({
    String? presetId,
    int? headerColorArgb,
    int? bodyAccentColorArgb,
    int? bodySurfaceColorArgb,
    ThemeBrightnessMode? brightnessMode,
    bool? widgetTransparent,
    double? widgetOpacity,
  }) {
    return ThemeConfig(
      presetId: presetId ?? this.presetId,
      headerColorArgb: headerColorArgb ?? this.headerColorArgb,
      bodyAccentColorArgb: bodyAccentColorArgb ?? this.bodyAccentColorArgb,
      bodySurfaceColorArgb: bodySurfaceColorArgb ?? this.bodySurfaceColorArgb,
      brightnessMode: brightnessMode ?? this.brightnessMode,
      widgetTransparent: widgetTransparent ?? this.widgetTransparent,
      widgetOpacity: widgetOpacity ?? this.widgetOpacity,
    );
  }

  Map<String, dynamic> toJson() => {
        'presetId': presetId,
        'headerColorArgb': headerColorArgb,
        'bodyAccentColorArgb': bodyAccentColorArgb,
        'bodySurfaceColorArgb': bodySurfaceColorArgb,
        'brightnessMode': brightnessMode.name,
        'widgetTransparent': widgetTransparent,
        'widgetOpacity': widgetOpacity,
      };

  factory ThemeConfig.fromJson(Map<String, dynamic> json) {
    return ThemeConfig(
      presetId: json['presetId']?.toString() ?? 'parchment_terracotta',
      headerColorArgb:
          (json['headerColorArgb'] as num?)?.toInt() ?? 0xFFEFE7DA,
      bodyAccentColorArgb:
          (json['bodyAccentColorArgb'] as num?)?.toInt() ?? 0xFFB85A3A,
      bodySurfaceColorArgb:
          (json['bodySurfaceColorArgb'] as num?)?.toInt() ?? 0xFFF6F1E7,
      brightnessMode:
          ThemeBrightnessMode.fromName(json['brightnessMode']?.toString()),
      widgetTransparent: json['widgetTransparent'] as bool? ?? false,
      widgetOpacity:
          ((json['widgetOpacity'] as num?)?.toDouble() ?? 0.78).clamp(0.0, 1.0),
    );
  }
}

/// Offline notification & Azan audio preferences.
class NotificationPreferences {
  final bool masterEnabled;
  final MuazzinVoice muazzinVoice;
  final SubtleToneId subtleTone;
  final Map<PrayerWindow, PrayerSoundMode> prayerModes;
  final Map<PrayerWindow, bool> preSolahReminderEnabled;
  final int preSolahLeadMinutes;
  final bool suhoorAlertEnabled;
  final bool imsakAlertEnabled;
  final bool sunriseAlertEnabled;
  final bool duhaAlertEnabled;
  final bool qiyamAlertEnabled;
  final bool playFullAzanInForeground;

  const NotificationPreferences({
    this.masterEnabled = true,
    this.muazzinVoice = MuazzinVoice.makkahHaram,
    this.subtleTone = SubtleToneId.woodChime,
    this.prayerModes = const {
      PrayerWindow.fajr: PrayerSoundMode.shortAzan,
      PrayerWindow.dhuhr: PrayerSoundMode.shortAzan,
      PrayerWindow.asr: PrayerSoundMode.subtleTone,
      PrayerWindow.maghrib: PrayerSoundMode.shortAzan,
      PrayerWindow.isha: PrayerSoundMode.subtleTone,
    },
    this.preSolahReminderEnabled = const {
      PrayerWindow.fajr: true,
      PrayerWindow.dhuhr: false,
      PrayerWindow.asr: false,
      PrayerWindow.maghrib: true,
      PrayerWindow.isha: false,
    },
    this.preSolahLeadMinutes = 10,
    this.suhoorAlertEnabled = false,
    this.imsakAlertEnabled = true,
    this.sunriseAlertEnabled = false,
    this.duhaAlertEnabled = false,
    this.qiyamAlertEnabled = false,
    this.playFullAzanInForeground = true,
  });

  PrayerSoundMode modeFor(PrayerWindow window) =>
      prayerModes[window] ?? PrayerSoundMode.shortAzan;

  bool isPreSolahEnabled(PrayerWindow window) =>
      preSolahReminderEnabled[window] ?? false;

  NotificationPreferences copyWith({
    bool? masterEnabled,
    MuazzinVoice? muazzinVoice,
    SubtleToneId? subtleTone,
    Map<PrayerWindow, PrayerSoundMode>? prayerModes,
    Map<PrayerWindow, bool>? preSolahReminderEnabled,
    int? preSolahLeadMinutes,
    bool? suhoorAlertEnabled,
    bool? imsakAlertEnabled,
    bool? sunriseAlertEnabled,
    bool? duhaAlertEnabled,
    bool? qiyamAlertEnabled,
    bool? playFullAzanInForeground,
  }) {
    return NotificationPreferences(
      masterEnabled: masterEnabled ?? this.masterEnabled,
      muazzinVoice: muazzinVoice ?? this.muazzinVoice,
      subtleTone: subtleTone ?? this.subtleTone,
      prayerModes: prayerModes ?? this.prayerModes,
      preSolahReminderEnabled:
          preSolahReminderEnabled ?? this.preSolahReminderEnabled,
      preSolahLeadMinutes: preSolahLeadMinutes ?? this.preSolahLeadMinutes,
      suhoorAlertEnabled: suhoorAlertEnabled ?? this.suhoorAlertEnabled,
      imsakAlertEnabled: imsakAlertEnabled ?? this.imsakAlertEnabled,
      sunriseAlertEnabled: sunriseAlertEnabled ?? this.sunriseAlertEnabled,
      duhaAlertEnabled: duhaAlertEnabled ?? this.duhaAlertEnabled,
      qiyamAlertEnabled: qiyamAlertEnabled ?? this.qiyamAlertEnabled,
      playFullAzanInForeground:
          playFullAzanInForeground ?? this.playFullAzanInForeground,
    );
  }

  Map<String, dynamic> toJson() => {
        'masterEnabled': masterEnabled,
        'muazzinVoice': muazzinVoice.name,
        'subtleTone': subtleTone.name,
        'prayerModes': {
          for (final entry in prayerModes.entries)
            entry.key.name: entry.value.name,
        },
        'preSolahReminderEnabled': {
          for (final entry in preSolahReminderEnabled.entries)
            entry.key.name: entry.value,
        },
        'preSolahLeadMinutes': preSolahLeadMinutes,
        'suhoorAlertEnabled': suhoorAlertEnabled,
        'imsakAlertEnabled': imsakAlertEnabled,
        'sunriseAlertEnabled': sunriseAlertEnabled,
        'duhaAlertEnabled': duhaAlertEnabled,
        'qiyamAlertEnabled': qiyamAlertEnabled,
        'playFullAzanInForeground': playFullAzanInForeground,
      };

  factory NotificationPreferences.fromJson(Map<String, dynamic> json) {
    final rawModes = json['prayerModes'];
    final modes = <PrayerWindow, PrayerSoundMode>{
      PrayerWindow.fajr: PrayerSoundMode.shortAzan,
      PrayerWindow.dhuhr: PrayerSoundMode.shortAzan,
      PrayerWindow.asr: PrayerSoundMode.subtleTone,
      PrayerWindow.maghrib: PrayerSoundMode.shortAzan,
      PrayerWindow.isha: PrayerSoundMode.subtleTone,
    };
    if (rawModes is Map) {
      for (final entry in rawModes.entries) {
        final w = PrayerWindow.tryParse(entry.key.toString());
        if (w != null) {
          modes[w] = PrayerSoundMode.fromName(entry.value?.toString());
        }
      }
    }

    final rawPre = json['preSolahReminderEnabled'];
    final pre = <PrayerWindow, bool>{
      PrayerWindow.fajr: true,
      PrayerWindow.dhuhr: false,
      PrayerWindow.asr: false,
      PrayerWindow.maghrib: true,
      PrayerWindow.isha: false,
    };
    if (rawPre is Map) {
      for (final entry in rawPre.entries) {
        final w = PrayerWindow.tryParse(entry.key.toString());
        if (w != null && entry.value is bool) {
          pre[w] = entry.value as bool;
        }
      }
    }

    return NotificationPreferences(
      masterEnabled: json['masterEnabled'] as bool? ?? true,
      muazzinVoice: MuazzinVoice.fromName(json['muazzinVoice']?.toString()),
      subtleTone: SubtleToneId.fromName(json['subtleTone']?.toString()),
      prayerModes: modes,
      preSolahReminderEnabled: pre,
      preSolahLeadMinutes: (json['preSolahLeadMinutes'] as num?)?.toInt() ?? 10,
      suhoorAlertEnabled: json['suhoorAlertEnabled'] as bool? ?? false,
      imsakAlertEnabled: json['imsakAlertEnabled'] as bool? ?? true,
      sunriseAlertEnabled: json['sunriseAlertEnabled'] as bool? ?? false,
      duhaAlertEnabled: json['duhaAlertEnabled'] as bool? ?? false,
      qiyamAlertEnabled: json['qiyamAlertEnabled'] as bool? ?? false,
      playFullAzanInForeground:
          json['playFullAzanInForeground'] as bool? ?? true,
    );
  }
}

/// Top-level persisted user settings stored strictly on-device.
class AppSettings {
  final ThemeConfig theme;
  final UserLocation location;
  final CalculationMethod calculationMethod;
  final RegionalAuthority regionalAuthority;
  final CustomCalculationParams customParams;
  final Set<PrayerWindow> visibleSunnahWindows;
  final List<DashboardCardId> dashboardCardOrder;
  final Set<DashboardCardId> hiddenDashboardCards;
  final NotificationPreferences notifications;
  final int hijriOffsetDays;
  final bool use24HourFormat;
  final double quranArabicFontSize;
  final String quranTranslationLang; // 'en' | 'ms' | 'id'
  final bool weatherEnabled;
  final TravelSettings travel;
  final QuietModeState quietMode;

  const AppSettings({
    required this.theme,
    required this.location,
    required this.calculationMethod,
    required this.regionalAuthority,
    required this.customParams,
    required this.visibleSunnahWindows,
    required this.dashboardCardOrder,
    required this.hiddenDashboardCards,
    required this.notifications,
    required this.hijriOffsetDays,
    required this.use24HourFormat,
    required this.quranArabicFontSize,
    required this.quranTranslationLang,
    required this.weatherEnabled,
    this.travel = const TravelSettings(),
    this.quietMode = const QuietModeState(),
  });

  factory AppSettings.defaults() {
    return AppSettings(
      theme: const ThemeConfig(),
      location: UserLocation.defaultKualaLumpur(),
      calculationMethod: CalculationMethod.jakimOfficial,
      regionalAuthority: RegionalAuthority.jakim,
      customParams: const CustomCalculationParams(
        fajrAngle: 20.0,
        ishaAngle: 18.0,
      ),
      visibleSunnahWindows: const {
        PrayerWindow.imsak,
        PrayerWindow.sunrise,
        PrayerWindow.duha,
        PrayerWindow.qiyam,
      },
      dashboardCardOrder: const [
        DashboardCardId.prayerTimetable,
        DashboardCardId.sunnahWindows,
        DashboardCardId.dailyDzikr,
        DashboardCardId.hijriFasting,
        DashboardCardId.quranLastRead,
        DashboardCardId.quickActions,
      ],
      hiddenDashboardCards: const {},
      notifications: const NotificationPreferences(),
      hijriOffsetDays: 0,
      use24HourFormat: true,
      quranArabicFontSize: 28.0,
      quranTranslationLang: 'en',
      weatherEnabled: false, // Privacy-first: disabled until explicitly opted in
      travel: const TravelSettings(),
      quietMode: const QuietModeState(),
    );
  }

  /// Stable scope identifier used to verify/query annual SQLite prayer cache.
  String get scheduleCacheScope {
    final paramSig = '${calculationMethod.name}_'
        '${regionalAuthority.name}_'
        '${customParams.fajrAngle.toStringAsFixed(1)}_'
        '${customParams.ishaAngle.toStringAsFixed(1)}_'
        '${customParams.madhab.name}_'
        '${customParams.highLatitudeRule.name}_'
        '${customParams.suhoorLeadMinutes}_'
        '${customParams.imsakLeadMinutes}_'
        '${customParams.ishraqLagMinutes}_'
        '${customParams.duhaLagMinutes}_'
        '${customParams.manualOffsetsMinutes.entries.map((e) => '${e.key.name}:${e.value}').join(",")}';
    return '${location.cacheKey}__$paramSig';
  }

  AppSettings copyWith({
    ThemeConfig? theme,
    UserLocation? location,
    CalculationMethod? calculationMethod,
    RegionalAuthority? regionalAuthority,
    CustomCalculationParams? customParams,
    Set<PrayerWindow>? visibleSunnahWindows,
    List<DashboardCardId>? dashboardCardOrder,
    Set<DashboardCardId>? hiddenDashboardCards,
    NotificationPreferences? notifications,
    int? hijriOffsetDays,
    bool? use24HourFormat,
    double? quranArabicFontSize,
    String? quranTranslationLang,
    bool? weatherEnabled,
    TravelSettings? travel,
    QuietModeState? quietMode,
  }) {
    return AppSettings(
      theme: theme ?? this.theme,
      location: location ?? this.location,
      calculationMethod: calculationMethod ?? this.calculationMethod,
      regionalAuthority: regionalAuthority ?? this.regionalAuthority,
      customParams: customParams ?? this.customParams,
      visibleSunnahWindows: visibleSunnahWindows ?? this.visibleSunnahWindows,
      dashboardCardOrder: dashboardCardOrder ?? this.dashboardCardOrder,
      hiddenDashboardCards: hiddenDashboardCards ?? this.hiddenDashboardCards,
      notifications: notifications ?? this.notifications,
      hijriOffsetDays: hijriOffsetDays ?? this.hijriOffsetDays,
      use24HourFormat: use24HourFormat ?? this.use24HourFormat,
      quranArabicFontSize: quranArabicFontSize ?? this.quranArabicFontSize,
      quranTranslationLang: quranTranslationLang ?? this.quranTranslationLang,
      weatherEnabled: weatherEnabled ?? this.weatherEnabled,
      travel: travel ?? this.travel,
      quietMode: quietMode ?? this.quietMode,
    );
  }

  Map<String, dynamic> toJson() => {
        'theme': theme.toJson(),
        'location': location.toJson(),
        'calculationMethod': calculationMethod.name,
        'regionalAuthority': regionalAuthority.name,
        'customParams': customParams.toJson(),
        'visibleSunnahWindows':
            visibleSunnahWindows.map((w) => w.name).toList(),
        'dashboardCardOrder': dashboardCardOrder.map((c) => c.name).toList(),
        'hiddenDashboardCards':
            hiddenDashboardCards.map((c) => c.name).toList(),
        'notifications': notifications.toJson(),
        'hijriOffsetDays': hijriOffsetDays,
        'use24HourFormat': use24HourFormat,
        'quranArabicFontSize': quranArabicFontSize,
        'quranTranslationLang': quranTranslationLang,
        'weatherEnabled': weatherEnabled,
        'travel': travel.toJson(),
        'quietMode': quietMode.toJson(),
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final defaults = AppSettings.defaults();

    final parsedSunnah = <PrayerWindow>{};
    final rawSunnah = json['visibleSunnahWindows'];
    if (rawSunnah is List) {
      for (final item in rawSunnah) {
        final w = PrayerWindow.tryParse(item?.toString());
        if (w != null) parsedSunnah.add(w);
      }
    } else {
      parsedSunnah.addAll(defaults.visibleSunnahWindows);
    }

    final parsedOrder = <DashboardCardId>[];
    final rawOrder = json['dashboardCardOrder'];
    if (rawOrder is List) {
      for (final item in rawOrder) {
        final id = DashboardCardId.tryParse(item?.toString());
        if (id != null && !parsedOrder.contains(id)) parsedOrder.add(id);
      }
    }
    for (final id in DashboardCardId.values) {
      if (!parsedOrder.contains(id)) parsedOrder.add(id);
    }

    final parsedHidden = <DashboardCardId>{};
    final rawHidden = json['hiddenDashboardCards'];
    if (rawHidden is List) {
      for (final item in rawHidden) {
        final id = DashboardCardId.tryParse(item?.toString());
        if (id != null) parsedHidden.add(id);
      }
    }

    return AppSettings(
      theme: json['theme'] is Map<String, dynamic>
          ? ThemeConfig.fromJson(json['theme'] as Map<String, dynamic>)
          : defaults.theme,
      location: json['location'] is Map<String, dynamic>
          ? UserLocation.fromJson(json['location'] as Map<String, dynamic>)
          : defaults.location,
      calculationMethod:
          CalculationMethod.fromName(json['calculationMethod']?.toString()),
      regionalAuthority:
          RegionalAuthority.fromName(json['regionalAuthority']?.toString()),
      customParams: json['customParams'] is Map<String, dynamic>
          ? CustomCalculationParams.fromJson(
              json['customParams'] as Map<String, dynamic>)
          : defaults.customParams,
      visibleSunnahWindows: parsedSunnah,
      dashboardCardOrder: parsedOrder,
      hiddenDashboardCards: parsedHidden,
      notifications: json['notifications'] is Map<String, dynamic>
          ? NotificationPreferences.fromJson(
              json['notifications'] as Map<String, dynamic>)
          : defaults.notifications,
      hijriOffsetDays:
          ((json['hijriOffsetDays'] as num?)?.toInt() ?? 0).clamp(-2, 2),
      use24HourFormat: json['use24HourFormat'] as bool? ?? true,
      quranArabicFontSize:
          ((json['quranArabicFontSize'] as num?)?.toDouble() ?? 28.0)
              .clamp(18.0, 44.0),
      quranTranslationLang: const {'en', 'ms', 'id'}
              .contains(json['quranTranslationLang']?.toString())
          ? json['quranTranslationLang'].toString()
          : 'en',
      weatherEnabled: json['weatherEnabled'] as bool? ?? false,
      travel: json['travel'] is Map<String, dynamic>
          ? TravelSettings.fromJson(json['travel'] as Map<String, dynamic>)
          : const TravelSettings(),
      quietMode: json['quietMode'] is Map<String, dynamic>
          ? QuietModeState.fromJson(json['quietMode'] as Map<String, dynamic>)
          : const QuietModeState(),
    );
  }
}
