import 'package:azan_app/core/theme/app_theme.dart';
import 'package:azan_app/core/theme/design_tokens.dart';
import 'package:azan_app/features/qibla/qibla_compass_screen.dart';
import 'package:azan_app/features/worship/reading_detail_screen.dart';
import 'package:azan_app/features/worship/tasbih_screen.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Hub for Dhikr, Tasbih, Al-Mathurat, Manzil, Hisnul Muslim, After-Solah, and Qibla.
class WorshipHubScreen extends StatelessWidget {
  const WorshipHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.imanColors;
    const collections = [
      (
        key: 'al_mathurat',
        title: 'Al-Mathurat',
        subtitle: 'Morning & evening protective wazifah',
        icon: Icons.wb_twilight_rounded,
      ),
      (
        key: 'after_solah',
        title: 'After-Solah Remembrance',
        subtitle: 'Wirid & 33x Tasbih after obligatory prayers',
        icon: Icons.mosque_outlined,
      ),
      (
        key: 'manzil',
        title: 'Manzil',
        subtitle: 'Selected Quranic verses for spiritual protection',
        icon: Icons.shield_outlined,
      ),
      (
        key: 'hisnul_muslim',
        title: 'Hisnul Muslim',
        subtitle: 'Categorized daily Sunnah supplications',
        icon: Icons.auto_stories_outlined,
      ),
      (
        key: 'daily_dzikr',
        title: 'Daily Dzikr Reflections',
        subtitle: 'Light, high-reward remembrances',
        icon: Icons.favorite_border_rounded,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Dhikr & Worship',
          style: AppTypography.displayTitle(color: colors.textPrimary),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(
            height: 1,
            thickness: AppSpacing.hairlineWidth,
            color: colors.subtleBorder,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Card(
            clipBehavior: Clip.antiAlias,
            child: IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const TasbihScreen(),
                          ),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 16,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.touch_app_outlined,
                              color: colors.accent,
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Tasbih',
                                    style: AppTypography.prayerNameStyle(
                                      color: colors.textPrimary,
                                      isActive: true,
                                    ).copyWith(fontSize: 15.5),
                                  ),
                                  Text(
                                    'Haptic counter',
                                    style: AppTypography.captionStyle(
                                      color: colors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  VerticalDivider(
                    width: 1,
                    thickness: AppSpacing.hairlineWidth,
                    color: colors.subtleBorder,
                  ),
                  Expanded(
                    child: InkWell(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const QiblaCompassScreen(),
                          ),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 16,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.explore_outlined,
                              color: colors.accent,
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Qibla',
                                    style: AppTypography.prayerNameStyle(
                                      color: colors.textPrimary,
                                      isActive: true,
                                    ).copyWith(fontSize: 15.5),
                                  ),
                                  Text(
                                    'Compass & Map',
                                    style: AppTypography.captionStyle(
                                      color: colors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),
          Text(
            'DAILY READINGS & REMEMBRANCE',
            style: AppTypography.sectionLabelStyle(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var i = 0; i < collections.length; i++) ...[
                  if (i > 0)
                    Divider(
                      height: 1,
                      thickness: AppSpacing.hairlineWidth,
                      indent: 16,
                      endIndent: 16,
                      color: colors.subtleBorder,
                    ),
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    leading: Icon(
                      collections[i].icon,
                      color: colors.accent,
                      size: 21,
                    ),
                    title: Text(
                      collections[i].title,
                      style: AppTypography.prayerNameStyle(
                        color: colors.textPrimary,
                        isActive: true,
                      ).copyWith(fontSize: 15.5),
                    ),
                    subtitle: Text(
                      collections[i].subtitle,
                      style: AppTypography.captionStyle(
                        color: colors.textSecondary,
                      ),
                    ),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: colors.textSecondary,
                    ),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ReadingDetailScreen(
                            collectionKey: collections[i].key,
                          ),
                        ),
                      );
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
}
