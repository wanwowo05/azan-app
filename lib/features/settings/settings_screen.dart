import 'package:azan_app/core/theme/app_theme.dart';
import 'package:azan_app/core/theme/design_tokens.dart';
import 'package:azan_app/features/notifications/notification_settings_screen.dart';
import 'package:azan_app/features/settings/location_method_settings_screen.dart';
import 'package:azan_app/features/settings/theme_widget_settings_screen.dart';
import 'package:azan_app/state/app_providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Categorized editorial Settings Hub with Notification Health Check
/// and an explicit Privacy-First Local Vault.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final cacheWarmup = ref.watch(annualCacheWarmupProvider);
    final colors = context.imanColors;
    final matchedPalette = CuratedPalettes.tryById(settings.theme.presetId);
    final paletteLabel = matchedPalette?.name ?? 'Custom Palette';

    void openNotificationSettings() {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const NotificationSettingsScreen(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Settings',
          style: AppTypography.displayTitle(color: colors.textPrimary),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.xxl,
        ),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Text(
              'APPEARANCE & PRAYER ENGINE',
              style: AppTypography.sectionLabelStyle(color: colors.textSecondary),
            ),
          ),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.palette_outlined, color: colors.accent),
                  title: const Text('Theme, Widget & Dashboard Cards'),
                  subtitle: Text(
                    settings.theme.widgetTransparent
                        ? '$paletteLabel • Transparent widget (${(settings.theme.widgetOpacity * 100).round()}%)'
                        : '$paletteLabel • Matte synced widget',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.captionStyle(
                      color: colors.textSecondary,
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ThemeWidgetSettingsScreen(),
                      ),
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading:
                      Icon(Icons.location_on_outlined, color: colors.accent),
                  title: const Text('Location, Home Base & Method'),
                  subtitle: Text(
                    '${settings.location.label} • ${settings.calculationMethod.displayName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.captionStyle(
                      color: colors.textSecondary,
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const LocationMethodSettingsScreen(),
                      ),
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading:
                      Icon(Icons.notifications_outlined, color: colors.accent),
                  title: const Text('Azan, Audio & Reminders'),
                  subtitle: Text(
                    settings.notifications.masterEnabled
                        ? '${settings.notifications.muazzinVoice.displayName} • ${settings.notifications.preSolahLeadMinutes}m early'
                        : 'All notifications paused',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.captionStyle(
                      color: colors.textSecondary,
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    openNotificationSettings();
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Text(
              'NOTIFICATION HEALTH',
              style: AppTypography.sectionLabelStyle(color: colors.textSecondary),
            ),
          ),
          NotificationHealthCheckCard(
            onOpenAlertSettings: openNotificationSettings,
          ),
          const SizedBox(height: AppSpacing.lg),

          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Text(
              'PREFERENCES',
              style: AppTypography.sectionLabelStyle(color: colors.textSecondary),
            ),
          ),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('24-Hour Time Format'),
                  subtitle: Text(
                    'Use 13:14 instead of 1:14 PM',
                    style: AppTypography.captionStyle(
                      color: colors.textSecondary,
                    ),
                  ),
                  value: settings.use24HourFormat,
                  onChanged: (val) {
                    HapticFeedback.selectionClick();
                    ref
                        .read(appSettingsProvider.notifier)
                        .setUse24HourFormat(val);
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('Prayer-Hour Weather (Opt-In)'),
                  subtitle: Text(
                    'Anonymous Open-Meteo query rounded to 0.1° (~11 km). Off by default.',
                    style: AppTypography.captionStyle(
                      color: colors.textSecondary,
                    ),
                  ),
                  value: settings.weatherEnabled,
                  onChanged: (val) {
                    HapticFeedback.selectionClick();
                    ref
                        .read(appSettingsProvider.notifier)
                        .setWeatherEnabled(val);
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  title: const Text('Hijri Moon-Sighting Adjustment'),
                  subtitle: Text(
                    'Current offset: ${settings.hijriOffsetDays >= 0 ? '+${settings.hijriOffsetDays}' : settings.hijriOffsetDays} day(s)',
                    style: AppTypography.captionStyle(
                      color: colors.textSecondary,
                    ),
                  ),
                  trailing: DropdownButton<int>(
                    value: settings.hijriOffsetDays,
                    underline: const SizedBox.shrink(),
                    items: const [-2, -1, 0, 1, 2]
                        .map(
                          (d) => DropdownMenuItem<int>(
                            value: d,
                            child: Text(d >= 0 ? '+$d d' : '$d d'),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        HapticFeedback.selectionClick();
                        ref
                            .read(appSettingsProvider.notifier)
                            .setHijriOffsetDays(val);
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Text(
              'PRIVACY-FIRST LOCAL VAULT',
              style: AppTypography.sectionLabelStyle(color: colors.textSecondary),
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.verified_user_outlined,
                        color: colors.accent,
                        size: 20,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        'Strictly On-Device Storage',
                        style: AppTypography.prayerNameStyle(
                          color: colors.textPrimary,
                          isActive: true,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Zero ads, zero analytics, zero cloud accounts. All coordinates, preferences, bookmarks, and annual timetables stay strictly on this device.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colors.textSecondary,
                        ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    cacheWarmup.when(
                      data: (days) =>
                          'Offline annual SQLite cache ready: $days days stored locally.',
                      loading: () => 'Warming offline annual SQLite cache...',
                      error: (_, __) =>
                          'Using instant offline calculation fallback.',
                    ),
                    style: AppTypography.captionStyle(color: colors.accent)
                        .copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.download_outlined, size: 18),
                          label: const Text('Export JSON'),
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            final json = ref
                                .read(preferencesStoreProvider)
                                .exportBackupJson();
                            showDialog<void>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: const Text('Local Backup JSON'),
                                content: SizedBox(
                                  width: double.maxFinite,
                                  child: SingleChildScrollView(
                                    child: SelectableText(
                                      json,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontFamily: 'monospace',
                                      ),
                                    ),
                                  ),
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () async {
                                      await Clipboard.setData(
                                        ClipboardData(text: json),
                                      );
                                      if (ctx.mounted) Navigator.pop(ctx);
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Backup JSON copied to clipboard',
                                            ),
                                          ),
                                        );
                                      }
                                    },
                                    child: const Text('Copy'),
                                  ),
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx),
                                    child: const Text('Close'),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.delete_outline, size: 18),
                          label: const Text('Reset Vault'),
                          onPressed: () async {
                            HapticFeedback.selectionClick();
                            final confirmed = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: const Text('Reset Local Data?'),
                                content: const Text(
                                  'This clears all locally stored preferences, Quran bookmarks, Tasbih counts, travel packs, and cached timetables.',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx, false),
                                    child: const Text('Cancel'),
                                  ),
                                  FilledButton(
                                    onPressed: () => Navigator.pop(ctx, true),
                                    child: const Text('Reset'),
                                  ),
                                ],
                              ),
                            );
                            if (confirmed == true) {
                              await ref
                                  .read(preferencesStoreProvider)
                                  .wipeAllLocalData();
                              await ref
                                  .read(annualCacheDbProvider)
                                  .clearAll();
                              await ref
                                  .read(appSettingsProvider.notifier)
                                  .reloadFromStore();
                              ref.invalidate(travelPacksProvider);
                              ref.invalidate(notificationHealthProvider);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content:
                                        Text('Local vault reset to defaults'),
                                  ),
                                );
                              }
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
