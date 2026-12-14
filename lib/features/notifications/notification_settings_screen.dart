import 'package:azan_app/core/models/app_settings.dart';
import 'package:azan_app/core/models/prayer_models.dart';
import 'package:azan_app/core/theme/app_theme.dart';
import 'package:azan_app/core/theme/design_tokens.dart';
import 'package:azan_app/features/notifications/azan_audio_service.dart';
import 'package:azan_app/features/notifications/azan_notification_scheduler.dart';
import 'package:azan_app/state/app_providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

/// Editorial Notification Health Check panel powered by [notificationHealthProvider].
/// Shared between [SettingsScreen] and [NotificationSettingsScreen].
class NotificationHealthCheckCard extends ConsumerStatefulWidget {
  final VoidCallback? onOpenAlertSettings;
  final ValueChanged<int>? onQueueRefreshed;

  const NotificationHealthCheckCard({
    super.key,
    this.onOpenAlertSettings,
    this.onQueueRefreshed,
  });

  @override
  ConsumerState<NotificationHealthCheckCard> createState() =>
      _NotificationHealthCheckCardState();
}

class _NotificationHealthCheckCardState
    extends ConsumerState<NotificationHealthCheckCard> {
  bool _busy = false;

  Future<void> _requestPermissions() async {
    if (_busy) return;
    HapticFeedback.selectionClick();
    setState(() => _busy = true);
    try {
      final scheduler = ref.read(azanNotificationSchedulerProvider);
      final granted = await scheduler.requestPermissions();
      final settings = ref.read(appSettingsProvider);
      if (settings.notifications.masterEnabled) {
        final timetable = ref.read(regionalTimetableServiceProvider);
        final count = await scheduler.rescheduleRollingWindow(
          settings: settings,
          timetableService: timetable,
        );
        widget.onQueueRefreshed?.call(count);
      }
      ref.invalidate(notificationHealthProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              granted
                  ? 'Notification permissions verified'
                  : 'Allow notifications & exact alarms in system settings',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _refreshQueue() async {
    if (_busy) return;
    HapticFeedback.selectionClick();
    setState(() => _busy = true);
    try {
      final settings = ref.read(appSettingsProvider);
      final timetable = ref.read(regionalTimetableServiceProvider);
      await timetable.ensureLoaded();
      final count = await ref
          .read(azanNotificationSchedulerProvider)
          .rescheduleRollingWindow(
            settings: settings,
            timetableService: timetable,
          );
      widget.onQueueRefreshed?.call(count);
      ref.invalidate(notificationHealthProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              settings.notifications.masterEnabled
                  ? 'Refreshed offline queue ($count alerts scheduled)'
                  : 'Notifications are paused globally',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resumeFromQuietMode() async {
    if (_busy) return;
    HapticFeedback.selectionClick();
    setState(() => _busy = true);
    try {
      await ref.read(appSettingsProvider.notifier).clearQuietMode();
      final updated = ref.read(appSettingsProvider);
      final timetable = ref.read(regionalTimetableServiceProvider);
      final count = await ref
          .read(azanNotificationSchedulerProvider)
          .rescheduleRollingWindow(
            settings: updated,
            timetableService: timetable,
          );
      widget.onQueueRefreshed?.call(count);
      ref.invalidate(notificationHealthProvider);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final healthAsync = ref.watch(notificationHealthProvider);
    final colors = context.imanColors;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.health_and_safety_outlined,
                  color: colors.accent,
                  size: 20,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Notification Health Check',
                    style: AppTypography.prayerNameStyle(
                      color: colors.textPrimary,
                      isActive: true,
                    ),
                  ),
                ),
                healthAsync.when(
                  data: (status) => _HealthBadge(
                    label: status.isHealthy
                        ? 'Ready'
                        : (!status.masterEnabled ? 'Paused' : 'Check'),
                    isPositive: status.isHealthy,
                  ),
                  loading: () => const _HealthBadge(
                    label: 'Checking',
                    isPositive: false,
                  ),
                  error: (_, __) => const _HealthBadge(
                    label: 'Unavailable',
                    isPositive: false,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            healthAsync.when(
              loading: () => Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: Row(
                  children: [
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: colors.accent,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      'Inspecting permissions & offline queue...',
                      style: AppTypography.captionStyle(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              error: (_, __) => Text(
                'Unable to inspect local notification status on this platform.',
                style: AppTypography.captionStyle(color: colors.textSecondary),
              ),
              data: (status) {
                final timeFmt = DateFormat(
                  settings.use24HourFormat ? 'HH:mm' : 'h:mm a',
                );
                final quiet = settings.quietMode;
                final quietText = status.quietModeActive && quiet.until != null
                    ? '${quiet.label} until ${timeFmt.format(quiet.until!)} (${quiet.vibrateOnly ? 'Vibrate' : 'Silent'})'
                    : 'Off (Normal schedule)';

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _HealthMetricRow(
                      label: 'Alert Permission',
                      value: status.notificationsPermitted
                          ? 'Allowed'
                          : 'Disabled',
                      isGood: status.notificationsPermitted,
                    ),
                    const Divider(height: 1),
                    _HealthMetricRow(
                      label: 'Exact Alarms',
                      value: status.exactAlarmsPermitted
                          ? 'Ready'
                          : 'Restricted',
                      isGood: status.exactAlarmsPermitted,
                    ),
                    const Divider(height: 1),
                    _HealthMetricRow(
                      label: 'Offline Queue',
                      value: status.masterEnabled
                          ? '${status.queuedCount} queued'
                          : 'Paused',
                      isGood: status.masterEnabled && status.queuedCount > 0,
                    ),
                    const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.sm,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Quiet Mode',
                                  style: AppTypography.captionStyle(
                                    color: colors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  quietText,
                                  style: AppTypography.captionStyle(
                                    color: status.quietModeActive
                                        ? colors.accent
                                        : colors.textPrimary,
                                  ).copyWith(fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                          if (status.quietModeActive)
                            TextButton(
                              onPressed: _busy ? null : _resumeFromQuietMode,
                              child: const Text('Resume'),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: colors.bodyBackground,
                        borderRadius: AppRadii.mdAll,
                        border: Border.all(
                          color: colors.subtleBorder,
                          width: AppSpacing.hairlineWidth,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            status.batteryGuidanceSummary,
                            style: AppTypography.captionStyle(
                              color: colors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Battery guidance: Allow "Alarms & reminders" and set Battery usage to "Unrestricted" in App Info (Xiaomi, Samsung, Oppo, Pixel Doze).',
                            style: AppTypography.captionStyle(
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                OutlinedButton.icon(
                  onPressed: _busy ? null : _requestPermissions,
                  icon: const Icon(Icons.verified_user_outlined, size: 17),
                  label: const Text('Request Permissions'),
                ),
                OutlinedButton.icon(
                  onPressed: _busy ? null : _refreshQueue,
                  icon: const Icon(Icons.refresh_rounded, size: 17),
                  label: const Text('Refresh Queue'),
                ),
                if (widget.onOpenAlertSettings != null)
                  TextButton.icon(
                    onPressed: _busy
                        ? null
                        : () {
                            HapticFeedback.selectionClick();
                            widget.onOpenAlertSettings!();
                          },
                    icon: const Icon(Icons.tune_rounded, size: 17),
                    label: const Text('Open Alert Settings'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HealthBadge extends StatelessWidget {
  final String label;
  final bool isPositive;

  const _HealthBadge({
    required this.label,
    required this.isPositive,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.imanColors;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: isPositive ? colors.activeRowTint : colors.bodyBackground,
        borderRadius: AppRadii.smAll,
        border: Border.all(
          color: isPositive ? colors.accent.withAlpha(90) : colors.subtleBorder,
          width: AppSpacing.hairlineWidth,
        ),
      ),
      child: Text(
        label,
        style: AppTypography.captionStyle(
          color: isPositive ? colors.accent : colors.textSecondary,
        ).copyWith(fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _HealthMetricRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isGood;

  const _HealthMetricRow({
    required this.label,
    required this.value,
    required this.isGood,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.imanColors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTypography.captionStyle(color: colors.textSecondary),
            ),
          ),
          Text(
            value,
            style: AppTypography.captionStyle(
              color: isGood ? colors.textPrimary : colors.accent,
            ).copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

/// Azan Audio, Muazzin Voice, Pre-Solah Early Reminders, Sunnah Toggles,
/// and live Notification Health / Battery Optimization readiness guide.
class NotificationSettingsScreen extends ConsumerStatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  ConsumerState<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends ConsumerState<NotificationSettingsScreen> {
  int _queuedCount = 0;

  @override
  void initState() {
    super.initState();
    _refreshQueueCount();
  }

  Future<void> _refreshQueueCount() async {
    final count = await ref
        .read(azanNotificationSchedulerProvider)
        .pendingNotificationCount();
    if (mounted) setState(() => _queuedCount = count);
  }

  Future<void> _updatePrefs(NotificationPreferences next) async {
    HapticFeedback.selectionClick();
    await ref.read(appSettingsProvider.notifier).updateNotifications(next);
    final updated = ref.read(appSettingsProvider);
    final timetable = ref.read(regionalTimetableServiceProvider);
    final count = await ref
        .read(azanNotificationSchedulerProvider)
        .rescheduleRollingWindow(
          settings: updated,
          timetableService: timetable,
        );
    ref.invalidate(notificationHealthProvider);
    if (mounted) setState(() => _queuedCount = count);
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final prefs = settings.notifications;
    final colors = context.imanColors;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Azan, Audio & Reminders',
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
              'OFFLINE SCHEDULING',
              style: AppTypography.sectionLabelStyle(color: colors.textSecondary),
            ),
          ),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Offline Prayer Notifications'),
                  subtitle: Text(
                    prefs.masterEnabled
                        ? '$_queuedCount notifications queued locally (6-day rolling window)'
                        : 'Notifications paused',
                    style: AppTypography.captionStyle(
                      color: colors.textSecondary,
                    ),
                  ),
                  value: prefs.masterEnabled,
                  onChanged: (v) async {
                    if (v) {
                      await ref
                          .read(azanNotificationSchedulerProvider)
                          .requestPermissions();
                    }
                    await _updatePrefs(prefs.copyWith(masterEnabled: v));
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.notifications_active_outlined,
                    color: colors.accent,
                  ),
                  title: const Text('Send Test Notification'),
                  subtitle: Text(
                    'Verify offline channel & permissions',
                    style: AppTypography.captionStyle(
                      color: colors.textSecondary,
                    ),
                  ),
                  onTap: () async {
                    HapticFeedback.selectionClick();
                    await ref
                        .read(azanNotificationSchedulerProvider)
                        .requestPermissions();
                    await ref
                        .read(azanNotificationSchedulerProvider)
                        .sendTestNotification(
                          mode: PrayerSoundMode.shortAzan,
                          locationLabel: settings.location.label,
                        );
                    ref.invalidate(notificationHealthProvider);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Text(
              'RELIABILITY & QUIET STATUS',
              style: AppTypography.sectionLabelStyle(color: colors.textSecondary),
            ),
          ),
          NotificationHealthCheckCard(
            onQueueRefreshed: (count) {
              if (mounted) setState(() => _queuedCount = count);
            },
          ),
          const SizedBox(height: AppSpacing.lg),

          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Text(
              'MUAZZIN & ALERT AUDIO',
              style: AppTypography.sectionLabelStyle(color: colors.textSecondary),
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownButtonFormField<MuazzinVoice>(
                    initialValue: prefs.muazzinVoice,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      labelText: 'Muazzin Voice',
                    ),
                    items: MuazzinVoice.values
                        .map(
                          (v) => DropdownMenuItem(
                            value: v,
                            child: Text(v.displayName),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        _updatePrefs(prefs.copyWith(muazzinVoice: v));
                      }
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  DropdownButtonFormField<SubtleToneId>(
                    initialValue: prefs.subtleTone,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      labelText: 'Subtle Chime Tone',
                    ),
                    items: SubtleToneId.values
                        .map(
                          (t) => DropdownMenuItem(
                            value: t,
                            child: Text(t.displayName),
                          ),
                        )
                        .toList(),
                    onChanged: (t) {
                      if (t != null) {
                        _updatePrefs(prefs.copyWith(subtleTone: t));
                      }
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.play_arrow_rounded, size: 18),
                          label: const Text('Preview Azan'),
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            showModalBottomSheet<void>(
                              context: context,
                              builder: (_) => ForegroundAzanSheet(
                                prayer: PrayerWindow.fajr,
                                voice: prefs.muazzinVoice,
                                subtleTone: prefs.subtleTone,
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.music_note_outlined, size: 18),
                          label: const Text('Preview Tone'),
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            ref.read(azanAudioServiceProvider).playPreview(
                                  mode: PrayerSoundMode.subtleTone,
                                  voice: prefs.muazzinVoice,
                                  subtleTone: prefs.subtleTone,
                                );
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const Divider(height: 1),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Play Full Azan When App is Active'),
                    value: prefs.playFullAzanInForeground,
                    onChanged: (v) =>
                        _updatePrefs(prefs.copyWith(playFullAzanInForeground: v)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Text(
              'PRE-SOLAH EARLY REMINDERS',
              style: AppTypography.sectionLabelStyle(color: colors.textSecondary),
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Lead Time Before Prayer',
                    style: AppTypography.captionStyle(
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    children: [
                      for (final mins in const [5, 10, 15, 20, 30])
                        ChoiceChip(
                          label: Text('${mins}m'),
                          selected: prefs.preSolahLeadMinutes == mins,
                          onSelected: (_) => _updatePrefs(
                            prefs.copyWith(preSolahLeadMinutes: mins),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  for (final prayer in const [
                    PrayerWindow.fajr,
                    PrayerWindow.dhuhr,
                    PrayerWindow.asr,
                    PrayerWindow.maghrib,
                    PrayerWindow.isha,
                  ]) ...[
                    const Divider(height: 1),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('${prayer.displayName} Early Reminder'),
                      value: prefs.isPreSolahEnabled(prayer),
                      onChanged: (val) {
                        final map = Map<PrayerWindow, bool>.from(
                          prefs.preSolahReminderEnabled,
                        );
                        map[prayer] = val;
                        _updatePrefs(
                          prefs.copyWith(preSolahReminderEnabled: map),
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Text(
              'SUNNAH & FASTING ALERTS',
              style: AppTypography.sectionLabelStyle(color: colors.textSecondary),
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Column(
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Suhoor Alert'),
                    value: prefs.suhoorAlertEnabled,
                    onChanged: (v) =>
                        _updatePrefs(prefs.copyWith(suhoorAlertEnabled: v)),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Imsak Alert'),
                    value: prefs.imsakAlertEnabled,
                    onChanged: (v) =>
                        _updatePrefs(prefs.copyWith(imsakAlertEnabled: v)),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Shuruq (Sunrise) Alert'),
                    value: prefs.sunriseAlertEnabled,
                    onChanged: (v) =>
                        _updatePrefs(prefs.copyWith(sunriseAlertEnabled: v)),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Duha Window Alert'),
                    value: prefs.duhaAlertEnabled,
                    onChanged: (v) =>
                        _updatePrefs(prefs.copyWith(duhaAlertEnabled: v)),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Qiyam (Last Third of Night) Alert'),
                    value: prefs.qiyamAlertEnabled,
                    onChanged: (v) =>
                        _updatePrefs(prefs.copyWith(qiyamAlertEnabled: v)),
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
