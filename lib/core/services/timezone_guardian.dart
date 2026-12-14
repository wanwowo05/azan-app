import 'package:azan_app/core/storage/local_preferences_store.dart';
import 'package:timezone/timezone.dart' as tz;

/// Guards against travel, DST transitions, and device timezone changes.
class TimezoneGuardian {
  /// Synchronizes `tz.local` with the device's current UTC offset/timezone
  /// and returns `true` if a timezone change occurred since the last check.
  static Future<bool> syncAndDetectChange(LocalPreferencesStore store) async {
    final now = DateTime.now();
    final currentOffsetMin = now.timeZoneOffset.inMinutes;
    final currentName = now.timeZoneName;

    configureTzLocal(
      offsetMinutes: currentOffsetMin,
      preferredZoneName: currentName,
    );

    final prevOffset = store.loadLastTimezoneOffsetMinutes();
    final prevName = store.loadLastTimezoneName();
    await store.saveLastTimezoneSnapshot(currentOffsetMin, currentName);

    if (prevOffset == null) return false;
    return prevOffset != currentOffsetMin || prevName != currentName;
  }

  /// Safely sets `tz.local` from an IANA name or matches by current UTC offset.
  static void configureTzLocal({
    required int offsetMinutes,
    String? preferredZoneName,
  }) {
    if (tz.timeZoneDatabase.locations.isEmpty) return;

    if (preferredZoneName != null &&
        tz.timeZoneDatabase.locations.containsKey(preferredZoneName)) {
      tz.setLocalLocation(tz.getLocation(preferredZoneName));
      return;
    }

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    for (final loc in tz.timeZoneDatabase.locations.values) {
      final zone = loc.timeZone(nowMs);
      if (zone.offset == offsetMinutes * 60 * 1000) {
        tz.setLocalLocation(loc);
        return;
      }
    }

    tz.setLocalLocation(tz.UTC);
  }
}
