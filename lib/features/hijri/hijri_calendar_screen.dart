import 'package:azan_app/core/calculations/hijri_calculator.dart';
import 'package:azan_app/core/theme/app_theme.dart';
import 'package:azan_app/core/theme/design_tokens.dart';
import 'package:azan_app/state/app_providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

/// Monthly Hijri/Gregorian calendar with +/- day adjustment, Sunnah/prohibited
/// fasting badges, and an offline Hijri Birthday & Exact Hijri Age Calculator.
class HijriCalendarScreen extends ConsumerStatefulWidget {
  const HijriCalendarScreen({super.key});

  @override
  ConsumerState<HijriCalendarScreen> createState() =>
      _HijriCalendarScreenState();
}

class _HijriCalendarScreenState extends ConsumerState<HijriCalendarScreen> {
  late DateTime _focusedMonth;
  DateTime? _birthDate;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _focusedMonth = DateTime(now.year, now.month, 1);
    _birthDate = DateTime(1995, 6, 15);
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final offsetDays = settings.hijriOffsetDays;
    final colors = context.imanColors;

    final daysInMonth =
        DateUtils.getDaysInMonth(_focusedMonth.year, _focusedMonth.month);
    final firstWeekday = _focusedMonth.weekday; // 1=Mon..7=Sun
    final leadingBlanks = firstWeekday - 1;

    final fastingHighlights = <(DateTime, HijriDate, FastingDayInfo)>[];
    for (var d = 1; d <= daysInMonth; d++) {
      final date = DateTime(_focusedMonth.year, _focusedMonth.month, d);
      final info =
          HijriCalculator.evaluateFastingDay(date, offsetDays: offsetDays);
      if (info.hasNotice) {
        fastingHighlights.add((
          date,
          HijriCalculator.fromGregorian(date, offsetDays: offsetDays),
          info,
        ));
      }
    }

    final today = DateTime.now();
    final ageReport = _birthDate != null
        ? HijriCalculator.calculateHijriBirthdayAndAge(
            birthDate: _birthDate!,
            today: today,
            offsetDays: offsetDays,
          )
        : null;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Hijri Calendar & Tools'),
          bottom: TabBar(
            indicatorColor: colors.accent,
            labelColor: colors.accent,
            unselectedLabelColor: colors.textSecondary,
            dividerColor: colors.subtleBorder,
            tabs: const [
              Tab(text: 'Calendar & Fasting'),
              Tab(text: 'Hijri Age Calculator'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // Tab 1: Monthly Calendar + Adjustment + Fasting List
            ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.xxl,
              ),
              children: [
                // Manual Hijri Offset Control
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  decoration: BoxDecoration(
                    color: colors.cardSurface,
                    borderRadius: AppRadii.lgAll,
                    border: Border.all(
                      color: colors.subtleBorder,
                      width: AppSpacing.hairlineWidth,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Moon-Sighting Adjustment',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                      SegmentedButton<int>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(value: -1, label: Text('-1')),
                          ButtonSegment(value: 0, label: Text('0')),
                          ButtonSegment(value: 1, label: Text('+1')),
                        ],
                        selected: {
                          offsetDays.clamp(-1, 1),
                        },
                        onSelectionChanged: (sel) {
                          HapticFeedback.selectionClick();
                          ref
                              .read(appSettingsProvider.notifier)
                              .setHijriOffsetDays(sel.first);
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // Calendar Sheet
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: colors.cardSurface,
                    borderRadius: AppRadii.lgAll,
                    border: Border.all(
                      color: colors.subtleBorder,
                      width: AppSpacing.hairlineWidth,
                    ),
                  ),
                  child: Column(
                    children: [
                      // Month Scrubber
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.chevron_left_rounded),
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              setState(() {
                                _focusedMonth = DateTime(
                                  _focusedMonth.year,
                                  _focusedMonth.month - 1,
                                  1,
                                );
                              });
                            },
                          ),
                          Expanded(
                            child: Column(
                              children: [
                                Text(
                                  DateFormat('MMMM yyyy').format(_focusedMonth),
                                  style: AppTypography.displayTitle(
                                    color: colors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  HijriCalculator.fromGregorian(
                                    DateTime(
                                      _focusedMonth.year,
                                      _focusedMonth.month,
                                      15,
                                    ),
                                    offsetDays: offsetDays,
                                  ).monthName,
                                  style: AppTypography.captionStyle(
                                    color: colors.accent,
                                  ).copyWith(fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.chevron_right_rounded),
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              setState(() {
                                _focusedMonth = DateTime(
                                  _focusedMonth.year,
                                  _focusedMonth.month + 1,
                                  1,
                                );
                              });
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Divider(height: 1, color: colors.subtleBorder),
                      const SizedBox(height: AppSpacing.sm),

                      // Weekday headers
                      Row(
                        children: const ['M', 'T', 'W', 'T', 'F', 'S', 'S']
                            .map((w) => Expanded(
                                  child: Center(
                                    child: Text(
                                      w,
                                      style: AppTypography.sectionLabelStyle(
                                        color: colors.textSecondary,
                                      ),
                                    ),
                                  ),
                                ))
                            .toList(),
                      ),
                      const SizedBox(height: AppSpacing.xs),

                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 7,
                          childAspectRatio: 0.92,
                        ),
                        itemCount: leadingBlanks + daysInMonth,
                        itemBuilder: (context, idx) {
                          if (idx < leadingBlanks) {
                            return const SizedBox.shrink();
                          }
                          final day = idx - leadingBlanks + 1;
                          final date = DateTime(
                            _focusedMonth.year,
                            _focusedMonth.month,
                            day,
                          );
                          final hijri = HijriCalculator.fromGregorian(
                            date,
                            offsetDays: offsetDays,
                          );
                          final fast = HijriCalculator.evaluateFastingDay(
                            date,
                            offsetDays: offsetDays,
                          );
                          final isToday = date.year == today.year &&
                              date.month == today.month &&
                              date.day == today.day;

                          Color? dotColor;
                          if (fast.category == FastingCategory.prohibited) {
                            dotColor = Theme.of(context).colorScheme.error;
                          } else if (fast.category ==
                              FastingCategory.obligatoryRamadan) {
                            dotColor = const Color(0xFFC48628);
                          } else if (fast.category ==
                              FastingCategory.sunnahRecommended) {
                            dotColor = colors.accent;
                          }

                          return Container(
                            margin: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              color: isToday
                                  ? colors.activeRowTint
                                  : Colors.transparent,
                              borderRadius: AppRadii.smAll,
                              border: isToday
                                  ? Border.all(
                                      color: colors.accent,
                                      width: AppSpacing.hairlineWidth,
                                    )
                                  : null,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  '$day',
                                  style: TextStyle(
                                    fontWeight: isToday
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    fontSize: 12.5,
                                    color: colors.textPrimary,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                Text(
                                  '${hijri.day}',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: colors.textSecondary,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                if (dotColor != null)
                                  Container(
                                    margin: const EdgeInsets.only(top: 2),
                                    width: 4.5,
                                    height: 4.5,
                                    decoration: BoxDecoration(
                                      color: dotColor,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),

                Text(
                  'FASTING DAYS THIS MONTH',
                  style: AppTypography.sectionLabelStyle(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Material(
                  color: colors.cardSurface,
                  shape: RoundedRectangleBorder(
                    borderRadius: AppRadii.lgAll,
                    side: BorderSide(
                      color: colors.subtleBorder,
                      width: AppSpacing.hairlineWidth,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      for (var i = 0; i < fastingHighlights.length; i++) ...[
                        if (i > 0)
                          Divider(height: 1, color: colors.subtleBorder),
                        ListTile(
                          dense: true,
                          title: Text(
                            '${DateFormat('EEE, d MMM').format(fastingHighlights[i].$1)} • ${fastingHighlights[i].$2.formatShort()}',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: colors.textPrimary,
                            ),
                          ),
                          subtitle: Text(
                            fastingHighlights[i].$3.badges.join(' • '),
                            style: AppTypography.captionStyle(
                              color: colors.textSecondary,
                            ),
                          ),
                          trailing: Icon(
                            fastingHighlights[i].$3.category ==
                                    FastingCategory.prohibited
                                ? Icons.block_rounded
                                : Icons.nights_stay_outlined,
                            size: 18,
                            color: fastingHighlights[i].$3.category ==
                                    FastingCategory.prohibited
                                ? Theme.of(context).colorScheme.error
                                : colors.accent,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),

            // Tab 2: Hijri Birthday & Exact Hijri Age Calculator
            ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.xxl,
              ),
              children: [
                Material(
                  color: colors.cardSurface,
                  shape: RoundedRectangleBorder(
                    borderRadius: AppRadii.lgAll,
                    side: BorderSide(
                      color: colors.subtleBorder,
                      width: AppSpacing.hairlineWidth,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    leading: Icon(Icons.cake_outlined, color: colors.accent),
                    title: Text(
                      'Gregorian Birth Date',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: colors.textPrimary,
                      ),
                    ),
                    subtitle: Text(
                      _birthDate != null
                          ? DateFormat('d MMMM yyyy').format(_birthDate!)
                          : 'Tap to select',
                      style: AppTypography.captionStyle(
                        color: colors.textSecondary,
                      ),
                    ),
                    trailing: Icon(
                      Icons.calendar_today_outlined,
                      size: 18,
                      color: colors.textSecondary,
                    ),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _birthDate ?? DateTime(1995, 6, 15),
                        firstDate: DateTime(1920, 1, 1),
                        lastDate: today,
                      );
                      if (picked != null) setState(() => _birthDate = picked);
                    },
                  ),
                ),
                if (ageReport != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: colors.cardSurface,
                      borderRadius: AppRadii.lgAll,
                      border: Border.all(
                        color: colors.subtleBorder,
                        width: AppSpacing.hairlineWidth,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'HIJRI BIRTH DATE',
                          style: AppTypography.sectionLabelStyle(
                            color: colors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          ageReport.hijriBirthDate.formatLong(),
                          style: AppTypography.displayTitle(
                            color: colors.accent,
                          ),
                        ),
                        Divider(height: 24, color: colors.subtleBorder),
                        Text(
                          'EXACT HIJRI AGE TODAY',
                          style: AppTypography.sectionLabelStyle(
                            color: colors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          '${ageReport.years} Hijri years, ${ageReport.months} months, ${ageReport.days} days',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: colors.textPrimary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        Divider(height: 24, color: colors.subtleBorder),
                        Text(
                          'NEXT HIJRI BIRTHDAY (GREGORIAN)',
                          style: AppTypography.sectionLabelStyle(
                            color: colors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          DateFormat('EEEE, d MMMM yyyy')
                              .format(ageReport.nextHijriBirthdayGregorian),
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: colors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
