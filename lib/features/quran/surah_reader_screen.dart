import 'package:azan_app/core/theme/app_theme.dart';
import 'package:azan_app/core/theme/design_tokens.dart';
import 'package:azan_app/features/quran/quran_models_and_repo.dart';
import 'package:azan_app/state/app_providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Distraction-free Surah reader supporting adjustable Arabic font size,
/// English/Malay/Indonesian translations, per-ayah bookmarks, and global Last Read.
class SurahReaderScreen extends ConsumerStatefulWidget {
  final SurahSummary surah;
  final int? initialAyahNumber;

  const SurahReaderScreen({
    super.key,
    required this.surah,
    this.initialAyahNumber,
  });

  @override
  ConsumerState<SurahReaderScreen> createState() => _SurahReaderScreenState();
}

class _SurahReaderScreenState extends ConsumerState<SurahReaderScreen> {
  final Map<int, GlobalKey> _ayahKeys = {};
  bool _scrolledToInitial = false;

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final quranAsync = ref.watch(quranOfflineDataProvider);
    final userState = ref.watch(quranUserStateProvider);
    final colors = context.imanColors;

    final isPinned = userState.pinnedSurahs.contains(widget.surah.number);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.surah.transliteration,
              style: AppTypography.displayTitle(
                color: colors.textPrimary,
              ).copyWith(fontSize: 17),
            ),
            Text(
              '${widget.surah.englishTitle} · ${widget.surah.ayahCount} Ayahs',
              style: AppTypography.captionStyle(color: colors.textSecondary),
            ),
          ],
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
            tooltip: isPinned ? 'Unpin Surah' : 'Pin Surah',
            icon: Icon(
              isPinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
              color: isPinned ? colors.accent : colors.textPrimary,
            ),
            onPressed: () {
              HapticFeedback.selectionClick();
              ref
                  .read(quranUserStateProvider.notifier)
                  .togglePinnedSurah(widget.surah.number);
            },
          ),
          IconButton(
            tooltip: 'Text & Translation Options',
            icon: const Icon(Icons.text_fields_rounded),
            onPressed: () {
              HapticFeedback.selectionClick();
              _showReaderControls(context);
            },
          ),
        ],
      ),
      body: quranAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error: $err')),
        data: (data) {
          final ayahs = data.ayahsBySurah[widget.surah.number] ?? const [];
          if (ayahs.isEmpty) {
            return Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.menu_book_outlined,
                    size: 40,
                    color: colors.accent,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Surah ${widget.surah.transliteration} (${widget.surah.arabicName})',
                    textAlign: TextAlign.center,
                    style: AppTypography.displayTitle(
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'This compact offline bundle includes full verses for Al-Fatihah, Ayat al-Kursi, Al-Kahf (1–10), Ya-Sin, Ar-Rahman, Al-Waqi\'ah, Al-Mulk, and daily Juz \'Amma surahs. Use the Upload button on the Quran tab to import a complete 6,236-ayah JSON pack offline.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: colors.textSecondary,
                          height: 1.5,
                        ),
                  ),
                  const SizedBox(height: 20),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colors.accent,
                      side: BorderSide(color: colors.accent),
                    ),
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      ref.read(quranUserStateProvider.notifier).setLastRead(
                            widget.surah.number,
                            1,
                            widget.surah.transliteration,
                          );
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Marked Surah as Last Read.'),
                        ),
                      );
                    },
                    child: const Text('Mark Surah as Last Read'),
                  ),
                ],
              ),
            );
          }

          if (!_scrolledToInitial && widget.initialAyahNumber != null) {
            _scrolledToInitial = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              final targetCtx = _ayahKeys[widget.initialAyahNumber]?.currentContext;
              if (targetCtx != null) {
                Scrollable.ensureVisible(
                  targetCtx,
                  duration: const Duration(milliseconds: 350),
                );
              }
            });
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
            itemCount: ayahs.length + 1,
            separatorBuilder: (_, __) => const SizedBox(height: 14),
            itemBuilder: (context, index) {
              if (index == 0) {
                if (widget.surah.number == 1 || widget.surah.number == 9) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontSize: settings.quranArabicFontSize * 0.85,
                      fontWeight: FontWeight.w500,
                      color: colors.accent,
                    ),
                  ),
                );
              }

              final ayah = ayahs[index - 1];
              final key = _ayahKeys.putIfAbsent(ayah.number, () => GlobalKey());
              final isBookmarked = userState.bookmarks
                  .contains('${widget.surah.number}:${ayah.number}');
              final isLastRead = userState.lastRead?.surahNumber ==
                      widget.surah.number &&
                  userState.lastRead?.ayahNumber == ayah.number;

              return Card(
                key: key,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: isLastRead
                                  ? colors.accent
                                  : colors.activeRowTint,
                              borderRadius: AppRadii.smAll,
                              border: Border.all(
                                color: isLastRead
                                    ? colors.accent
                                    : colors.subtleBorder,
                                width: AppSpacing.hairlineWidth,
                              ),
                            ),
                            child: Text(
                              '${widget.surah.number}:${ayah.number}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                                color: isLastRead
                                    ? colors.cardSurface
                                    : colors.accent,
                              ),
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: 'Set as Global Last Read',
                            icon: Icon(
                              isLastRead
                                  ? Icons.menu_book_rounded
                                  : Icons.menu_book_outlined,
                              size: 20,
                              color: isLastRead
                                  ? colors.accent
                                  : colors.textSecondary,
                            ),
                            onPressed: () async {
                              HapticFeedback.selectionClick();
                              await ref
                                  .read(quranUserStateProvider.notifier)
                                  .setLastRead(
                                    widget.surah.number,
                                    ayah.number,
                                    widget.surah.transliteration,
                                  );
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Last Read updated to ${widget.surah.transliteration} ${ayah.number}',
                                    ),
                                  ),
                                );
                              }
                            },
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: 'Bookmark Ayah',
                            icon: Icon(
                              isBookmarked
                                  ? Icons.bookmark_rounded
                                  : Icons.bookmark_border_rounded,
                              size: 20,
                              color: isBookmarked
                                  ? colors.accent
                                  : colors.textSecondary,
                            ),
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              ref
                                  .read(quranUserStateProvider.notifier)
                                  .toggleBookmark(
                                    widget.surah.number,
                                    ayah.number,
                                  );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        ayah.arabic,
                        textAlign: TextAlign.right,
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                          fontSize: settings.quranArabicFontSize,
                          height: 1.9,
                          fontWeight: FontWeight.w500,
                          color: colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Divider(
                        height: 1,
                        thickness: AppSpacing.hairlineWidth,
                        color: colors.subtleBorder,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        ayah.translationFor(settings.quranTranslationLang),
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              height: 1.55,
                              color: colors.textSecondary,
                            ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _showReaderControls(BuildContext context) {
    final colors = context.imanColors;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: colors.cardSurface,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
        side: BorderSide(
          color: colors.subtleBorder,
          width: AppSpacing.hairlineWidth,
        ),
      ),
      builder: (ctx) => Consumer(
        builder: (ctx, modalRef, _) {
          final settings = modalRef.watch(appSettingsProvider);
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ARABIC FONT SIZE (${settings.quranArabicFontSize.round()} PX)',
                    style: AppTypography.sectionLabelStyle(
                      color: colors.textSecondary,
                    ),
                  ),
                  Slider(
                    value: settings.quranArabicFontSize,
                    min: 20,
                    max: 44,
                    divisions: 12,
                    onChanged: (v) {
                      HapticFeedback.selectionClick();
                      modalRef
                          .read(appSettingsProvider.notifier)
                          .setQuranArabicFontSize(v);
                    },
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'TRANSLATION LANGUAGE',
                    style: AppTypography.sectionLabelStyle(
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'en', label: Text('English')),
                      ButtonSegment(value: 'ms', label: Text('Melayu')),
                      ButtonSegment(value: 'id', label: Text('Indonesia')),
                    ],
                    selected: {settings.quranTranslationLang},
                    onSelectionChanged: (sel) {
                      HapticFeedback.selectionClick();
                      modalRef
                          .read(appSettingsProvider.notifier)
                          .setQuranTranslationLang(sel.first);
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
