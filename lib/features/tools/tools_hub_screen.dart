import 'package:azan_app/core/services/maps_launcher_service.dart';
import 'package:azan_app/core/theme/app_theme.dart';
import 'package:azan_app/core/theme/design_tokens.dart';
import 'package:azan_app/features/hijri/hijri_calendar_screen.dart';
import 'package:azan_app/features/notifications/notification_settings_screen.dart';
import 'package:azan_app/features/qibla/qibla_compass_screen.dart';
import 'package:azan_app/features/settings/settings_screen.dart';
import 'package:azan_app/features/tools/night_clock_screen.dart';
import 'package:azan_app/features/travel/musafir_mode_screen.dart';
import 'package:azan_app/features/travel/offline_travel_packs_screen.dart';
import 'package:azan_app/state/app_providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Quick Finders & Extras Hub: Travel (Musafir Mode & Offline Travel Packs),
/// Qibla Compass & Map Line, Masjid/Halal Google Maps handoff, Night Clock,
/// Hijri Calendar & Age Calculator, Weather toggle, and Regional Timetable import.
class ToolsHubScreen extends ConsumerWidget {
  const ToolsHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final musafirStatus = ref.watch(musafirStatusProvider);
    final travelPacks = ref.watch(travelPacksProvider);
    final loc = settings.location;
    final colors = context.imanColors;

    final musafirSubtitle = musafirStatus.isMusafirActive
        ? 'Active • Qasr & Jamak guidance enabled'
        : musafirStatus.hasHomeBase && musafirStatus.distanceFromHomeKm != null
            ? '${musafirStatus.distanceFromHomeKm!.toStringAsFixed(1)} km from Home Base (${musafirStatus.thresholdKm.round()} km threshold)'
            : 'Home Base, Jamak windows & Qasr rakaat checklist';

    final packsSubtitle = travelPacks.isEmpty
        ? 'Pre-cache annual city schedules before flights'
        : '${travelPacks.length} destination pack${travelPacks.length == 1 ? '' : 's'} cached offline';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tools & Finders'),
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.tune_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.xxl,
        ),
        children: [
          Text(
            'TRAVEL & JOURNEY',
            style: AppTypography.sectionLabelStyle(color: colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.sm),
          _HairlineGroup(
            colors: colors,
            children: [
              _HubRow(
                icon: Icons.flight_takeoff_outlined,
                title: 'Traveller (Musafir) Mode',
                subtitle: musafirSubtitle,
                colors: colors,
                highlight: musafirStatus.isMusafirActive,
                onTap: () {
                  HapticFeedback.selectionClick();
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const MusafirModeScreen(),
                    ),
                  );
                },
              ),
              Divider(height: 1, color: colors.subtleBorder),
              _HubRow(
                icon: Icons.luggage_outlined,
                title: 'Offline Travel Packs',
                subtitle: packsSubtitle,
                colors: colors,
                onTap: () {
                  HapticFeedback.selectionClick();
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const OfflineTravelPacksScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),

          Text(
            'DAILY UTILITIES',
            style: AppTypography.sectionLabelStyle(color: colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.sm),
          _HairlineGroup(
            colors: colors,
            children: [
              _HubRow(
                icon: Icons.explore_outlined,
                title: 'Qibla Compass & Map Line',
                subtitle: 'Sensor dial, street-axis vector map & calibration',
                colors: colors,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const QiblaCompassScreen(),
                  ),
                ),
              ),
              Divider(height: 1, color: colors.subtleBorder),
              _HubRow(
                icon: Icons.calendar_month_outlined,
                title: 'Hijri Calendar & Birthday Calculator',
                subtitle: 'Sunnah fasts, +/- day offset & Hijri age',
                colors: colors,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const HijriCalendarScreen(),
                  ),
                ),
              ),
              Divider(height: 1, color: colors.subtleBorder),
              _HubRow(
                icon: Icons.bedtime_outlined,
                title: 'Dimmable Night Mode Clock',
                subtitle: 'Warm charcoal bedside clock with Qiyam/Fajr timer',
                colors: colors,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const NightClockScreen(),
                  ),
                ),
              ),
              Divider(height: 1, color: colors.subtleBorder),
              _HubRow(
                icon: Icons.notifications_none_rounded,
                title: 'Azan Alerts & Battery Readiness',
                subtitle: 'Quiet Mode, permissions & exact alarm checks',
                colors: colors,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const NotificationSettingsScreen(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),

          Text(
            'NEARBY QUICK FINDERS (MAPS HANDOFF)',
            style: AppTypography.sectionLabelStyle(color: colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.sm),
          _HairlineGroup(
            colors: colors,
            children: [
              _HubRow(
                icon: Icons.place_outlined,
                title: 'Find Nearby Masjids',
                subtitle: 'Using ${loc.label} coordinates',
                trailingIcon: Icons.open_in_new_rounded,
                colors: colors,
                onTap: () => MapsLauncherService.openNearbyMasjids(
                  latitude: loc.latitude,
                  longitude: loc.longitude,
                ),
              ),
              Divider(height: 1, color: colors.subtleBorder),
              _HubRow(
                icon: Icons.restaurant_outlined,
                title: 'Find Nearby Halal Eateries',
                subtitle: 'Zero in-app map SDK tracking',
                trailingIcon: Icons.open_in_new_rounded,
                colors: colors,
                onTap: () => MapsLauncherService.openNearbyHalalFood(
                  latitude: loc.latitude,
                  longitude: loc.longitude,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),

          Text(
            'DATA & TIMETABLES',
            style: AppTypography.sectionLabelStyle(color: colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.sm),
          _HairlineGroup(
            colors: colors,
            children: [
              SwitchListTile(
                title: Text(
                  'Show Weather on Prayer Timetable',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: colors.textPrimary,
                  ),
                ),
                subtitle: Text(
                  'Opt-in anonymous forecast (0.1° rounded)',
                  style: AppTypography.captionStyle(
                    color: colors.textSecondary,
                  ),
                ),
                value: settings.weatherEnabled,
                onChanged: (v) {
                  HapticFeedback.selectionClick();
                  ref.read(appSettingsProvider.notifier).setWeatherEnabled(v);
                },
              ),
              Divider(height: 1, color: colors.subtleBorder),
              _HubRow(
                icon: Icons.upload_file_outlined,
                title: 'Import Annual Regional Timetable JSON',
                subtitle:
                    'Load custom JAKIM / MUIS / KHEU / KEMENAG / FIANZ annual pack offline',
                colors: colors,
                onTap: () => _showImportTimetableDialog(context, ref),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _showImportTimetableDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final ctrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Import Regional Timetable JSON'),
        content: TextField(
          controller: ctrl,
          maxLines: 6,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            hintText: '{"officialSchedules": {"WLY01": {"2026-12-14": {...}}}}',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final raw = ctrl.text.trim();
              if (raw.isEmpty) return;
              try {
                final count = ref
                    .read(regionalTimetableServiceProvider)
                    .importCustomRegionalJson(raw);
                await ref
                    .read(preferencesStoreProvider)
                    .saveImportedRegionalJson(raw);
                await ref.read(annualCacheDbProvider).clearAll();
                ref.invalidate(annualCacheWarmupProvider);
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Imported $count official schedule day(s) into local cache.',
                      ),
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Invalid JSON: $e')),
                  );
                }
              }
            },
            child: const Text('Import'),
          ),
        ],
      ),
    );
  }
}

class _HairlineGroup extends StatelessWidget {
  final ImanThemeColors colors;
  final List<Widget> children;

  const _HairlineGroup({
    required this.colors,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: colors.cardSurface,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadii.lgAll,
        side: BorderSide(
          color: colors.subtleBorder,
          width: AppSpacing.hairlineWidth,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

class _HubRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final IconData trailingIcon;
  final ImanThemeColors colors;
  final bool highlight;
  final VoidCallback onTap;

  const _HubRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailingIcon = Icons.chevron_right_rounded,
    required this.colors,
    this.highlight = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: highlight ? colors.activeRowTint : Colors.transparent,
      child: ListTile(
        leading: Icon(icon, color: colors.accent),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: colors.textPrimary,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: AppTypography.captionStyle(color: colors.textSecondary),
        ),
        trailing: Icon(
          trailingIcon,
          size: 18,
          color: colors.textSecondary,
        ),
        onTap: onTap,
      ),
    );
  }
}
