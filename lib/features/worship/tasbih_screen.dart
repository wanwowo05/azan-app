import 'package:azan_app/core/theme/app_theme.dart';
import 'package:azan_app/core/theme/design_tokens.dart';
import 'package:azan_app/state/app_providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Tactile offline Tasbih counter with haptic feedback, target cycles, and phrase selector.
class TasbihScreen extends ConsumerWidget {
  const TasbihScreen({super.key});

  static const List<({String arabic, String label})> phrases = [
    (arabic: 'سُبْحَانَ اللَّهِ', label: 'SubhanAllah'),
    (arabic: 'الْحَمْدُ لِلَّهِ', label: 'Alhamdulillah'),
    (arabic: 'اللَّهُ أَكْبَرُ', label: 'Allahu Akbar'),
    (arabic: 'لَا إِلَٰهَ إِلَّا اللَّهُ', label: 'La ilaha illAllah'),
    (arabic: 'أَسْتَغْفِرُ اللَّهَ', label: 'Astaghfirullah'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasbih = ref.watch(tasbihProvider);
    final colors = context.imanColors;
    final phrase = phrases[tasbih.phraseIndex % phrases.length];
    final progress = tasbih.target > 0
        ? (tasbih.count / tasbih.target).clamp(0.0, 1.0)
        : 0.0;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Tasbih Counter',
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
        actions: [
          IconButton(
            tooltip: 'Reset Counter',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () async {
              HapticFeedback.selectionClick();
              final ok = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Reset Tasbih?'),
                  content: const Text('Reset current count and laps to zero?'),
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
              if (ok == true) {
                HapticFeedback.mediumImpact();
                await ref.read(tasbihProvider.notifier).resetCurrent();
              }
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
          child: Column(
            children: [
              // Phrase chips
              SizedBox(
                height: 38,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: phrases.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, idx) {
                    final selected = tasbih.phraseIndex == idx;
                    return InkWell(
                      borderRadius: AppRadii.smAll,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        ref.read(tasbihProvider.notifier).setPhraseIndex(idx);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? colors.activeRowTint
                              : colors.cardSurface,
                          borderRadius: AppRadii.smAll,
                          border: Border.all(
                            color: selected
                                ? colors.accent
                                : colors.subtleBorder,
                            width: AppSpacing.hairlineWidth,
                          ),
                        ),
                        child: Text(
                          phrases[idx].label,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w500,
                            color: selected
                                ? colors.accent
                                : colors.textPrimary,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),

              // Target selector
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final target in const [33, 99, 100, 1000, 0])
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: InkWell(
                        borderRadius: AppRadii.smAll,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          ref.read(tasbihProvider.notifier).setTarget(target);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: tasbih.target == target
                                ? colors.activeRowTint
                                : colors.cardSurface,
                            borderRadius: AppRadii.smAll,
                            border: Border.all(
                              color: tasbih.target == target
                                  ? colors.accent
                                  : colors.subtleBorder,
                              width: AppSpacing.hairlineWidth,
                            ),
                          ),
                          child: Text(
                            target == 0 ? '∞' : '$target',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                              color: tasbih.target == target
                                  ? colors.accent
                                  : colors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),

              // Full-card tactile tap surface
              Expanded(
                child: Card(
                  child: InkWell(
                    borderRadius: AppRadii.lgAll,
                    onTap: () async {
                      final completed =
                          await ref.read(tasbihProvider.notifier).increment();
                      if (completed) {
                        await HapticFeedback.heavyImpact();
                      } else {
                        await HapticFeedback.lightImpact();
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            phrase.arabic,
                            textAlign: TextAlign.center,
                            textDirection: TextDirection.rtl,
                            style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.w600,
                              color: colors.accent,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            phrase.label,
                            style: AppTypography.displayTitle(
                              color: colors.textPrimary,
                            ).copyWith(fontSize: 18),
                          ),
                          const SizedBox(height: 28),
                          SizedBox(
                            width: 196,
                            height: 196,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                SizedBox.expand(
                                  child: CircularProgressIndicator(
                                    value: tasbih.target > 0 ? progress : 1.0,
                                    strokeWidth: 4,
                                    backgroundColor: colors.subtleBorder,
                                    color: colors.accent,
                                  ),
                                ),
                                Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      '${tasbih.count}',
                                      style: TextStyle(
                                        fontSize: 48,
                                        fontWeight: FontWeight.w700,
                                        color: colors.textPrimary,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                    if (tasbih.target > 0)
                                      Text(
                                        'of ${tasbih.target}',
                                        style: AppTypography.captionStyle(
                                          color: colors.textSecondary,
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),
                          Text(
                            'Tap anywhere on card to count',
                            style: AppTypography.captionStyle(
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Laps & Lifetime stats
              Card(
                clipBehavior: Clip.antiAlias,
                child: IntrinsicHeight(
                  child: Row(
                    children: [
                      Expanded(
                        child: _StatCell(
                          label: 'COMPLETED CYCLES',
                          value: '${tasbih.laps}',
                        ),
                      ),
                      VerticalDivider(
                        width: 1,
                        thickness: AppSpacing.hairlineWidth,
                        color: colors.subtleBorder,
                      ),
                      Expanded(
                        child: _StatCell(
                          label: 'LIFETIME DHIKR',
                          value: '${tasbih.lifetimeTotal}',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  final String label;
  final String value;

  const _StatCell({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final colors = context.imanColors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        children: [
          Text(
            label,
            style: AppTypography.sectionLabelStyle(color: colors.textSecondary),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTypography.prayerTimeStyle(
              color: colors.textPrimary,
              isActive: true,
            ).copyWith(fontSize: 17),
          ),
        ],
      ),
    );
  }
}
