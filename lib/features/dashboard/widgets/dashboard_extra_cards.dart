import 'package:azan_app/core/calculations/hijri_calculator.dart';
import 'package:azan_app/core/models/app_settings.dart';
import 'package:azan_app/core/models/prayer_models.dart';
import 'package:azan_app/core/services/maps_launcher_service.dart';
import 'package:azan_app/core/storage/local_preferences_store.dart';
import 'package:azan_app/core/theme/app_theme.dart';
import 'package:azan_app/core/theme/design_tokens.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

/// Editorial list summarizing today's Sunnah & fasting windows (Suhoor, Imsak, Duha, Qiyam).
class SunnahWindowsSummaryCard extends StatelessWidget {
  final AppSettings settings;
  final DailyPrayerSchedule schedule;

  const SunnahWindowsSummaryCard({
    super.key,
    required this.settings,
    required this.schedule,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.imanColors;
    final fmt = DateFormat(settings.use24HourFormat ? 'HH:mm' : 'h:mm a');
    const items = [
      PrayerWindow.suhoor,
      PrayerWindow.imsak,
      PrayerWindow.ishraq,
      PrayerWindow.duha,
      PrayerWindow.qiyam,
    ];

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Text(
              'SUNNAH & FASTING WINDOWS',
              style: AppTypography.sectionLabelStyle(
                color: colors.textSecondary,
              ),
            ),
          ),
          Divider(
            height: 1,
            thickness: AppSpacing.hairlineWidth,
            color: colors.subtleBorder,
          ),
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                thickness: AppSpacing.hairlineWidth,
                indent: 16,
                endIndent: 16,
                color: colors.subtleBorder,
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      items[i].displayName,
                      style: AppTypography.prayerNameStyle(
                        color: colors.textPrimary,
                      ).copyWith(fontSize: 15),
                    ),
                  ),
                  Text(
                    schedule.timeOf(items[i]) != null
                        ? fmt.format(schedule.timeOf(items[i])!)
                        : '--:--',
                    style: AppTypography.prayerTimeStyle(
                      color: colors.textSecondary,
                    ).copyWith(fontSize: 14.5),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Curated daily dzikr card rotated locally by day-of-year (no network needed).
class DailyDzikrCard extends StatelessWidget {
  final DateTime date;
  final VoidCallback onOpenWorship;

  const DailyDzikrCard({
    super.key,
    required this.date,
    required this.onOpenWorship,
  });

  static const List<({String arabic, String translit, String translation})>
      _dailyQuotes = [
    (
      arabic: 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ ، سُبْحَانَ اللَّهِ الْعَظِيمِ',
      translit: 'SubhanAllahi wa bihamdihi, SubhanAllahil-Azim',
      translation:
          'Glory be to Allah and praise Him; Glory be to Allah the Supreme.',
    ),
    (
      arabic: 'لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ',
      translit: 'La hawla wa la quwwata illa billah',
      translation: 'There is no might nor power except through Allah.',
    ),
    (
      arabic: 'حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ',
      translit: 'HasbunAllahu wa ni\'mal-Wakil',
      translation:
          'Allah is sufficient for us, and He is the best Disposer of affairs.',
    ),
    (
      arabic: 'أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ وَأَتُوبُ إِلَيْهِ',
      translit: 'Astaghfirullahal-Azim wa atubu ilayh',
      translation:
          'I seek forgiveness from Allah the Almighty and repent to Him.',
    ),
    (
      arabic: 'اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ وَعَلَى آلِ مُحَمَّدٍ',
      translit: 'Allahumma salli \'ala Muhammad wa \'ala ali Muhammad',
      translation:
          'O Allah, send peace and blessings upon Muhammad and his family.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final dayIndex = date.difference(DateTime(date.year, 1, 1)).inDays;
    final item = _dailyQuotes[dayIndex % _dailyQuotes.length];
    final colors = context.imanColors;

    return Card(
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onOpenWorship();
        },
        borderRadius: AppRadii.lgAll,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text(
                    'DAILY DZIKR',
                    style: AppTypography.sectionLabelStyle(
                      color: colors.textSecondary,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 13,
                    color: colors.accent,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                item.arabic,
                textAlign: TextAlign.right,
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontSize: 21,
                  height: 1.65,
                  fontWeight: FontWeight.w500,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              Divider(
                height: 1,
                thickness: AppSpacing.hairlineWidth,
                color: colors.subtleBorder,
              ),
              const SizedBox(height: 10),
              Text(
                item.translit,
                style: TextStyle(
                  fontSize: 13,
                  color: colors.accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                item.translation,
                style: AppTypography.captionStyle(
                  color: colors.textSecondary,
                ).copyWith(fontSize: 13, height: 1.45),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Hijri & Sunnah/Prohibited Fasting status card.
class HijriFastingCard extends StatelessWidget {
  final DateTime date;
  final int hijriOffsetDays;
  final VoidCallback onOpenHijriCalendar;

  const HijriFastingCard({
    super.key,
    required this.date,
    required this.hijriOffsetDays,
    required this.onOpenHijriCalendar,
  });

  @override
  Widget build(BuildContext context) {
    final hijri = HijriCalculator.fromGregorian(
      date,
      offsetDays: hijriOffsetDays,
    );
    final fasting = HijriCalculator.evaluateFastingDay(
      date,
      offsetDays: hijriOffsetDays,
    );
    final colors = context.imanColors;

    return Card(
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onOpenHijriCalendar();
        },
        borderRadius: AppRadii.lgAll,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'HIJRI & FASTING',
                    style: AppTypography.sectionLabelStyle(
                      color: colors.textSecondary,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    hijri.arabicMonthName,
                    style: TextStyle(
                      color: colors.accent,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                hijri.formatLong(),
                style: AppTypography.displayTitle(
                  color: colors.textPrimary,
                ).copyWith(fontSize: 18),
              ),
              const SizedBox(height: 8),
              if (fasting.hasNotice)
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final badge in fasting.badges)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: fasting.category == FastingCategory.prohibited
                              ? Theme.of(context).colorScheme.errorContainer
                              : colors.activeRowTint,
                          borderRadius: AppRadii.smAll,
                          border: Border.all(
                            color: fasting.category ==
                                    FastingCategory.prohibited
                                ? Theme.of(context).colorScheme.error
                                : colors.accent.withAlpha(90),
                            width: AppSpacing.hairlineWidth,
                          ),
                        ),
                        child: Text(
                          badge,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: fasting.category ==
                                    FastingCategory.prohibited
                                ? Theme.of(context)
                                    .colorScheme
                                    .onErrorContainer
                                : colors.accent,
                          ),
                        ),
                      ),
                  ],
                )
              else
                Text(
                  'No special Sunnah fast today · Tap for monthly calendar & age calculator',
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
}

/// Global Al-Quran Last Read bookmark card.
class QuranLastReadCard extends StatelessWidget {
  final QuranLastRead? lastRead;
  final VoidCallback onResumeQuran;

  const QuranLastReadCard({
    super.key,
    required this.lastRead,
    required this.onResumeQuran,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.imanColors;
    return Card(
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onResumeQuran();
        },
        borderRadius: AppRadii.lgAll,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: colors.activeRowTint,
                  borderRadius: AppRadii.mdAll,
                  border: Border.all(
                    color: colors.subtleBorder,
                    width: AppSpacing.hairlineWidth,
                  ),
                ),
                child: Icon(
                  Icons.menu_book_outlined,
                  color: colors.accent,
                  size: 19,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lastRead != null
                          ? 'Continue ${lastRead!.surahName}'
                          : 'Open Al-Quran Offline',
                      style: AppTypography.prayerNameStyle(
                        color: colors.textPrimary,
                        isActive: true,
                      ).copyWith(fontSize: 15.5),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      lastRead != null
                          ? 'Surah ${lastRead!.surahNumber} · Ayah ${lastRead!.ayahNumber}'
                          : '114 surahs indexed with offline Arabic & translations',
                      style: AppTypography.captionStyle(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: colors.accent),
            ],
          ),
        ),
      ),
    );
  }
}

/// Editorial one-tap utilities bar separated by 1px vertical hairlines.
class QuickActionsCard extends StatelessWidget {
  final double latitude;
  final double longitude;
  final VoidCallback onOpenQibla;
  final VoidCallback onOpenTasbih;

  const QuickActionsCard({
    super.key,
    required this.latitude,
    required this.longitude,
    required this.onOpenQibla,
    required this.onOpenTasbih,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.imanColors;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          children: [
            _ActionTile(
              icon: Icons.explore_outlined,
              label: 'Qibla',
              onTap: onOpenQibla,
            ),
            VerticalDivider(
              width: 1,
              thickness: AppSpacing.hairlineWidth,
              color: colors.subtleBorder,
            ),
            _ActionTile(
              icon: Icons.touch_app_outlined,
              label: 'Tasbih',
              onTap: onOpenTasbih,
            ),
            VerticalDivider(
              width: 1,
              thickness: AppSpacing.hairlineWidth,
              color: colors.subtleBorder,
            ),
            _ActionTile(
              icon: Icons.mosque_outlined,
              label: 'Masjids',
              onTap: () => MapsLauncherService.openNearbyMasjids(
                latitude: latitude,
                longitude: longitude,
              ),
            ),
            VerticalDivider(
              width: 1,
              thickness: AppSpacing.hairlineWidth,
              color: colors.subtleBorder,
            ),
            _ActionTile(
              icon: Icons.restaurant_outlined,
              label: 'Halal',
              onTap: () => MapsLauncherService.openNearbyHalalFood(
                latitude: latitude,
                longitude: longitude,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.imanColors;
    return Expanded(
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: colors.accent, size: 20),
              const SizedBox(height: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: colors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
