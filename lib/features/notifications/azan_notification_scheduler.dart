import 'package:azan_app/core/models/app_settings.dart';
import 'package:azan_app/core/models/prayer_models.dart';
import 'package:azan_app/core/models/travel_models.dart';
import 'package:azan_app/core/storage/regional_timetable_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:timezone/timezone.dart' as tz;

/// Diagnostic snapshot of local notification permissions, queue, and quiet state.
class NotificationHealthStatus {
  final bool notificationsPermitted;
  final bool exactAlarmsPermitted;
  final int queuedCount;
  final bool masterEnabled;
  final bool quietModeActive;
  final String batteryGuidanceSummary;

  const NotificationHealthStatus({
    required this.notificationsPermitted,
    required this.exactAlarmsPermitted,
    required this.queuedCount,
    required this.masterEnabled,
    required this.quietModeActive,
    required this.batteryGuidanceSummary,
  });

  bool get isHealthy =>
      masterEnabled &&
      notificationsPermitted &&
      exactAlarmsPermitted &&
      queuedCount > 0;
}

/// Schedules offline local prayer, pre-solah, and Sunnah alerts ahead of time.
/// Caps queued alarms at [maxQueuedNotifications] (56) to respect iOS's 64-item limit.
class AzanNotificationScheduler {
  static const int maxQueuedNotifications = 56;
  static const int rollingDaysAhead = 6;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> initialize({
    void Function(NotificationResponse)? onNotificationTap,
  }) async {
    if (_initialized) return;
    try {
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinInit = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const settings = InitializationSettings(
        android: androidInit,
        iOS: darwinInit,
        macOS: darwinInit,
      );
      await _plugin.initialize(
        settings,
        onDidReceiveNotificationResponse: onNotificationTap,
      );
      _initialized = true;
    } catch (_) {
      // Safe no-op in widget tests or unsupported desktop environments.
    }
  }

  Future<bool> requestPermissions() async {
    await initialize();
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      final aOk = await android?.requestNotificationsPermission() ?? true;
      await android?.requestExactAlarmsPermission();
      final iOk = await ios?.requestPermissions(
            alert: true,
            badge: false,
            sound: true,
          ) ??
          true;
      return aOk && iOk;
    } catch (_) {
      return false;
    }
  }

  /// Cancels stale local notifications and schedules a rolling 6-day offline batch.
  Future<int> rescheduleRollingWindow({
    required AppSettings settings,
    required RegionalTimetableService timetableService,
    DateTime? nowOverride,
  }) async {
    await initialize();
    try {
      await _plugin.cancelAll();
    } catch (_) {
      return 0;
    }

    final prefs = settings.notifications;
    if (!prefs.masterEnabled) return 0;

    final now = nowOverride ?? DateTime.now();
    final quietMode = settings.quietMode;
    var queued = 0;
    var nextId = 1000;

    for (var dayOffset = 0; dayOffset < rollingDaysAhead; dayOffset++) {
      if (queued >= maxQueuedNotifications) break;
      final date = DateTime(now.year, now.month, now.day)
          .add(Duration(days: dayOffset));
      final schedule = timetableService.resolveSchedule(
        date: date,
        settings: settings,
      );

      // 1. Obligatory prayers + Pre-Solah reminders
      for (final prayer in const [
        PrayerWindow.fajr,
        PrayerWindow.dhuhr,
        PrayerWindow.asr,
        PrayerWindow.maghrib,
        PrayerWindow.isha,
      ]) {
        if (queued >= maxQueuedNotifications) break;
        final time = schedule.timeOf(prayer);
        if (time == null) continue;

        final soundMode = _effectiveSoundMode(
          configured: prefs.modeFor(prayer),
          scheduledAt: time,
          quietMode: quietMode,
          now: now,
        );
        if (soundMode != PrayerSoundMode.silent && time.isAfter(now)) {
          await _scheduleSingle(
            id: nextId++,
            when: time,
            title: '${prayer.displayName} • ${settings.location.label}',
            body: 'It is time for ${prayer.displayName} prayer.',
            soundMode: soundMode,
            payload: 'prayer:${prayer.name}',
          );
          queued++;
        }

        if (queued < maxQueuedNotifications &&
            prefs.isPreSolahEnabled(prayer) &&
            prefs.preSolahLeadMinutes > 0) {
          final preTime =
              time.subtract(Duration(minutes: prefs.preSolahLeadMinutes));
          final preMode = _effectiveSoundMode(
            configured: PrayerSoundMode.subtleTone,
            scheduledAt: preTime,
            quietMode: quietMode,
            now: now,
          );
          if (preMode != PrayerSoundMode.silent && preTime.isAfter(now)) {
            await _scheduleSingle(
              id: nextId++,
              when: preTime,
              title:
                  '${prayer.displayName} in ${prefs.preSolahLeadMinutes} minutes',
              body: 'Prepare for ${prayer.displayName} • ${settings.location.label}',
              soundMode: preMode,
              payload: 'pre:${prayer.name}',
            );
            queued++;
          }
        }
      }

      // 2. Optional Sunnah / Fasting alerts
      final sunnahToggles = <(PrayerWindow, bool, String)>[
        (
          PrayerWindow.suhoor,
          prefs.suhoorAlertEnabled,
          'Pre-dawn Suhoor window',
        ),
        (
          PrayerWindow.imsak,
          prefs.imsakAlertEnabled,
          'Imsak caution window before Fajr',
        ),
        (
          PrayerWindow.sunrise,
          prefs.sunriseAlertEnabled,
          'Shuruq (Sunrise) — Fajr window ends',
        ),
        (
          PrayerWindow.duha,
          prefs.duhaAlertEnabled,
          'Duha Sunnah prayer window has begun',
        ),
        (
          PrayerWindow.qiyam,
          prefs.qiyamAlertEnabled,
          'Last third of the night (Qiyamul Lail)',
        ),
      ];

      for (final entry in sunnahToggles) {
        if (queued >= maxQueuedNotifications) break;
        final (window, enabled, body) = entry;
        if (!enabled) continue;
        final t = schedule.timeOf(window);
        if (t == null) continue;
        final sunnahMode = _effectiveSoundMode(
          configured: PrayerSoundMode.subtleTone,
          scheduledAt: t,
          quietMode: quietMode,
          now: now,
        );
        if (sunnahMode != PrayerSoundMode.silent && t.isAfter(now)) {
          await _scheduleSingle(
            id: nextId++,
            when: t,
            title: '${window.displayName} • ${settings.location.label}',
            body: body,
            soundMode: sunnahMode,
            payload: 'sunnah:${window.name}',
          );
          queued++;
        }
      }
    }

    return queued;
  }

  PrayerSoundMode _effectiveSoundMode({
    required PrayerSoundMode configured,
    required DateTime scheduledAt,
    required QuietModeState quietMode,
    required DateTime now,
  }) {
    if (configured == PrayerSoundMode.silent) return PrayerSoundMode.silent;
    if (quietMode.isActiveAt(now) && scheduledAt.isBefore(quietMode.until!)) {
      return quietMode.vibrateOnly
          ? PrayerSoundMode.vibrateOnly
          : PrayerSoundMode.silent;
    }
    return configured;
  }

  Future<void> _scheduleSingle({
    required int id,
    required DateTime when,
    required String title,
    required String body,
    required PrayerSoundMode soundMode,
    required String payload,
  }) async {
    try {
      final tzDate = tz.TZDateTime.from(when, tz.local);
      final details = _buildDetails(soundMode);
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        tzDate,
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: payload,
      );
    } catch (_) {
      // Guard against unsupported platforms or expired exact-alarm edge cases.
    }
  }

  Future<void> sendTestNotification({
    required PrayerSoundMode mode,
    required String locationLabel,
  }) async {
    await initialize();
    try {
      await _plugin.show(
        999,
        'Azan Test • $locationLabel',
        'Offline notification channel (${mode.displayName}) is active.',
        _buildDetails(mode),
        payload: 'test',
      );
    } catch (_) {}
  }

  Future<int> pendingNotificationCount() async {
    await initialize();
    try {
      final list = await _plugin.pendingNotificationRequests();
      return list.length;
    } catch (_) {
      return 0;
    }
  }

  /// Inspects notification permissions, exact-alarm capability, queued count,
  /// and active Quiet Mode to provide actionable battery & reliability guidance.
  Future<NotificationHealthStatus> checkNotificationHealth({
    required AppSettings settings,
    DateTime? nowOverride,
  }) async {
    await initialize();
    final now = nowOverride ?? DateTime.now();
    final masterEnabled = settings.notifications.masterEnabled;
    final quietActive = settings.quietMode.isActiveAt(now);
    final queuedCount = await pendingNotificationCount();

    var notificationsPermitted = true;
    var exactAlarmsPermitted = true;

    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      if (android != null) {
        notificationsPermitted =
            await android.areNotificationsEnabled() ?? true;
        exactAlarmsPermitted =
            await android.canScheduleExactNotifications() ?? true;
      } else if (ios != null) {
        final opts = await ios.checkPermissions();
        notificationsPermitted = opts?.isEnabled ?? true;
      }
    } catch (_) {
      // Safe fallback in widget tests or desktop platforms.
    }

    final String summary;
    if (!masterEnabled) {
      summary =
          'Prayer alerts are paused globally. Enable notifications to queue upcoming prayers.';
    } else if (!notificationsPermitted) {
      summary =
          'Notification permission is disabled in system settings. Enable alerts to hear Azan.';
    } else if (!exactAlarmsPermitted) {
      summary =
          'Exact alarm scheduling is restricted. Allow Alarms & Reminders and set Battery to Unrestricted.';
    } else if (quietActive) {
      final untilFmt = DateFormat(settings.use24HourFormat ? 'HH:mm' : 'h:mm a')
          .format(settings.quietMode.until!);
      summary =
          'Quiet Mode active until $untilFmt; upcoming alerts are softened without changing saved modes.';
    } else if (queuedCount == 0) {
      summary =
          'No alerts are currently queued. Tap Reschedule to refresh the 6-day offline queue.';
    } else {
      summary =
          'Exact alarms active ($queuedCount queued). Keep battery optimization unrestricted for timely Azan.';
    }

    return NotificationHealthStatus(
      notificationsPermitted: notificationsPermitted,
      exactAlarmsPermitted: exactAlarmsPermitted,
      queuedCount: queuedCount,
      masterEnabled: masterEnabled,
      quietModeActive: quietActive,
      batteryGuidanceSummary: summary,
    );
  }

  NotificationDetails _buildDetails(PrayerSoundMode mode) {
    final playSound = mode != PrayerSoundMode.vibrateOnly &&
        mode != PrayerSoundMode.silent;
    final channelId = 'azan_channel_${mode.name}';
    final channelName = 'Prayer Alerts (${mode.displayName})';

    return NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: 'Offline scheduled prayer and Sunnah reminders.',
        importance: Importance.high,
        priority: Priority.high,
        playSound: playSound,
        enableVibration: mode != PrayerSoundMode.silent,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentSound: playSound,
      ),
    );
  }
}

final azanNotificationSchedulerProvider =
    Provider<AzanNotificationScheduler>((ref) {
  return AzanNotificationScheduler();
});
