import 'package:azan_app/core/calculations/hijri_calculator.dart';
import 'package:azan_app/core/models/app_settings.dart';
import 'package:azan_app/core/models/prayer_models.dart';
import 'package:azan_app/core/models/weather_models.dart';
import 'package:azan_app/core/theme/app_theme.dart';
import 'package:azan_app/core/theme/design_tokens.dart';
import 'package:azan_app/features/notifications/azan_notification_scheduler.dart';
import 'package:azan_app/state/app_providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

/// Calm, light-forward editorial hero with active prayer countdown,
/// 2px hairline progress rule, date scrubber, and Quick Quiet Mode.
class PrayerHeaderBanner extends ConsumerWidget {
  final AppSettings settings;
  final DailyPrayerSchedule todaySchedule;
  final DailyPrayerSchedule tomorrowSchedule;
  final DateTime now;
  final DateTime selectedDate;
  final HijriDate hijriDate;
  final WeatherCachePayload? weather;
  final VoidCallback onPreviousDay;
  final VoidCallback onNextDay;
  final VoidCallback onResetToday;
  final VoidCallback onOpenLocationSettings;
  final VoidCallback onOpenNightClock;
  final VoidCallback onOpenSettings;

  const PrayerHeaderBanner({
    super.key,
    required this.settings,
    required this.todaySchedule,
    required this.tomorrowSchedule,
    required this.now,
    required this.selectedDate,
    required this.hijriDate,
    required this.weather,
    required this.onPreviousDay,
    required this.onNextDay,
    required this.onResetToday,
    required this.onOpenLocationSettings,
    required this.onOpenNightClock,
    required this.onOpenSettings,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.imanColors;
    final nextWindow = todaySchedule.nextPrayer(now);
    final DateTime? targetTime;
    final String nextTitle;
    final String arabicLabel;

    if (nextWindow != null) {
      nextTitle = nextWindow.displayName;
      arabicLabel = _arabicPrayerName(nextWindow);
      targetTime = todaySchedule.timeOf(nextWindow);
    } else {
      nextTitle = 'Fajr (Tomorrow)';
      arabicLabel = _arabicPrayerName(PrayerWindow.fajr);
      targetTime = tomorrowSchedule.timeOf(PrayerWindow.fajr);
    }

    final remaining = targetTime != null && targetTime.isAfter(now)
        ? targetTime.difference(now)
        : Duration.zero;
    final progress = todaySchedule.progressToNext(
      now,
      tomorrowFajr: tomorrowSchedule.timeOf(PrayerWindow.fajr),
    );

    final fmt = DateFormat(settings.use24HourFormat ? 'HH:mm' : 'h:mm a');
    final currentWeather = weather?.closestTo(now);
    final isToday = selectedDate.year == now.year &&
        selectedDate.month == now.month &&
        selectedDate.day == now.day;
    final isQuietActive = settings.quietMode.isActiveAt(now);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: colors.headerBackground,
        border: Border(
          bottom: BorderSide(
            color: colors.subtleBorder,
            width: AppSpacing.hairlineWidth,
          ),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top bar: Location selector + Weather + Quiet chip + Night Clock + Settings
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        onOpenLocationSettings();
                      },
                      borderRadius: AppRadii.smAll,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: AppRadii.smAll,
                          border: Border.all(
                            color: colors.headerForeground.withAlpha(40),
                            width: AppSpacing.hairlineWidth,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              settings.location.mode.name == 'automaticGps'
                                  ? Icons.my_location_rounded
                                  : Icons.location_on_outlined,
                              size: 14,
                              color: colors.headerForeground,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                '${settings.location.label} · ${settings.location.displaySubtitle}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: colors.headerForeground,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (currentWeather != null) ...[
                    Text(
                      '${currentWeather.temperatureC.round()}°C',
                      style: AppTypography.captionStyle(
                        color: colors.headerSecondary,
                      ).copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(width: 6),
                  ],
                  _QuietModeChip(
                    isActive: isQuietActive,
                    colors: colors,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      _showQuickQuietSheet(
                        context: context,
                        ref: ref,
                        nextTitle: nextTitle,
                        nextPrayerTime: targetTime,
                        fmt: fmt,
                      );
                    },
                  ),
                  IconButton(
                    tooltip: 'Night Mode Clock',
                    visualDensity: VisualDensity.compact,
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      onOpenNightClock();
                    },
                    icon: Icon(
                      Icons.bedtime_outlined,
                      color: colors.headerForeground,
                      size: 20,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Settings',
                    visualDensity: VisualDensity.compact,
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      onOpenSettings();
                    },
                    icon: Icon(
                      Icons.tune_rounded,
                      color: colors.headerForeground,
                      size: 20,
                    ),
                  ),
                ],
              ),

              if (isQuietActive) ...[
                const SizedBox(height: 12),
                _ActiveQuietBanner(
                  settings: settings,
                  fmt: fmt,
                  colors: colors,
                  onResumeNormal: () => _resumeNormalAlerts(context, ref),
                  onEdit: () => _showQuickQuietSheet(
                    context: context,
                    ref: ref,
                    nextTitle: nextTitle,
                    nextPrayerTime: targetTime,
                    fmt: fmt,
                  ),
                ),
              ],

              const SizedBox(height: 20),

              // Editorial Hero: Overline + Serif Prayer Name + Tabular Countdown & Target Time
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'UPCOMING · ${todaySchedule.source.badgeLabel.toUpperCase()}',
                          style: AppTypography.sectionLabelStyle(
                            color: colors.headerSecondary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '$nextTitle · $arabicLabel',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.displayHero(
                            color: colors.headerForeground,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _formatCountdown(remaining),
                          style: AppTypography.countdownStyle(
                            color: colors.accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (targetTime != null) ...[
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'ADHAN AT',
                          style: AppTypography.sectionLabelStyle(
                            color: colors.headerSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          fmt.format(targetTime),
                          style: TextStyle(
                            color: colors.headerForeground,
                            fontSize: 22,
                            fontWeight: FontWeight.w600,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),

              const SizedBox(height: 16),

              // Subtle 2px hairline progress rule
              SizedBox(
                height: 2,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(1),
                  child: LinearProgressIndicator(
                    value: progress.clamp(0.0, 1.0),
                    minHeight: 2,
                    backgroundColor: colors.headerForeground.withAlpha(32),
                    valueColor: AlwaysStoppedAnimation<Color>(colors.accent),
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // Hijri & Gregorian Date Scrubber
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          hijriDate.formatLong(),
                          style: AppTypography.displayTitle(
                            color: colors.headerForeground,
                          ).copyWith(fontSize: 16),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          DateFormat('EEE, d MMM yyyy').format(selectedDate),
                          style: AppTypography.captionStyle(
                            color: colors.headerSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!isToday)
                    TextButton(
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        onResetToday();
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: colors.accent,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        minimumSize: const Size(0, 32),
                      ),
                      child: const Text(
                        'Today',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      onPreviousDay();
                    },
                    icon: Icon(
                      Icons.chevron_left_rounded,
                      color: colors.headerForeground,
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      onNextDay();
                    },
                    icon: Icon(
                      Icons.chevron_right_rounded,
                      color: colors.headerForeground,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _resumeNormalAlerts(BuildContext context, WidgetRef ref) async {
    HapticFeedback.mediumImpact();
    await ref.read(appSettingsProvider.notifier).clearQuietMode();
    final updated = ref.read(appSettingsProvider);
    final timetable = ref.read(regionalTimetableServiceProvider);
    await ref.read(azanNotificationSchedulerProvider).rescheduleRollingWindow(
          settings: updated,
          timetableService: timetable,
        );
    if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            duration: Duration(seconds: 2),
            content: Text('Normal prayer alerts resumed.'),
          ),
        );
    }
  }

  void _showQuickQuietSheet({
    required BuildContext context,
    required WidgetRef ref,
    required String nextTitle,
    required DateTime? nextPrayerTime,
    required DateFormat fmt,
  }) {
    final colors = context.imanColors;
    var vibrateOnly = settings.quietMode.vibrateOnly;
    final active = settings.quietMode.isActiveAt(now);

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: colors.cardSurface,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
        side: BorderSide(
          color: colors.subtleBorder,
          width: AppSpacing.hairlineWidth,
        ),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            Future<void> applyQuiet({
              required DateTime until,
              required String label,
            }) async {
              HapticFeedback.selectionClick();
              await ref.read(appSettingsProvider.notifier).enableQuietMode(
                    until: until,
                    vibrateOnly: vibrateOnly,
                    label: label,
                  );
              final updated = ref.read(appSettingsProvider);
              final timetable = ref.read(regionalTimetableServiceProvider);
              await ref
                  .read(azanNotificationSchedulerProvider)
                  .rescheduleRollingWindow(
                    settings: updated,
                    timetableService: timetable,
                  );
              if (ctx.mounted) Navigator.pop(ctx);
              if (context.mounted) {
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    SnackBar(
                      duration: const Duration(seconds: 2),
                      content: Text(
                        'Quiet Mode ($label · ${vibrateOnly ? 'Vibrate' : 'Silent'}) until ${fmt.format(until)}',
                      ),
                    ),
                  );
              }
            }

            final currentNow = DateTime.now();
            final nextTarget = nextPrayerTime != null &&
                    nextPrayerTime.isAfter(currentNow)
                ? nextPrayerTime
                : currentNow.add(const Duration(hours: 2));

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Quick Quiet & Meeting Mode',
                      style: AppTypography.displayTitle(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Temporarily soften or silence alerts without altering your permanent prayer preferences.',
                      style: AppTypography.captionStyle(
                        color: colors.textSecondary,
                      ),
                    ),
                    if (active) ...[
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: colors.accent,
                            side: BorderSide(color: colors.accent),
                          ),
                          onPressed: () async {
                            Navigator.pop(ctx);
                            await _resumeNormalAlerts(context, ref);
                          },
                          icon: const Icon(Icons.notifications_active_outlined),
                          label: const Text('Resume Normal Alerts'),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Text(
                      'BEHAVIOR WHILE QUIET',
                      style: AppTypography.sectionLabelStyle(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment<bool>(
                          value: true,
                          icon: Icon(Icons.vibration_rounded, size: 16),
                          label: Text('Vibrate Only'),
                        ),
                        ButtonSegment<bool>(
                          value: false,
                          icon: Icon(Icons.notifications_off_outlined, size: 16),
                          label: Text('Silent'),
                        ),
                      ],
                      selected: {vibrateOnly},
                      onSelectionChanged: (sel) {
                        HapticFeedback.selectionClick();
                        setSheetState(() => vibrateOnly = sel.first);
                      },
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'DURATION',
                      style: AppTypography.sectionLabelStyle(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: colors.subtleBorder,
                          width: AppSpacing.hairlineWidth,
                        ),
                        borderRadius: AppRadii.mdAll,
                      ),
                      child: Column(
                        children: [
                          ListTile(
                            dense: true,
                            title: const Text('1 hour'),
                            trailing: Text(
                              'Until ${fmt.format(currentNow.add(const Duration(hours: 1)))}',
                              style: AppTypography.captionStyle(
                                color: colors.textSecondary,
                              ),
                            ),
                            onTap: () => applyQuiet(
                              until: currentNow.add(const Duration(hours: 1)),
                              label: '1 hour',
                            ),
                          ),
                          Divider(
                            height: 1,
                            thickness: AppSpacing.hairlineWidth,
                            color: colors.subtleBorder,
                          ),
                          ListTile(
                            dense: true,
                            title: const Text('2 hours'),
                            trailing: Text(
                              'Until ${fmt.format(currentNow.add(const Duration(hours: 2)))}',
                              style: AppTypography.captionStyle(
                                color: colors.textSecondary,
                              ),
                            ),
                            onTap: () => applyQuiet(
                              until: currentNow.add(const Duration(hours: 2)),
                              label: '2 hours',
                            ),
                          ),
                          Divider(
                            height: 1,
                            thickness: AppSpacing.hairlineWidth,
                            color: colors.subtleBorder,
                          ),
                          ListTile(
                            dense: true,
                            title: Text('Until $nextTitle'),
                            trailing: Text(
                              fmt.format(nextTarget),
                              style: AppTypography.captionStyle(
                                color: colors.textSecondary,
                              ),
                            ),
                            onTap: () => applyQuiet(
                              until: nextTarget,
                              label: 'Until $nextTitle',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  static String _arabicPrayerName(PrayerWindow w) {
    switch (w) {
      case PrayerWindow.fajr:
        return 'الفجر';
      case PrayerWindow.dhuhr:
        return 'الظهر';
      case PrayerWindow.asr:
        return 'العصر';
      case PrayerWindow.maghrib:
        return 'المغرب';
      case PrayerWindow.isha:
        return 'العشاء';
      default:
        return '';
    }
  }

  static String _formatCountdown(Duration d) {
    final hours = d.inHours.toString().padLeft(2, '0');
    final mins = (d.inMinutes % 60).toString().padLeft(2, '0');
    final secs = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '-$hours:$mins:$secs';
  }
}

class _QuietModeChip extends StatelessWidget {
  final bool isActive;
  final ImanThemeColors colors;
  final VoidCallback onTap;

  const _QuietModeChip({
    required this.isActive,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadii.smAll,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: isActive ? colors.activeRowTint : Colors.transparent,
          borderRadius: AppRadii.smAll,
          border: Border.all(
            color: isActive
                ? colors.accent
                : colors.headerForeground.withAlpha(45),
            width: AppSpacing.hairlineWidth,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isActive
                  ? Icons.notifications_paused_rounded
                  : Icons.notifications_paused_outlined,
              size: 14,
              color: isActive ? colors.accent : colors.headerForeground,
            ),
            const SizedBox(width: 4),
            Text(
              isActive ? 'Quiet On' : 'Quiet',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: isActive ? colors.accent : colors.headerForeground,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActiveQuietBanner extends StatelessWidget {
  final AppSettings settings;
  final DateFormat fmt;
  final ImanThemeColors colors;
  final VoidCallback onResumeNormal;
  final VoidCallback onEdit;

  const _ActiveQuietBanner({
    required this.settings,
    required this.fmt,
    required this.colors,
    required this.onResumeNormal,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final until = settings.quietMode.until;
    final modeText =
        settings.quietMode.vibrateOnly ? 'Vibrate only' : 'Silent';
    final untilText = until != null ? 'until ${fmt.format(until)}' : '';

    return InkWell(
      onTap: onEdit,
      borderRadius: AppRadii.mdAll,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: colors.activeRowTint,
          borderRadius: AppRadii.mdAll,
          border: Border.all(
            color: colors.accent.withAlpha(110),
            width: AppSpacing.hairlineWidth,
          ),
        ),
        child: Row(
          children: [
            Icon(
              settings.quietMode.vibrateOnly
                  ? Icons.vibration_rounded
                  : Icons.notifications_off_outlined,
              size: 16,
              color: colors.accent,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Quiet ($modeText) $untilText'.trim(),
                style: AppTypography.captionStyle(
                  color: colors.headerForeground,
                ).copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            TextButton(
              onPressed: onResumeNormal,
              style: TextButton.styleFrom(
                foregroundColor: colors.accent,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(0, 28),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Resume Normal Alerts',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
