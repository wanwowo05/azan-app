import 'package:azan_app/core/models/app_settings.dart';
import 'package:azan_app/core/models/prayer_models.dart';
import 'package:azan_app/core/services/home_widget_sync_service.dart';
import 'package:azan_app/core/theme/app_theme.dart';
import 'package:azan_app/core/theme/design_tokens.dart';
import 'package:azan_app/state/app_providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

/// Editorial 5-Theme & Widget Studio: 5 Curated Matte Palettes,
/// matte stone Home Screen Widget preview, custom color tuning,
/// and Dashboard Card reordering/toggles.
class ThemeWidgetSettingsScreen extends ConsumerWidget {
  const ThemeWidgetSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final theme = settings.theme;
    final todaySchedule = ref.watch(todayScheduleProvider);
    final hijri = ref.watch(todayHijriDateProvider);
    final colors = context.imanColors;

    Future<void> applyTheme(ThemeConfig next) async {
      HapticFeedback.selectionClick();
      await ref.read(appSettingsProvider.notifier).updateTheme(next);
      final updatedSettings = ref.read(appSettingsProvider);
      await HomeWidgetSyncService.sync(
        settings: updatedSettings,
        schedule: todaySchedule,
      );
    }

    Future<void> applyCuratedPalette(CuratedPalette palette) async {
      HapticFeedback.selectionClick();
      await ref
          .read(appSettingsProvider.notifier)
          .applyCuratedPalette(palette.id);
      final updatedSettings = ref.read(appSettingsProvider);
      await HomeWidgetSyncService.sync(
        settings: updatedSettings,
        schedule: todaySchedule,
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Theme, Widget & Cards',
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
              'LIVE HOME SCREEN WIDGET PREVIEW',
              style: AppTypography.sectionLabelStyle(color: colors.textSecondary),
            ),
          ),
          _WidgetPreviewCard(
            settings: settings,
            schedule: todaySchedule,
            hijriText: hijri.formatLong(),
            fmt: DateFormat(settings.use24HourFormat ? 'HH:mm' : 'h:mm a'),
          ),
          const SizedBox(height: AppSpacing.md),

          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Transparent Home Widget'),
                  subtitle: Text(
                    'Blends Header & Body matte surfaces cleanly with your wallpaper.',
                    style: AppTypography.captionStyle(
                      color: colors.textSecondary,
                    ),
                  ),
                  value: theme.widgetTransparent,
                  onChanged: (v) =>
                      applyTheme(theme.copyWith(widgetTransparent: v)),
                ),
                if (theme.widgetTransparent) ...[
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.md,
                      AppSpacing.lg,
                      AppSpacing.md,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Widget Opacity',
                              style: AppTypography.captionStyle(
                                color: colors.textSecondary,
                              ),
                            ),
                            Text(
                              '${(theme.widgetOpacity * 100).round()}%',
                              style: AppTypography.prayerTimeStyle(
                                color: colors.textPrimary,
                                isActive: true,
                              ),
                            ),
                          ],
                        ),
                        Slider(
                          value: theme.widgetOpacity,
                          min: 0.0,
                          max: 1.0,
                          divisions: 20,
                          onChanged: (val) =>
                              applyTheme(theme.copyWith(widgetOpacity: val)),
                        ),
                      ],
                    ),
                  ),
                ],
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.sync_rounded, color: colors.accent),
                  title: const Text('Sync Colors to Home Widget Now'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () async {
                    HapticFeedback.selectionClick();
                    await HomeWidgetSyncService.sync(
                      settings: settings,
                      schedule: todaySchedule,
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Home screen widget synced'),
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),

          // 5 Curated Palettes
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Text(
              'CURATED EDITORIAL PALETTES',
              style: AppTypography.sectionLabelStyle(color: colors.textSecondary),
            ),
          ),
          Card(
            child: Column(
              children: [
                for (var i = 0; i < CuratedPalettes.all.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  _CuratedPaletteTile(
                    palette: CuratedPalettes.all[i],
                    selected: theme.presetId == CuratedPalettes.all[i].id,
                    onTap: () => applyCuratedPalette(CuratedPalettes.all[i]),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),

          // Custom Header & Body Colors
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Text(
              'FINE-TUNE MATTE SWATCHES',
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
                    'Brightness Mode',
                    style: AppTypography.prayerNameStyle(
                      color: colors.textPrimary,
                      isActive: true,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      for (final mode in ThemeBrightnessMode.values)
                        ChoiceChip(
                          label: Text(mode.displayName),
                          selected: theme.brightnessMode == mode,
                          onSelected: (_) =>
                              applyTheme(theme.copyWith(brightnessMode: mode)),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const Divider(height: 1),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Header Surface',
                    style: AppTypography.prayerNameStyle(
                      color: colors.textPrimary,
                      isActive: true,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _SwatchRow(
                    swatches: AppThemeEngine.colorSwatches,
                    selectedArgb: theme.headerColorArgb,
                    onPick: (c) => applyTheme(theme.copyWith(
                      presetId: 'custom',
                      headerColorArgb: c,
                    )),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const Divider(height: 1),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Accent Ink',
                    style: AppTypography.prayerNameStyle(
                      color: colors.textPrimary,
                      isActive: true,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _SwatchRow(
                    swatches: AppThemeEngine.colorSwatches,
                    selectedArgb: theme.bodyAccentColorArgb,
                    onPick: (c) => applyTheme(theme.copyWith(
                      presetId: 'custom',
                      bodyAccentColorArgb: c,
                    )),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const Divider(height: 1),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Paper Backdrop',
                    style: AppTypography.prayerNameStyle(
                      color: colors.textPrimary,
                      isActive: true,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _SwatchRow(
                    swatches: AppThemeEngine.bodySurfaceSwatches,
                    selectedArgb: theme.bodySurfaceColorArgb,
                    onPick: (c) => applyTheme(theme.copyWith(
                      presetId: 'custom',
                      bodySurfaceColorArgb: c,
                    )),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),

          // Reorderable & Hideable Dashboard Cards
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Text(
              'DASHBOARD CARDS (DRAG TO REORDER)',
              style: AppTypography.sectionLabelStyle(color: colors.textSecondary),
            ),
          ),
          Card(
            child: ReorderableListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: settings.dashboardCardOrder.length,
              onReorderItem: (oldIndex, newIndex) {
                HapticFeedback.selectionClick();
                ref
                    .read(appSettingsProvider.notifier)
                    .reorderDashboardCards(oldIndex, newIndex);
              },
              itemBuilder: (context, index) {
                final cardId = settings.dashboardCardOrder[index];
                final visible = !settings.hiddenDashboardCards.contains(cardId);
                final isLast = index == settings.dashboardCardOrder.length - 1;
                return Container(
                  key: ValueKey(cardId.name),
                  decoration: BoxDecoration(
                    border: isLast
                        ? null
                        : Border(
                            bottom: BorderSide(
                              color: colors.subtleBorder,
                              width: AppSpacing.hairlineWidth,
                            ),
                          ),
                  ),
                  child: SwitchListTile(
                    secondary: Icon(
                      Icons.drag_handle_rounded,
                      color: colors.textSecondary,
                    ),
                    title: Text(cardId.title),
                    value: visible,
                    onChanged: (val) {
                      HapticFeedback.selectionClick();
                      ref
                          .read(appSettingsProvider.notifier)
                          .toggleDashboardCardVisibility(cardId, val);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CuratedPaletteTile extends StatelessWidget {
  final CuratedPalette palette;
  final bool selected;
  final VoidCallback onTap;

  const _CuratedPaletteTile({
    required this.palette,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.imanColors;
    return InkWell(
      onTap: onTap,
      child: Container(
        color: selected ? colors.activeRowTint : Colors.transparent,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            // Tactile matte 3-tone swatch specimen
            Container(
              width: 52,
              height: 44,
              decoration: BoxDecoration(
                color: palette.bg,
                borderRadius: AppRadii.mdAll,
                border: Border.all(
                  color: selected ? palette.accent : palette.hairline,
                  width: selected ? 1.5 : AppSpacing.hairlineWidth,
                ),
              ),
              child: Column(
                children: [
                  Container(
                    height: 15,
                    decoration: BoxDecoration(
                      color: palette.header,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(AppRadii.md - 1),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          color: palette.accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    palette.name,
                    style: AppTypography.prayerNameStyle(
                      color: colors.textPrimary,
                      isActive: selected,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    palette.subtitle,
                    style: AppTypography.captionStyle(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            if (selected)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: colors.cardSurface,
                  borderRadius: AppRadii.smAll,
                  border: Border.all(
                    color: colors.accent.withAlpha(110),
                    width: AppSpacing.hairlineWidth,
                  ),
                ),
                child: Text(
                  'Active',
                  style: AppTypography.captionStyle(color: colors.accent)
                      .copyWith(fontWeight: FontWeight.w600),
                ),
              )
            else
              Icon(
                Icons.radio_button_unchecked_rounded,
                size: 18,
                color: colors.textSecondary.withAlpha(140),
              ),
          ],
        ),
      ),
    );
  }
}

class _SwatchRow extends StatelessWidget {
  final List<int> swatches;
  final int selectedArgb;
  final ValueChanged<int> onPick;

  const _SwatchRow({
    required this.swatches,
    required this.selectedArgb,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.imanColors;
    final lightInk = CuratedPalettes.parchmentTerracotta.ink;
    final darkInk = CuratedPalettes.quietInk.ink;

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final argb in swatches)
          GestureDetector(
            onTap: () => onPick(argb),
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: Color(argb),
                shape: BoxShape.circle,
                border: Border.all(
                  width: argb == selectedArgb ? 2.5 : AppSpacing.hairlineWidth,
                  color: argb == selectedArgb
                      ? colors.accent
                      : colors.subtleBorder,
                ),
              ),
              child: argb == selectedArgb
                  ? Icon(
                      Icons.check,
                      size: 17,
                      color: Color(argb).computeLuminance() > 0.45
                          ? lightInk
                          : darkInk,
                    )
                  : null,
            ),
          ),
      ],
    );
  }
}

class _WidgetPreviewCard extends StatelessWidget {
  final AppSettings settings;
  final DailyPrayerSchedule schedule;
  final String hijriText;
  final DateFormat fmt;

  const _WidgetPreviewCard({
    required this.settings,
    required this.schedule,
    required this.hijriText,
    required this.fmt,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.imanColors;
    final theme = settings.theme;
    final opacity = theme.widgetTransparent ? theme.widgetOpacity : 1.0;
    final headerColor =
        Color(theme.headerColorArgb).withAlpha((opacity * 255).round());
    final bodyColor = Color(theme.bodySurfaceColorArgb)
        .withAlpha((opacity * 255).round());
    final lightInk = CuratedPalettes.parchmentTerracotta.ink;
    final darkInk = CuratedPalettes.quietInk.ink;
    final headerFg = Color(theme.headerColorArgb).computeLuminance() > 0.45
        ? lightInk
        : darkInk;
    final bodyFg = Color(theme.bodySurfaceColorArgb).computeLuminance() > 0.45
        ? lightInk
        : darkInk;
    final stoneBackdrop =
        colors.isDark ? const Color(0xFF2B2723) : const Color(0xFFE7E1D6);

    String formatSlot(PrayerWindow w, String fallback) {
      final dt = schedule.timeOf(w);
      return dt != null ? fmt.format(dt) : fallback;
    }

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: stoneBackdrop,
        borderRadius: AppRadii.lgAll,
        border: Border.all(
          color: colors.subtleBorder,
          width: AppSpacing.hairlineWidth,
        ),
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: AppRadii.mdAll,
          border: Border.all(
            color: colors.subtleBorder,
            width: AppSpacing.hairlineWidth,
          ),
        ),
        child: ClipRRect(
          borderRadius: AppRadii.mdAll,
          child: Column(
            children: [
              Container(
                color: headerColor,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.md,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            settings.location.label,
                            style: AppTypography.prayerNameStyle(
                              color: headerFg,
                              isActive: true,
                            ).copyWith(fontSize: 14),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            hijriText,
                            style: AppTypography.captionStyle(
                              color: headerFg.withAlpha(200),
                            ).copyWith(fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      'Next • Dhuhr',
                      style: AppTypography.captionStyle(color: headerFg)
                          .copyWith(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              Divider(
                height: 1,
                thickness: AppSpacing.hairlineWidth,
                color: colors.subtleBorder,
              ),
              Container(
                color: bodyColor,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.md,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    for (final pair in [
                      ('Fajr', formatSlot(PrayerWindow.fajr, '05:47')),
                      ('Dhuhr', formatSlot(PrayerWindow.dhuhr, '13:12')),
                      ('Asr', formatSlot(PrayerWindow.asr, '16:34')),
                      ('Maghrib', formatSlot(PrayerWindow.maghrib, '19:13')),
                      ('Isha', formatSlot(PrayerWindow.isha, '20:28')),
                    ])
                      Column(
                        children: [
                          Text(
                            pair.$1,
                            style: AppTypography.captionStyle(
                              color: bodyFg.withAlpha(185),
                            ).copyWith(fontSize: 10.5),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            pair.$2,
                            style: AppTypography.prayerTimeStyle(
                              color: bodyFg,
                              isActive: true,
                            ).copyWith(fontSize: 12),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
