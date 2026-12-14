import 'package:azan_app/core/models/app_settings.dart';
import 'package:material_ui/material_ui.dart';

/// Consistent editorial spacing scale (4pt base grid).
abstract final class AppSpacing {
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 24.0;
  static const double xxl = 32.0;
  static const double hairlineWidth = 1.0;
}

/// Consistent subtle corner radii for warm paper cards and controls.
abstract final class AppRadii {
  static const double sm = 6.0;
  static const double md = 10.0;
  static const double lg = 14.0;

  static const BorderRadius smAll = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdAll = BorderRadius.all(Radius.circular(md));
  static const BorderRadius lgAll = BorderRadius.all(Radius.circular(lg));
}

/// Editorial typography helpers pairing Georgia serif headings with tabular figures.
abstract final class AppTypography {
  static const String displayFontFamily = 'Georgia';
  static const List<String> displayFontFallback = ['serif'];
  static const List<FontFeature> _tabular = [FontFeature.tabularFigures()];

  static TextStyle displayHero({Color? color}) {
    return TextStyle(
      fontFamily: displayFontFamily,
      fontFamilyFallback: displayFontFallback,
      fontSize: 32,
      fontWeight: FontWeight.w600,
      height: 1.18,
      letterSpacing: -0.4,
      color: color,
    );
  }

  static TextStyle displayTitle({Color? color}) {
    return TextStyle(
      fontFamily: displayFontFamily,
      fontFamilyFallback: displayFontFallback,
      fontSize: 20,
      fontWeight: FontWeight.w600,
      height: 1.25,
      letterSpacing: -0.2,
      color: color,
    );
  }

  static TextStyle prayerNameStyle({
    Color? color,
    bool isActive = false,
  }) {
    return TextStyle(
      fontFamily: displayFontFamily,
      fontFamilyFallback: displayFontFallback,
      fontSize: 17,
      fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
      height: 1.3,
      color: color,
    );
  }

  static TextStyle countdownStyle({Color? color}) {
    return TextStyle(
      fontSize: 28,
      fontWeight: FontWeight.w600,
      height: 1.15,
      letterSpacing: -0.5,
      fontFeatures: _tabular,
      color: color,
    );
  }

  static TextStyle prayerTimeStyle({
    Color? color,
    bool isActive = false,
  }) {
    return TextStyle(
      fontSize: 16,
      fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
      height: 1.3,
      fontFeatures: _tabular,
      color: color,
    );
  }

  static TextStyle captionStyle({Color? color}) {
    return TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w400,
      height: 1.35,
      fontFeatures: _tabular,
      color: color,
    );
  }

  static TextStyle sectionLabelStyle({Color? color}) {
    return TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w600,
      height: 1.3,
      letterSpacing: 1.1,
      fontFeatures: _tabular,
      color: color,
    );
  }
}

/// Identifiers for the 5 curated warm-editorial color palettes.
enum AppPaletteId {
  parchmentTerracotta('parchment_terracotta'),
  oliveSand('olive_sand'),
  morningSkyOchre('morning_sky_ochre'),
  rosewaterCedar('rosewater_cedar'),
  quietInk('quiet_ink');

  final String id;
  const AppPaletteId(this.id);

  static AppPaletteId? tryFromId(String? raw) {
    if (raw == null) return null;
    for (final value in AppPaletteId.values) {
      if (value.id == raw) return value;
    }
    return null;
  }

  static AppPaletteId fromId(String? raw) =>
      tryFromId(raw) ?? AppPaletteId.parchmentTerracotta;
}

/// Immutable specification for a curated warm-editorial palette.
class CuratedPalette {
  final AppPaletteId paletteId;
  final String name;
  final String subtitle;
  final bool isDark;
  final int bgArgb;
  final int surfaceArgb;
  final int headerArgb;
  final int inkArgb;
  final int secondaryInkArgb;
  final int accentArgb;
  final int subtleTintArgb;
  final int hairlineArgb;

  const CuratedPalette({
    required this.paletteId,
    required this.name,
    required this.subtitle,
    required this.isDark,
    required this.bgArgb,
    required this.surfaceArgb,
    required this.headerArgb,
    required this.inkArgb,
    required this.secondaryInkArgb,
    required this.accentArgb,
    required this.subtleTintArgb,
    required this.hairlineArgb,
  });

  String get id => paletteId.id;
  Color get bg => Color(bgArgb);
  Color get surface => Color(surfaceArgb);
  Color get header => Color(headerArgb);
  Color get ink => Color(inkArgb);
  Color get secondaryInk => Color(secondaryInkArgb);
  Color get accent => Color(accentArgb);
  Color get subtleTint => Color(subtleTintArgb);
  Color get hairline => Color(hairlineArgb);

  ThemeBrightnessMode get brightnessMode =>
      isDark ? ThemeBrightnessMode.dark : ThemeBrightnessMode.light;

  ThemeConfig toThemeConfig({
    bool widgetTransparent = false,
    double widgetOpacity = 0.78,
  }) {
    return ThemeConfig(
      presetId: id,
      headerColorArgb: headerArgb,
      bodyAccentColorArgb: accentArgb,
      bodySurfaceColorArgb: bgArgb,
      brightnessMode: brightnessMode,
      widgetTransparent: widgetTransparent,
      widgetOpacity: widgetOpacity,
    );
  }
}

/// Registry of the 5 curated warm-editorial palettes (zero purple/indigo/cyan/#000000).
abstract final class CuratedPalettes {
  static const CuratedPalette parchmentTerracotta = CuratedPalette(
    paletteId: AppPaletteId.parchmentTerracotta,
    name: 'Parchment & Terracotta',
    subtitle: 'Warm cream paper with clay terracotta accents',
    isDark: false,
    bgArgb: 0xFFF6F1E7,
    surfaceArgb: 0xFFFCF9F3,
    headerArgb: 0xFFEFE7DA,
    inkArgb: 0xFF231F1C,
    secondaryInkArgb: 0xFF6A6158,
    accentArgb: 0xFFB85A3A,
    subtleTintArgb: 0x16B85A3A,
    hairlineArgb: 0xFFE2D9C9,
  );

  static const CuratedPalette oliveSand = CuratedPalette(
    paletteId: AppPaletteId.oliveSand,
    name: 'Olive & Sand',
    subtitle: 'Sunlit limestone and botanical olive leaf',
    isDark: false,
    bgArgb: 0xFFF1EFE7,
    surfaceArgb: 0xFFFAF8F3,
    headerArgb: 0xFFE6E3D7,
    inkArgb: 0xFF2B251E,
    secondaryInkArgb: 0xFF6B6356,
    accentArgb: 0xFF5A6F55,
    subtleTintArgb: 0x165A6F55,
    hairlineArgb: 0xFFDAD5C6,
  );

  static const CuratedPalette morningSkyOchre = CuratedPalette(
    paletteId: AppPaletteId.morningSkyOchre,
    name: 'Morning Sky & Ochre',
    subtitle: 'Crisp dawn mist with warm golden ochre',
    isDark: false,
    bgArgb: 0xFFF5F6F8,
    surfaceArgb: 0xFFFFFFFF,
    headerArgb: 0xFFEBF0F5,
    inkArgb: 0xFF1E262E,
    secondaryInkArgb: 0xFF4C647D,
    accentArgb: 0xFFC48628,
    subtleTintArgb: 0x16C48628,
    hairlineArgb: 0xFFDCE3EB,
  );

  static const CuratedPalette rosewaterCedar = CuratedPalette(
    paletteId: AppPaletteId.rosewaterCedar,
    name: 'Rosewater & Cedar',
    subtitle: 'Soft petal vellum and carved cedarwood',
    isDark: false,
    bgArgb: 0xFFF6EFEF,
    surfaceArgb: 0xFFFCF8F8,
    headerArgb: 0xFFEDE2E3,
    inkArgb: 0xFF2B2224,
    secondaryInkArgb: 0xFF746367,
    accentArgb: 0xFF8B4C58,
    subtleTintArgb: 0x168B4C58,
    hairlineArgb: 0xFFE1D3D5,
  );

  static const CuratedPalette quietInk = CuratedPalette(
    paletteId: AppPaletteId.quietInk,
    name: 'Quiet Ink (Night)',
    subtitle: 'Warm charcoal vellum with amber lantern ink',
    isDark: true,
    bgArgb: 0xFF1A1816,
    surfaceArgb: 0xFF23201D,
    headerArgb: 0xFF211E1B,
    inkArgb: 0xFFECE5D9,
    secondaryInkArgb: 0xFFA69D8F,
    accentArgb: 0xFFD49B54,
    subtleTintArgb: 0x16D49B54,
    hairlineArgb: 0xFF332E29,
  );

  static const CuratedPalette defaultPalette = parchmentTerracotta;

  static const List<CuratedPalette> all = [
    parchmentTerracotta,
    oliveSand,
    morningSkyOchre,
    rosewaterCedar,
    quietInk,
  ];

  static CuratedPalette? tryById(String? id) {
    final parsed = AppPaletteId.tryFromId(id);
    if (parsed == null) return null;
    for (final p in all) {
      if (p.paletteId == parsed) return p;
    }
    return null;
  }

  static CuratedPalette byId(String? id) => tryById(id) ?? defaultPalette;
}
