import 'package:azan_app/core/calculations/hijri_calculator.dart';
import 'package:azan_app/core/models/app_settings.dart';
import 'package:azan_app/core/models/prayer_models.dart';
import 'package:azan_app/core/theme/app_theme.dart';
import 'package:azan_app/core/theme/design_tokens.dart';
import 'package:flutter/painting.dart';
import 'package:home_widget/home_widget.dart';
import 'package:intl/intl.dart' hide TextDirection;

/// Synchronizes app Header/Body theme colors, transparent widget opacity,
/// and today's prayer schedule to Android & iOS Home Screen Widgets.
class HomeWidgetSyncService {
  static const String iOSAppGroupId = 'group.com.imanminimal.azanapp';
  static const String androidWidgetName = 'AzanHomeWidgetProvider';
  static const String iOSWidgetName = 'AzanWidget';

  static Future<void> sync({
    required AppSettings settings,
    required DailyPrayerSchedule schedule,
    DateTime? nowOverride,
  }) async {
    try {
      await HomeWidget.setAppGroupId(iOSAppGroupId);

      final theme = settings.theme;
      final palette = CuratedPalettes.tryById(theme.presetId);

      final bool isDarkBody =
          theme.brightnessMode == ThemeBrightnessMode.dark ||
              theme.brightnessMode == ThemeBrightnessMode.oledBlack ||
              (palette?.isDark ?? false);

      final int resolvedHeaderArgb;
      final int resolvedBodyArgb;
      final int cardSurfaceArgb;
      final int bodyFgArgb;
      final int secondaryFgArgb;
      final int hairlineArgb;

      if (isDarkBody) {
        final night = palette != null && palette.isDark
            ? palette
            : CuratedPalettes.quietInk;
        final candidateBody = Color(theme.bodySurfaceColorArgb);
        final candidateHeader = Color(theme.headerColorArgb);

        resolvedBodyArgb = (theme.bodySurfaceColorArgb & 0x00FFFFFF) != 0 &&
                candidateBody.computeLuminance() < 0.25
            ? theme.bodySurfaceColorArgb
            : night.bgArgb;
        resolvedHeaderArgb = (theme.headerColorArgb & 0x00FFFFFF) != 0 &&
                candidateHeader.computeLuminance() < 0.35
            ? theme.headerColorArgb
            : night.headerArgb;
        cardSurfaceArgb = night.surfaceArgb;
        bodyFgArgb = night.inkArgb;
        secondaryFgArgb = night.secondaryInkArgb;
        hairlineArgb = night.hairlineArgb;
      } else {
        final light = palette != null && !palette.isDark
            ? palette
            : CuratedPalettes.parchmentTerracotta;
        resolvedHeaderArgb = theme.headerColorArgb;
        resolvedBodyArgb = Color(theme.bodySurfaceColorArgb).computeLuminance() > 0.4
            ? theme.bodySurfaceColorArgb
            : light.bgArgb;
        cardSurfaceArgb = light.surfaceArgb;
        bodyFgArgb = light.inkArgb;
        secondaryFgArgb = light.secondaryInkArgb;
        hairlineArgb = light.hairlineArgb;
      }

      final headerBg = Color(resolvedHeaderArgb);
      final headerFgArgb = headerBg.computeLuminance() > 0.45
          ? (isDarkBody
              ? CuratedPalettes.parchmentTerracotta.inkArgb
              : bodyFgArgb)
          : CuratedPalettes.quietInk.inkArgb;

      final opacity = theme.widgetTransparent ? theme.widgetOpacity : 1.0;

      final now = nowOverride ?? DateTime.now();
      final nextWindow = schedule.nextPrayer(now) ?? PrayerWindow.fajr;
      final nextDt = schedule.timeOf(nextWindow);
      final fmt = DateFormat(settings.use24HourFormat ? 'HH:mm' : 'h:mm a');
      final hijri = HijriCalculator.fromGregorian(
        now,
        offsetDays: settings.hijriOffsetDays,
      );

      final entries = <String, dynamic>{
        'palette_id': palette?.id ?? theme.presetId,
        'header_color_hex': AppThemeEngine.argbToHex(resolvedHeaderArgb),
        'body_color_hex': AppThemeEngine.argbToHex(resolvedBodyArgb),
        'card_surface_hex': AppThemeEngine.argbToHex(cardSurfaceArgb),
        'effective_header_argb_hex': AppThemeEngine.argbToHex(
          resolvedHeaderArgb,
          opacityFactor: opacity,
        ),
        'effective_body_argb_hex': AppThemeEngine.argbToHex(
          resolvedBodyArgb,
          opacityFactor: opacity,
        ),
        'header_fg_hex': AppThemeEngine.argbToHex(headerFgArgb),
        'body_fg_hex': AppThemeEngine.argbToHex(bodyFgArgb),
        'secondary_fg_hex': AppThemeEngine.argbToHex(secondaryFgArgb),
        'hairline_hex': AppThemeEngine.argbToHex(hairlineArgb),
        'accent_color_hex': AppThemeEngine.argbToHex(theme.bodyAccentColorArgb),
        'is_transparent': theme.widgetTransparent,
        'widget_opacity': theme.widgetOpacity,
        'location_label': settings.location.label,
        'hijri_date': hijri.formatLong(),
        'next_prayer_name': nextWindow.displayName,
        'next_prayer_time': nextDt != null ? fmt.format(nextDt) : '--:--',
        'fajr_time': _fmtOrDash(schedule.timeOf(PrayerWindow.fajr), fmt),
        'dhuhr_time': _fmtOrDash(schedule.timeOf(PrayerWindow.dhuhr), fmt),
        'asr_time': _fmtOrDash(schedule.timeOf(PrayerWindow.asr), fmt),
        'maghrib_time': _fmtOrDash(schedule.timeOf(PrayerWindow.maghrib), fmt),
        'isha_time': _fmtOrDash(schedule.timeOf(PrayerWindow.isha), fmt),
      };

      for (final item in entries.entries) {
        await HomeWidget.saveWidgetData(item.key, item.value);
      }

      await HomeWidget.updateWidget(
        name: androidWidgetName,
        androidName: androidWidgetName,
        iOSName: iOSWidgetName,
      );
    } catch (_) {
      // Safe no-op in widget tests, web, or desktop platforms without home screen widgets.
    }
  }

  static String _fmtOrDash(DateTime? dt, DateFormat fmt) =>
      dt == null ? '--:--' : fmt.format(dt);
}
