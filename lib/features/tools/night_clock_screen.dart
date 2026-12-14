import 'package:azan_app/core/models/prayer_models.dart';
import 'package:azan_app/core/theme/design_tokens.dart';
import 'package:azan_app/state/app_providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

/// Dimmable warm-charcoal Night Mode bedside clock with vertical swipe dimming
/// and quiet countdown to Qiyam, Suhoor, or Fajr.
class NightClockScreen extends ConsumerStatefulWidget {
  const NightClockScreen({super.key});

  @override
  ConsumerState<NightClockScreen> createState() => _NightClockScreenState();
}

class _NightClockScreenState extends ConsumerState<NightClockScreen> {
  static const Color _nightCharcoal = Color(0xFF1A1816);
  static const Color _nightHairline = Color(0xFF332E29);

  double _brightness = 0.58;
  int _tintIndex = 0;

  static const List<({String name, Color color})> _tints = [
    (name: 'Amber', color: Color(0xFFD49B54)),
    (name: 'Sage', color: Color(0xFF7E9A78)),
    (name: 'Terracotta', color: Color(0xFFC96E4E)),
  ];

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final now = ref.watch(clockTickProvider).valueOrNull ?? DateTime.now();
    final todaySchedule = ref.watch(todayScheduleProvider);
    final tomorrowSchedule = ref.watch(tomorrowScheduleProvider);
    final hijri = ref.watch(todayHijriDateProvider);

    final baseTint = _tints[_tintIndex % _tints.length].color;
    final fg = baseTint.withAlpha((_brightness * 255).round().clamp(24, 255));
    final secFg = fg.withAlpha((_brightness * 185).round().clamp(18, 220));
    final hairline = _nightHairline.withAlpha(
      (_brightness * 220).round().clamp(40, 220),
    );

    final targetWindow = _nextNightOrPrayer(now, todaySchedule, tomorrowSchedule);
    final timeFmt = DateFormat(settings.use24HourFormat ? 'HH:mm' : 'h:mm a');

    return Scaffold(
      backgroundColor: _nightCharcoal,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onVerticalDragUpdate: (details) {
          setState(() {
            _brightness =
                (_brightness - details.delta.dy / 320.0).clamp(0.08, 1.0);
          });
        },
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      icon: Icon(Icons.close_rounded, color: secFg),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    const Spacer(),
                    InkWell(
                      borderRadius: AppRadii.mdAll,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(
                          () => _tintIndex = (_tintIndex + 1) % _tints.length,
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.xs,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: AppRadii.mdAll,
                          border: Border.all(
                            color: hairline,
                            width: AppSpacing.hairlineWidth,
                          ),
                        ),
                        child: Text(
                          _tints[_tintIndex].name,
                          style: AppTypography.captionStyle(color: secFg),
                        ),
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                Text(
                  timeFmt.format(now),
                  style: TextStyle(
                    color: fg,
                    fontSize: 72,
                    fontWeight: FontWeight.w300,
                    letterSpacing: -1.5,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  hijri.formatLong(),
                  style: AppTypography.displayTitle(color: secFg).copyWith(
                    fontSize: 17,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Container(
                  width: 96,
                  height: AppSpacing.hairlineWidth,
                  color: hairline,
                ),
                const SizedBox(height: AppSpacing.lg),
                if (targetWindow != null)
                  Text(
                    '${targetWindow.$1} in ${_formatShortDuration(targetWindow.$2.difference(now))}',
                    style: AppTypography.captionStyle(color: secFg).copyWith(
                      fontSize: 15,
                    ),
                  ),
                const Spacer(),
                Row(
                  children: [
                    Icon(Icons.brightness_low_rounded, size: 18, color: secFg),
                    Expanded(
                      child: Slider(
                        value: _brightness,
                        min: 0.08,
                        max: 1.0,
                        activeColor: fg,
                        inactiveColor: fg.withAlpha(45),
                        onChanged: (v) => setState(() => _brightness = v),
                      ),
                    ),
                    Icon(Icons.brightness_high_rounded, size: 18, color: secFg),
                  ],
                ),
                Text(
                  'Drag vertically anywhere to dim',
                  style: AppTypography.captionStyle(color: secFg),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  (String, DateTime)? _nextNightOrPrayer(
    DateTime now,
    DailyPrayerSchedule today,
    DailyPrayerSchedule tomorrow,
  ) {
    for (final w in const [
      PrayerWindow.qiyam,
      PrayerWindow.suhoor,
      PrayerWindow.fajr,
      PrayerWindow.dhuhr,
      PrayerWindow.asr,
      PrayerWindow.maghrib,
      PrayerWindow.isha,
    ]) {
      final t = today.timeOf(w);
      if (t != null && t.isAfter(now)) return (w.displayName, t);
    }
    final tomFajr = tomorrow.timeOf(PrayerWindow.fajr);
    if (tomFajr != null) return ('Fajr', tomFajr);
    return null;
  }

  String _formatShortDuration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes % 60;
    return '${h}h ${m}m';
  }
}
