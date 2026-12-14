import 'package:azan_app/core/models/app_settings.dart';
import 'package:azan_app/core/theme/design_tokens.dart';
import 'package:material_ui/material_ui.dart';

class ThemePreset {
  final String id;
  final String name;
  final int headerColorArgb;
  final int bodyAccentColorArgb;
  final int bodySurfaceColorArgb;
  final ThemeBrightnessMode brightnessMode;

  const ThemePreset({
    required this.id,
    required this.name,
    required this.headerColorArgb,
    required this.bodyAccentColorArgb,
    required this.bodySurfaceColorArgb,
    required this.brightnessMode,
  });

  factory ThemePreset.fromPalette(CuratedPalette palette) {
    return ThemePreset(
      id: palette.id,
      name: palette.name,
      headerColorArgb: palette.headerArgb,
      bodyAccentColorArgb: palette.accentArgb,
      bodySurfaceColorArgb: palette.bgArgb,
      brightnessMode: palette.brightnessMode,
    );
  }
}

/// Editorial color extension syncing app header/body colors with Home Widgets.
class ImanThemeColors extends ThemeExtension<ImanThemeColors> {
  final Color headerBackground;
  final Color headerForeground;
  final Color headerSecondary;
  final Color bodyBackground;
  final Color cardSurface;
  final Color accent;
  final Color subtleBorder;

  // Warm editorial tokens
  final Color textPrimary;
  final Color textSecondary;
  final Color activeRowTint;
  final bool isDark;
  final String paletteId;

  const ImanThemeColors({
    required this.headerBackground,
    required this.headerForeground,
    required this.headerSecondary,
    required this.bodyBackground,
    required this.cardSurface,
    required this.accent,
    required this.subtleBorder,
    this.textPrimary = const Color(0xFF231F1C),
    this.textSecondary = const Color(0xFF6A6158),
    this.activeRowTint = const Color(0x16B85A3A),
    this.isDark = false,
    this.paletteId = 'parchment_terracotta',
  });

  @override
  ImanThemeColors copyWith({
    Color? headerBackground,
    Color? headerForeground,
    Color? headerSecondary,
    Color? bodyBackground,
    Color? cardSurface,
    Color? accent,
    Color? subtleBorder,
    Color? textPrimary,
    Color? textSecondary,
    Color? activeRowTint,
    bool? isDark,
    String? paletteId,
  }) {
    return ImanThemeColors(
      headerBackground: headerBackground ?? this.headerBackground,
      headerForeground: headerForeground ?? this.headerForeground,
      headerSecondary: headerSecondary ?? this.headerSecondary,
      bodyBackground: bodyBackground ?? this.bodyBackground,
      cardSurface: cardSurface ?? this.cardSurface,
      accent: accent ?? this.accent,
      subtleBorder: subtleBorder ?? this.subtleBorder,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      activeRowTint: activeRowTint ?? this.activeRowTint,
      isDark: isDark ?? this.isDark,
      paletteId: paletteId ?? this.paletteId,
    );
  }

  @override
  ImanThemeColors lerp(ThemeExtension<ImanThemeColors>? other, double t) {
    if (other is! ImanThemeColors) return this;
    return ImanThemeColors(
      headerBackground: Color.lerp(headerBackground, other.headerBackground, t)!,
      headerForeground: Color.lerp(headerForeground, other.headerForeground, t)!,
      headerSecondary: Color.lerp(headerSecondary, other.headerSecondary, t)!,
      bodyBackground: Color.lerp(bodyBackground, other.bodyBackground, t)!,
      cardSurface: Color.lerp(cardSurface, other.cardSurface, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      subtleBorder: Color.lerp(subtleBorder, other.subtleBorder, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      activeRowTint: Color.lerp(activeRowTint, other.activeRowTint, t)!,
      isDark: t < 0.5 ? isDark : other.isDark,
      paletteId: t < 0.5 ? paletteId : other.paletteId,
    );
  }
}

class AppThemeEngine {
  static final List<ThemePreset> presets =
      CuratedPalettes.all.map(ThemePreset.fromPalette).toList(growable: false);

  /// Warm matte accent and header swatches (zero purple/indigo/cyan/#000000).
  static const List<int> colorSwatches = [
    0xFFB85A3A, // Terracotta
    0xFF5A6F55, // Olive Leaf
    0xFFC48628, // Warm Ochre
    0xFF8B4C58, // Cedar Rose
    0xFFD49B54, // Amber Lantern
    0xFF7A5C43, // Warm Umber
    0xFF4C647D, // Slate Dawn
    0xFF6B6356, // Taupe Stone
    0xFF3E4C42, // Deep Moss
    0xFF9E6B43, // Raw Sienna
    0xFFEFE7DA, // Warm Parchment Header
    0xFF211E1B, // Quiet Ink Header
  ];

  /// Warm matte background surface swatches (zero purple/indigo/cyan/#000000).
  static const List<int> bodySurfaceSwatches = [
    0xFFF6F1E7, // Parchment
    0xFFF1EFE7, // Olive Sand
    0xFFF5F6F8, // Morning Sky
    0xFFF6EFEF, // Rosewater
    0xFFFCF9F3, // Warm Vellum
    0xFF23201D, // Charcoal Vellum
    0xFF1A1816, // Quiet Ink
  ];

  static ThemeData buildThemeData(
    ThemeConfig config, {
    Brightness platformBrightness = Brightness.light,
  }) {
    final bool isDark;
    switch (config.brightnessMode) {
      case ThemeBrightnessMode.system:
        isDark = platformBrightness == Brightness.dark;
        break;
      case ThemeBrightnessMode.light:
        isDark = false;
        break;
      case ThemeBrightnessMode.dark:
      case ThemeBrightnessMode.oledBlack:
        isDark = true;
        break;
    }

    final matched = CuratedPalettes.tryById(config.presetId);
    final bool useExactPalette = matched != null && matched.isDark == isDark;

    final Color bodyBg;
    final Color cardSurf;
    final Color textPrimary;
    final Color textSecondary;
    final Color border;
    final Color headerBg;
    final Color accent = Color(config.bodyAccentColorArgb);

    if (isDark) {
      final night = matched != null && matched.isDark
          ? matched
          : CuratedPalettes.quietInk;
      final candidate = Color(config.bodySurfaceColorArgb);
      final hasNonBlackSurface = (config.bodySurfaceColorArgb & 0x00FFFFFF) != 0;
      final isCustomDark = hasNonBlackSurface &&
          candidate.computeLuminance() < 0.25 &&
          config.bodySurfaceColorArgb != CuratedPalettes.defaultPalette.bgArgb;

      bodyBg = useExactPalette
          ? Color(
              hasNonBlackSurface && candidate.computeLuminance() < 0.25
                  ? config.bodySurfaceColorArgb
                  : night.bgArgb,
            )
          : (isCustomDark ? candidate : night.bg);
      cardSurf = night.surface;
      textPrimary = night.ink;
      textSecondary = night.secondaryInk;
      border = night.hairline;
      headerBg = (config.headerColorArgb & 0x00FFFFFF) != 0 &&
              Color(config.headerColorArgb).computeLuminance() < 0.35
          ? Color(config.headerColorArgb)
          : night.header;
    } else {
      final lightPalette = matched != null && !matched.isDark
          ? matched
          : CuratedPalettes.parchmentTerracotta;
      final candidate = Color(config.bodySurfaceColorArgb);
      bodyBg = candidate.computeLuminance() > 0.4
          ? candidate
          : lightPalette.bg;
      cardSurf = lightPalette.surface;
      textPrimary = lightPalette.ink;
      textSecondary = lightPalette.secondaryInk;
      border = lightPalette.hairline;
      headerBg = Color(config.headerColorArgb);
    }

    final headerLum = headerBg.computeLuminance();
    final Color headerFg = headerLum > 0.45
        ? (isDark ? CuratedPalettes.parchmentTerracotta.ink : textPrimary)
        : CuratedPalettes.quietInk.ink;
    final Color headerSec = useExactPalette && headerLum > 0.45 && !isDark
        ? matched.secondaryInk
        : headerFg.withAlpha(196);

    final activeRowTint = accent.withAlpha(22);

    final imanColors = ImanThemeColors(
      headerBackground: headerBg,
      headerForeground: headerFg,
      headerSecondary: headerSec,
      bodyBackground: bodyBg,
      cardSurface: cardSurf,
      accent: accent,
      subtleBorder: border,
      textPrimary: textPrimary,
      textSecondary: textSecondary,
      activeRowTint: activeRowTint,
      isDark: isDark,
      paletteId: matched?.id ?? config.presetId,
    );

    final colorScheme = ColorScheme.fromSeed(
      seedColor: accent,
      brightness: isDark ? Brightness.dark : Brightness.light,
      surface: cardSurf,
    ).copyWith(
      primary: accent,
      surface: cardSurf,
      onSurface: textPrimary,
      outline: border,
      outlineVariant: border,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: isDark ? Brightness.dark : Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: bodyBg,
      dividerColor: border,
      dividerTheme: DividerThemeData(
        color: border,
        thickness: AppSpacing.hairlineWidth,
        space: AppSpacing.hairlineWidth,
      ),
      cardTheme: CardThemeData(
        color: cardSurf,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadii.lgAll,
          side: BorderSide(
            color: border,
            width: AppSpacing.hairlineWidth,
          ),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: bodyBg,
        foregroundColor: textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: cardSurf,
        surfaceTintColor: Colors.transparent,
        indicatorColor: activeRowTint,
        elevation: 0,
      ),
      extensions: [imanColors],
    );
  }

  /// Formats an ARGB 32-bit int as `#AARRGGBB` without using SDK-versioned getters.
  static String argbToHex(int argb, {double opacityFactor = 1.0}) {
    final origA = (argb >> 24) & 0xFF;
    final r = (argb >> 16) & 0xFF;
    final g = (argb >> 8) & 0xFF;
    final b = argb & 0xFF;
    final scaledA =
        (origA * opacityFactor.clamp(0.0, 1.0)).round().clamp(0, 255);
    String hex2(int v) => v.toRadixString(16).padLeft(2, '0').toUpperCase();
    return '#${hex2(scaledA)}${hex2(r)}${hex2(g)}${hex2(b)}';
  }
}

extension ImanThemeBuildContextExt on BuildContext {
  ImanThemeColors get imanColors =>
      Theme.of(this).extension<ImanThemeColors>() ??
      const ImanThemeColors(
        headerBackground: Color(0xFFEFE7DA),
        headerForeground: Color(0xFF231F1C),
        headerSecondary: Color(0xFF6A6158),
        bodyBackground: Color(0xFFF6F1E7),
        cardSurface: Color(0xFFFCF9F3),
        accent: Color(0xFFB85A3A),
        subtleBorder: Color(0xFFE2D9C9),
        textPrimary: Color(0xFF231F1C),
        textSecondary: Color(0xFF6A6158),
        activeRowTint: Color(0x16B85A3A),
        isDark: false,
        paletteId: 'parchment_terracotta',
      );
}
