import 'package:azan_app/core/calculations/musafir_calculator.dart';
import 'package:azan_app/core/models/location_models.dart';
import 'package:azan_app/core/models/prayer_models.dart';
import 'package:azan_app/core/models/travel_models.dart';
import 'package:azan_app/core/theme/app_theme.dart';
import 'package:azan_app/core/theme/design_tokens.dart';
import 'package:azan_app/state/app_providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

/// Traveller (Musafir) Mode workspace: Home Base coordinates, live Haversine
/// distance & threshold, Jamak Taqdim / Ta'khir prayer pairing windows, and
/// shortened Qasr rakaat checklist.
class MusafirModeScreen extends ConsumerStatefulWidget {
  const MusafirModeScreen({super.key});

  @override
  ConsumerState<MusafirModeScreen> createState() => _MusafirModeScreenState();
}

class _MusafirModeScreenState extends ConsumerState<MusafirModeScreen> {
  final Set<PrayerWindow> _completedPrayers = {};

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      final store = ref.read(preferencesStoreProvider);
      await ref.read(regionalTimetableServiceProvider).ensureLoaded(
            importedRegionalJson: store.loadImportedRegionalJson(),
          );
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final status = ref.watch(musafirStatusProvider);
    final todaySchedule = ref.watch(todayScheduleProvider);
    final tomorrowSchedule = ref.watch(tomorrowScheduleProvider);
    final now = ref.watch(clockTickProvider).valueOrNull ?? DateTime.now();
    final colors = context.imanColors;

    final homeBase = settings.travel.homeBase;
    final thresholdKm = settings.travel.distanceThresholdKm;
    final timeFmt = DateFormat(settings.use24HourFormat ? 'HH:mm' : 'h:mm a');

    final activeWindow = MusafirCalculator.computeJamakWindow(
      schedule: todaySchedule,
      now: now,
      tomorrowFajr: tomorrowSchedule.timeOf(PrayerWindow.fajr),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Traveller (Musafir) Mode'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.xxl,
        ),
        children: [
          // 1. Traveller Mode Toggle & Distance Summary
          _EditorialSurface(
            colors: colors,
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'TRAVELLER GUIDANCE',
                            style: AppTypography.sectionLabelStyle(
                              color: colors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Musafir Mode',
                            style: AppTypography.displayTitle(
                              color: colors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: settings.travel.musafirModeEnabled,
                      onChanged: (value) async {
                        HapticFeedback.selectionClick();
                        await ref
                            .read(appSettingsProvider.notifier)
                            .setMusafirMode(value);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  status.isMusafirActive
                      ? 'Active: Qasr (2-rakaat) & Jamak pairing windows are highlighted.'
                      : 'Enable when travelling beyond ${thresholdKm.round()} km from Home Base.',
                  style: AppTypography.captionStyle(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Divider(height: 1, color: colors.subtleBorder),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: _StatColumn(
                        label: 'Distance from Home',
                        value: status.distanceFromHomeKm == null
                            ? 'Not set'
                            : '${status.distanceFromHomeKm!.toStringAsFixed(1)} km',
                        colors: colors,
                        highlight: status.isDistanceEligible,
                      ),
                    ),
                    Container(
                      width: AppSpacing.hairlineWidth,
                      height: 36,
                      color: colors.subtleBorder,
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(left: AppSpacing.lg),
                        child: _StatColumn(
                          label: 'Eligibility (${thresholdKm.round()} km)',
                          value: !status.hasHomeBase
                              ? 'Set Home Base'
                              : status.isDistanceEligible
                                  ? 'Eligible for Qasr'
                                  : 'Within Home Radius',
                          colors: colors,
                          highlight: status.isDistanceEligible,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.lg),

          // 2. Home Base Coordinates & Threshold
          Text(
            'HOME BASE & THRESHOLD',
            style: AppTypography.sectionLabelStyle(color: colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.sm),
          _EditorialSurface(
            colors: colors,
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.home_outlined,
                      size: 20,
                      color: colors.accent,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            homeBase != null
                                ? '${homeBase.label}${homeBase.country.isNotEmpty ? ', ${homeBase.country}' : ''}'
                                : 'No Home Base Configured',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: colors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            homeBase != null
                                ? '${homeBase.latitude.toStringAsFixed(4)}°, ${homeBase.longitude.toStringAsFixed(4)}°'
                                : 'Current location: ${settings.location.label} (${settings.location.latitude.toStringAsFixed(4)}°, ${settings.location.longitude.toStringAsFixed(4)}°)',
                            style: AppTypography.captionStyle(
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (homeBase != null)
                      IconButton(
                        tooltip: 'Clear Home Base',
                        icon: Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: colors.textSecondary,
                        ),
                        onPressed: () async {
                          HapticFeedback.selectionClick();
                          await ref
                              .read(appSettingsProvider.notifier)
                              .setHomeBase(null);
                        },
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () async {
                        HapticFeedback.lightImpact();
                        final loc = settings.location;
                        await ref
                            .read(appSettingsProvider.notifier)
                            .setHomeBase(HomeBaseLocation.fromUserLocation(loc));
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Home Base set to ${loc.label}.',
                              ),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.my_location_outlined, size: 16),
                      label: const Text('Set Current Location as Home Base'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _openOfflineCityPicker(context),
                      icon: const Icon(Icons.location_city_outlined, size: 16),
                      label: const Text('Pick Offline City'),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Divider(height: 1, color: colors.subtleBorder),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Musafir Distance Threshold',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                    Text(
                      '${thresholdKm.round()} km',
                      style: AppTypography.prayerTimeStyle(
                        color: colors.accent,
                        isActive: true,
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: thresholdKm.clamp(70.0, 100.0),
                  min: 70.0,
                  max: 100.0,
                  divisions: 30,
                  label: '${thresholdKm.round()} km',
                  onChanged: (v) => ref
                      .read(appSettingsProvider.notifier)
                      .setMusafirThresholdKm(v.roundToDouble()),
                ),
                Text(
                  'Default 81 km (2 marhalah). Adjustable between 70–100 km per regional fiqh guidance.',
                  style: AppTypography.captionStyle(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.lg),

          // 3. Jamak Taqdim & Jamak Ta'khir Pairing Windows
          Text(
            'JAMAK PAIRING WINDOWS (TODAY)',
            style: AppTypography.sectionLabelStyle(color: colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (activeWindow != null) ...[
            _EditorialSurface(
              colors: colors,
              backgroundColor: colors.activeRowTint,
              borderColor: colors.accent.withAlpha(110),
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    status.isMusafirActive
                        ? 'CURRENTLY ACTIVE WINDOW'
                        : 'CURRENT PRAYER WINDOW (PREVIEW)',
                    style: AppTypography.sectionLabelStyle(color: colors.accent),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    activeWindow.title,
                    style: AppTypography.displayTitle(
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    activeWindow.description,
                    style: AppTypography.captionStyle(
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Window: ${timeFmt.format(activeWindow.windowStart)} – ${timeFmt.format(activeWindow.windowEnd)}  •  ${_formatRemaining(activeWindow.remaining(now))} remaining',
                    style: AppTypography.captionStyle(
                      color: colors.textPrimary,
                    ).copyWith(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          _EditorialSurface(
            colors: colors,
            child: Column(
              children: [
                _JamakWindowRow(
                  title: 'Jamak Taqdim • Dhuhr + Asr',
                  subtitle: 'Pray Dhuhr then Asr together in Dhuhr time',
                  windowRange: _rangeText(
                    timeFmt,
                    todaySchedule.timeOf(PrayerWindow.dhuhr),
                    todaySchedule.timeOf(PrayerWindow.asr),
                  ),
                  isCurrent: activeWindow?.type == JamakType.taqdim &&
                      activeWindow?.pair == JamakPair.dhuhrAsr,
                  colors: colors,
                ),
                Divider(height: 1, color: colors.subtleBorder),
                _JamakWindowRow(
                  title: "Jamak Ta'khir • Dhuhr + Asr",
                  subtitle: 'Delay Dhuhr and pray both in Asr time',
                  windowRange: _rangeText(
                    timeFmt,
                    todaySchedule.timeOf(PrayerWindow.asr),
                    todaySchedule.timeOf(PrayerWindow.maghrib),
                  ),
                  isCurrent: activeWindow?.type == JamakType.takhir &&
                      activeWindow?.pair == JamakPair.dhuhrAsr,
                  colors: colors,
                ),
                Divider(height: 1, color: colors.subtleBorder),
                _JamakWindowRow(
                  title: 'Jamak Taqdim • Maghrib + Isha',
                  subtitle: 'Pray Maghrib then Isha together in Maghrib time',
                  windowRange: _rangeText(
                    timeFmt,
                    todaySchedule.timeOf(PrayerWindow.maghrib),
                    todaySchedule.timeOf(PrayerWindow.isha),
                  ),
                  isCurrent: activeWindow?.type == JamakType.taqdim &&
                      activeWindow?.pair == JamakPair.maghribIsha,
                  colors: colors,
                ),
                Divider(height: 1, color: colors.subtleBorder),
                _JamakWindowRow(
                  title: "Jamak Ta'khir • Maghrib + Isha",
                  subtitle: 'Delay Maghrib and pray both in Isha time',
                  windowRange: _rangeText(
                    timeFmt,
                    todaySchedule.timeOf(PrayerWindow.isha),
                    tomorrowSchedule.timeOf(PrayerWindow.fajr),
                  ),
                  isCurrent: activeWindow?.type == JamakType.takhir &&
                      activeWindow?.pair == JamakPair.maghribIsha,
                  colors: colors,
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.lg),

          // 4. Shortened Qasr Rakaat Checklist
          Text(
            'QASR RAKAAT CHECKLIST',
            style: AppTypography.sectionLabelStyle(color: colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.sm),
          _EditorialSurface(
            colors: colors,
            child: Column(
              children: [
                for (var i = 0; i < status.qasrReminders.length; i++) ...[
                  if (i > 0) Divider(height: 1, color: colors.subtleBorder),
                  _QasrChecklistTile(
                    reminder: status.qasrReminders[i],
                    prayerTime:
                        todaySchedule.timeOf(status.qasrReminders[i].prayer),
                    timeFmt: timeFmt,
                    checked: _completedPrayers
                        .contains(status.qasrReminders[i].prayer),
                    colors: colors,
                    onToggle: () {
                      HapticFeedback.selectionClick();
                      setState(() {
                        final p = status.qasrReminders[i].prayer;
                        if (_completedPrayers.contains(p)) {
                          _completedPrayers.remove(p);
                        } else {
                          _completedPrayers.add(p);
                        }
                      });
                    },
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _rangeText(DateFormat fmt, DateTime? start, DateTime? end) {
    if (start == null || end == null) return '—';
    return '${fmt.format(start)} – ${fmt.format(end)}';
  }

  String _formatRemaining(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes % 60;
    if (h > 0) return '${h}h ${m}m';
    return '${m}m';
  }

  Future<void> _openOfflineCityPicker(BuildContext context) async {
    final service = ref.read(regionalTimetableServiceProvider);
    final store = ref.read(preferencesStoreProvider);
    await service.ensureLoaded(
      importedRegionalJson: store.loadImportedRegionalJson(),
    );
    if (!context.mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => _OfflineCityPickerSheet(
        cities: service.cities,
        onSelected: (city) async {
          HapticFeedback.lightImpact();
          await ref.read(appSettingsProvider.notifier).setHomeBase(
                HomeBaseLocation(
                  label: city.name,
                  country: city.country,
                  latitude: city.latitude,
                  longitude: city.longitude,
                ),
              );
          if (ctx.mounted) Navigator.pop(ctx);
        },
      ),
    );
  }
}

class _EditorialSurface extends StatelessWidget {
  final ImanThemeColors colors;
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color? backgroundColor;
  final Color? borderColor;

  const _EditorialSurface({
    required this.colors,
    required this.child,
    this.padding,
    this.backgroundColor,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor ?? colors.cardSurface,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadii.lgAll,
        side: BorderSide(
          color: borderColor ?? colors.subtleBorder,
          width: AppSpacing.hairlineWidth,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: padding != null ? Padding(padding: padding!, child: child) : child,
    );
  }
}

class _StatColumn extends StatelessWidget {
  final String label;
  final String value;
  final ImanThemeColors colors;
  final bool highlight;

  const _StatColumn({
    required this.label,
    required this.value,
    required this.colors,
    required this.highlight,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.captionStyle(color: colors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          value,
          style: AppTypography.prayerTimeStyle(
            color: highlight ? colors.accent : colors.textPrimary,
            isActive: true,
          ),
        ),
      ],
    );
  }
}

class _JamakWindowRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final String windowRange;
  final bool isCurrent;
  final ImanThemeColors colors;

  const _JamakWindowRow({
    required this.title,
    required this.subtitle,
    required this.windowRange,
    required this.isCurrent,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: isCurrent ? colors.activeRowTint : Colors.transparent,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: isCurrent ? colors.accent : colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: AppTypography.captionStyle(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            windowRange,
            style: AppTypography.captionStyle(
              color: isCurrent ? colors.accent : colors.textPrimary,
            ).copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _QasrChecklistTile extends StatelessWidget {
  final QasrRakaatReminder reminder;
  final DateTime? prayerTime;
  final DateFormat timeFmt;
  final bool checked;
  final ImanThemeColors colors;
  final VoidCallback onToggle;

  const _QasrChecklistTile({
    required this.reminder,
    required this.prayerTime,
    required this.timeFmt,
    required this.checked,
    required this.colors,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onToggle,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            Icon(
              checked
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              size: 20,
              color: checked ? colors.accent : colors.textSecondary,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    reminder.prayer.displayName,
                    style: AppTypography.prayerNameStyle(
                      color: colors.textPrimary,
                      isActive: reminder.isShortened,
                    ),
                  ),
                  if (prayerTime != null)
                    Text(
                      timeFmt.format(prayerTime!),
                      style: AppTypography.captionStyle(
                        color: colors.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: reminder.isShortened
                    ? colors.activeRowTint
                    : Colors.transparent,
                borderRadius: AppRadii.smAll,
                border: Border.all(
                  color: reminder.isShortened
                      ? colors.accent.withAlpha(110)
                      : colors.subtleBorder,
                  width: AppSpacing.hairlineWidth,
                ),
              ),
              child: Text(
                reminder.label,
                style: AppTypography.captionStyle(
                  color: reminder.isShortened
                      ? colors.accent
                      : colors.textSecondary,
                ).copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OfflineCityPickerSheet extends StatefulWidget {
  final List<OfflineCity> cities;
  final Future<void> Function(OfflineCity city) onSelected;

  const _OfflineCityPickerSheet({
    required this.cities,
    required this.onSelected,
  });

  @override
  State<_OfflineCityPickerSheet> createState() =>
      _OfflineCityPickerSheetState();
}

class _OfflineCityPickerSheetState extends State<_OfflineCityPickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final colors = context.imanColors;
    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? widget.cities
        : widget.cities
            .where((c) =>
                c.name.toLowerCase().contains(q) ||
                c.country.toLowerCase().contains(q) ||
                (c.regionalZoneCode?.toLowerCase().contains(q) ?? false))
            .toList();

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.72,
      maxChildSize: 0.92,
      minChildSize: 0.45,
      builder: (ctx, scrollController) => Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Select Home Base City',
              style: AppTypography.displayTitle(color: colors.textPrimary),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search_rounded),
                hintText: 'Search city or country...',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
            const SizedBox(height: AppSpacing.md),
            Expanded(
              child: ListView.separated(
                controller: scrollController,
                itemCount: filtered.length,
                separatorBuilder: (_, __) =>
                    Divider(height: 1, color: colors.subtleBorder),
                itemBuilder: (_, index) {
                  final city = filtered[index];
                  return ListTile(
                    dense: true,
                    title: Text(
                      '${city.name}, ${city.country}',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: colors.textPrimary,
                      ),
                    ),
                    subtitle: Text(
                      '${city.latitude.toStringAsFixed(2)}°, ${city.longitude.toStringAsFixed(2)}° • UTC${city.utcOffsetHours >= 0 ? '+' : ''}${city.utcOffsetHours.toStringAsFixed(1)}',
                      style: AppTypography.captionStyle(
                        color: colors.textSecondary,
                      ),
                    ),
                    onTap: () => widget.onSelected(city),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
