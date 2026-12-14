import 'package:azan_app/core/calculations/musafir_calculator.dart';
import 'package:azan_app/core/models/app_settings.dart';
import 'package:azan_app/core/theme/app_theme.dart';
import 'package:azan_app/core/theme/design_tokens.dart';
import 'package:azan_app/features/dashboard/widgets/dashboard_extra_cards.dart';
import 'package:azan_app/features/dashboard/widgets/prayer_header_banner.dart';
import 'package:azan_app/features/dashboard/widgets/timetable_card.dart';
import 'package:azan_app/features/hijri/hijri_calendar_screen.dart';
import 'package:azan_app/features/qibla/qibla_compass_screen.dart';
import 'package:azan_app/features/settings/location_method_settings_screen.dart';
import 'package:azan_app/features/settings/settings_screen.dart';
import 'package:azan_app/features/tools/night_clock_screen.dart';
import 'package:azan_app/features/travel/musafir_mode_screen.dart';
import 'package:azan_app/features/worship/tasbih_screen.dart';
import 'package:azan_app/state/app_providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

/// Main minimalist glanceable dashboard ordered strictly by user card preferences.
class DashboardScreen extends ConsumerWidget {
  final ValueChanged<int> onSwitchTab;

  const DashboardScreen({
    super.key,
    required this.onSwitchTab,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final now = ref.watch(clockTickProvider).valueOrNull ?? DateTime.now();
    final selectedDate = ref.watch(selectedDateProvider);
    final todaySchedule = ref.watch(todayScheduleProvider);
    final tomorrowSchedule = ref.watch(tomorrowScheduleProvider);
    final selectedSchedule = ref.watch(selectedDateScheduleProvider);
    final hijriDate = ref.watch(todayHijriDateProvider);
    final weather = ref.watch(weatherSnapshotProvider).valueOrNull;
    final quranState = ref.watch(quranUserStateProvider);
    final musafirStatus = ref.watch(musafirStatusProvider);

    final isToday = selectedDate.year == now.year &&
        selectedDate.month == now.month &&
        selectedDate.day == now.day;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: PrayerHeaderBanner(
            settings: settings,
            todaySchedule: todaySchedule,
            tomorrowSchedule: tomorrowSchedule,
            now: now,
            selectedDate: selectedDate,
            hijriDate: hijriDate,
            weather: weather,
            onPreviousDay: () =>
                ref.read(selectedDateProvider.notifier).shiftDays(-1),
            onNextDay: () =>
                ref.read(selectedDateProvider.notifier).shiftDays(1),
            onResetToday: () =>
                ref.read(selectedDateProvider.notifier).resetToToday(),
            onOpenLocationSettings: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const LocationMethodSettingsScreen(),
              ),
            ),
            onOpenNightClock: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const NightClockScreen(),
              ),
            ),
            onOpenSettings: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const SettingsScreen(),
              ),
            ),
          ),
        ),
        if (musafirStatus.isMusafirActive ||
            musafirStatus.shouldSuggestEnabling)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: _MusafirBanner(
                status: musafirStatus,
                use24HourFormat: settings.use24HourFormat,
                onEnable: () {
                  HapticFeedback.selectionClick();
                  ref.read(appSettingsProvider.notifier).setMusafirMode(true);
                },
                onDismiss: () {
                  HapticFeedback.selectionClick();
                  ref.read(appSettingsProvider.notifier).dismissMusafirPrompt();
                },
                onOpenDetails: () {
                  HapticFeedback.selectionClick();
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const MusafirModeScreen(),
                    ),
                  );
                },
              ),
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          sliver: SliverList.separated(
            itemCount: settings.dashboardCardOrder.length,
            separatorBuilder: (_, __) => const SizedBox(height: 16),
            itemBuilder: (context, index) {
              final cardId = settings.dashboardCardOrder[index];
              if (settings.hiddenDashboardCards.contains(cardId)) {
                return const SizedBox.shrink();
              }
              switch (cardId) {
                case DashboardCardId.prayerTimetable:
                  return TimetableCard(
                    settings: settings,
                    schedule: selectedSchedule,
                    now: now,
                    isToday: isToday,
                    weather: weather,
                    onCyclePrayerSound: (w) async {
                      HapticFeedback.selectionClick();
                      await ref
                          .read(appSettingsProvider.notifier)
                          .cyclePrayerSoundMode(w);
                      if (context.mounted) {
                        final updated =
                            ref.read(appSettingsProvider).notifications.modeFor(w);
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            SnackBar(
                              duration: const Duration(seconds: 2),
                              content: Text(
                                '${w.displayName}: ${updated.displayName}',
                              ),
                            ),
                          );
                      }
                    },
                  );
                case DashboardCardId.sunnahWindows:
                  return SunnahWindowsSummaryCard(
                    settings: settings,
                    schedule: selectedSchedule,
                  );
                case DashboardCardId.dailyDzikr:
                  return DailyDzikrCard(
                    date: selectedDate,
                    onOpenWorship: () => onSwitchTab(2),
                  );
                case DashboardCardId.hijriFasting:
                  return HijriFastingCard(
                    date: selectedDate,
                    hijriOffsetDays: settings.hijriOffsetDays,
                    onOpenHijriCalendar: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const HijriCalendarScreen(),
                      ),
                    ),
                  );
                case DashboardCardId.quranLastRead:
                  return QuranLastReadCard(
                    lastRead: quranState.lastRead,
                    onResumeQuran: () => onSwitchTab(1),
                  );
                case DashboardCardId.quickActions:
                  return QuickActionsCard(
                    latitude: settings.location.latitude,
                    longitude: settings.location.longitude,
                    onOpenQibla: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const QiblaCompassScreen(),
                      ),
                    ),
                    onOpenTasbih: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const TasbihScreen(),
                      ),
                    ),
                  );
              }
            },
          ),
        ),
      ],
    );
  }
}

class _MusafirBanner extends StatelessWidget {
  final MusafirStatus status;
  final bool use24HourFormat;
  final VoidCallback onEnable;
  final VoidCallback onDismiss;
  final VoidCallback onOpenDetails;

  const _MusafirBanner({
    required this.status,
    required this.use24HourFormat,
    required this.onEnable,
    required this.onDismiss,
    required this.onOpenDetails,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.imanColors;
    final fmt = DateFormat(use24HourFormat ? 'HH:mm' : 'h:mm a');
    final distText = status.distanceFromHomeKm != null
        ? '${status.distanceFromHomeKm!.round()} km from Home Base'
        : 'Traveller guidance active';

    if (status.isMusafirActive) {
      final jamak = status.activeJamakWindow;
      final qasrSummary = status.qasrReminders
          .map((r) => '${r.prayer.displayName} ${r.qasrRakaat}')
          .join(' · ');

      return Card(
        child: InkWell(
          onTap: onOpenDetails,
          borderRadius: AppRadii.lgAll,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.luggage_outlined,
                      size: 16,
                      color: colors.accent,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'MUSAFIR MODE · $distText'.toUpperCase(),
                      style: AppTypography.sectionLabelStyle(
                        color: colors.accent,
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: colors.textSecondary,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (jamak != null)
                  Text(
                    '${jamak.title} (until ${fmt.format(jamak.windowEnd)})',
                    style: AppTypography.prayerNameStyle(
                      color: colors.textPrimary,
                      isActive: true,
                    ).copyWith(fontSize: 15),
                  )
                else
                  Text(
                    'Jamak Taqdim & Ta\'khir Ready',
                    style: AppTypography.prayerNameStyle(
                      color: colors.textPrimary,
                      isActive: true,
                    ).copyWith(fontSize: 15),
                  ),
                const SizedBox(height: 4),
                Text(
                  'Qasr Rakaat: $qasrSummary',
                  style: AppTypography.captionStyle(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Distance >= threshold prompt offering one-tap Musafir Mode toggle
    return Card(
      child: InkWell(
        onTap: onOpenDetails,
        borderRadius: AppRadii.lgAll,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Icon(Icons.luggage_outlined, size: 20, color: colors.accent),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Travelling ($distText)',
                      style: AppTypography.prayerNameStyle(
                        color: colors.textPrimary,
                        isActive: true,
                      ).copyWith(fontSize: 15),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Over ${status.thresholdKm.round()} km threshold · Enable Qasr & Jamak guidance?',
                      style: AppTypography.captionStyle(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: onDismiss,
                style: TextButton.styleFrom(
                  foregroundColor: colors.textSecondary,
                  minimumSize: const Size(0, 32),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                child: const Text('Dismiss', style: TextStyle(fontSize: 12)),
              ),
              const SizedBox(width: 4),
              OutlinedButton(
                onPressed: onEnable,
                style: OutlinedButton.styleFrom(
                  foregroundColor: colors.accent,
                  side: BorderSide(color: colors.accent),
                  minimumSize: const Size(0, 32),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                child: const Text('Enable', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
