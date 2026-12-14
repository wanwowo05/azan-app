import 'package:azan_app/core/models/app_settings.dart';
import 'package:azan_app/core/models/prayer_models.dart';
import 'package:azan_app/core/models/weather_models.dart';
import 'package:azan_app/core/theme/app_theme.dart';
import 'package:azan_app/core/theme/design_tokens.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

/// Clean editorial prayer timetable separated by 1px hairline dividers.
class TimetableCard extends StatelessWidget {
  final AppSettings settings;
  final DailyPrayerSchedule schedule;
  final DateTime now;
  final bool isToday;
  final WeatherCachePayload? weather;
  final ValueChanged<PrayerWindow> onCyclePrayerSound;

  const TimetableCard({
    super.key,
    required this.settings,
    required this.schedule,
    required this.now,
    required this.isToday,
    required this.weather,
    required this.onCyclePrayerSound,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.imanColors;
    final fmt = DateFormat(settings.use24HourFormat ? 'HH:mm' : 'h:mm a');
    final nextObligatory = isToday ? schedule.nextPrayer(now) : null;

    // Order all windows chronologically by enum order, filtering hidden Sunnah windows.
    final rows = <PrayerWindow>[];
    for (final w in PrayerWindow.values) {
      if (w.isObligatory || settings.visibleSunnahWindows.contains(w)) {
        if (schedule.timeOf(w) != null) rows.add(w);
      }
    }

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Row(
              children: [
                Text(
                  'PRAYER TIMETABLE',
                  style: AppTypography.sectionLabelStyle(
                    color: colors.textSecondary,
                  ),
                ),
                const Spacer(),
                Text(
                  settings.calculationMethod.displayName
                      .split('(')
                      .first
                      .trim(),
                  style: AppTypography.captionStyle(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Divider(
            height: 1,
            thickness: AppSpacing.hairlineWidth,
            color: colors.subtleBorder,
          ),
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                thickness: AppSpacing.hairlineWidth,
                indent: 16,
                endIndent: 16,
                color: colors.subtleBorder,
              ),
            _buildRow(
              context: context,
              colors: colors,
              window: rows[i],
              time: schedule.timeOf(rows[i])!,
              fmt: fmt,
              isNext: rows[i] == nextObligatory,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRow({
    required BuildContext context,
    required ImanThemeColors colors,
    required PrayerWindow window,
    required DateTime time,
    required DateFormat fmt,
    required bool isNext,
  }) {
    final isSunnah = window.isSunnahWindow;
    final soundMode =
        window.isObligatory ? settings.notifications.modeFor(window) : null;
    final weatherPt = weather?.closestTo(time);
    final isPast = isToday && time.isBefore(now);

    final Color nameColor = isNext
        ? colors.accent
        : isSunnah
            ? colors.textSecondary
            : isPast
                ? colors.textSecondary.withAlpha(185)
                : colors.textPrimary;

    final Color timeColor = isNext
        ? colors.accent
        : isSunnah || isPast
            ? colors.textSecondary
            : colors.textPrimary;

    return Container(
      decoration: BoxDecoration(
        color: isNext ? colors.activeRowTint : Colors.transparent,
        border: isNext
            ? Border(
                left: BorderSide(
                  color: colors.accent,
                  width: 3,
                ),
              )
            : null,
      ),
      padding: EdgeInsets.fromLTRB(isNext ? 13 : 16, 13, 12, 13),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                Text(
                  window.displayName,
                  style: isSunnah
                      ? TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                          color: nameColor,
                        )
                      : AppTypography.prayerNameStyle(
                          color: nameColor,
                          isActive: isNext,
                        ),
                ),
                if (isSunnah) ...[
                  const SizedBox(width: 8),
                  Text(
                    'Sunnah',
                    style: AppTypography.captionStyle(
                      color: colors.textSecondary.withAlpha(180),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (weatherPt != null) ...[
            Text(
              '${weatherPt.temperatureC.round()}°',
              style: AppTypography.captionStyle(
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(width: 12),
          ],
          Text(
            fmt.format(time),
            style: isSunnah
                ? AppTypography.captionStyle(color: timeColor)
                    .copyWith(fontSize: 14, fontWeight: FontWeight.w500)
                : AppTypography.prayerTimeStyle(
                    color: timeColor,
                    isActive: isNext,
                  ),
          ),
          if (soundMode != null) ...[
            const SizedBox(width: 6),
            InkWell(
              onTap: () {
                HapticFeedback.selectionClick();
                onCyclePrayerSound(window);
              },
              borderRadius: AppRadii.smAll,
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Icon(
                  _iconForSoundMode(soundMode),
                  size: 18,
                  color: soundMode == PrayerSoundMode.silent
                      ? colors.textSecondary.withAlpha(130)
                      : (isNext ? colors.accent : colors.textSecondary),
                ),
              ),
            ),
          ] else
            const SizedBox(width: 36),
        ],
      ),
    );
  }

  static IconData _iconForSoundMode(PrayerSoundMode mode) {
    switch (mode) {
      case PrayerSoundMode.silent:
        return Icons.notifications_off_outlined;
      case PrayerSoundMode.vibrateOnly:
        return Icons.vibration_rounded;
      case PrayerSoundMode.subtleTone:
        return Icons.notifications_none_rounded;
      case PrayerSoundMode.shortAzan:
        return Icons.notifications_active_outlined;
      case PrayerSoundMode.fullAzan:
        return Icons.volume_up_rounded;
    }
  }
}
