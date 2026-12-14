import 'dart:convert';

import 'package:azan_app/core/theme/app_theme.dart';
import 'package:azan_app/core/theme/design_tokens.dart';
import 'package:azan_app/features/quran/quran_models_and_repo.dart';
import 'package:azan_app/features/quran/surah_reader_screen.dart';
import 'package:azan_app/state/app_providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Offline Digital Al-Quran hub with global Last Read resume banner,
/// Pinned Favorite Surahs, searchable 114-Surah index, and Bookmarks view.
class QuranHomeScreen extends ConsumerStatefulWidget {
  const QuranHomeScreen({super.key});

  @override
  ConsumerState<QuranHomeScreen> createState() => _QuranHomeScreenState();
}

class _QuranHomeScreenState extends ConsumerState<QuranHomeScreen> {
  String _searchQuery = '';
  bool _showBookmarksOnly = false;

  @override
  Widget build(BuildContext context) {
    final quranAsync = ref.watch(quranOfflineDataProvider);
    final userState = ref.watch(quranUserStateProvider);
    final colors = context.imanColors;
    final isFriday = DateTime.now().weekday == DateTime.friday;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Al-Quran',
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
            tooltip: 'Import Full Offline Quran JSON',
            icon: const Icon(Icons.file_upload_outlined),
            onPressed: () {
              HapticFeedback.selectionClick();
              _showImportDialog(context);
            },
          ),
        ],
      ),
      body: quranAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error loading Quran: $err')),
        data: (data) {
          final filtered = data.surahs.where((s) {
            if (_searchQuery.isEmpty) return true;
            final q = _searchQuery.toLowerCase();
            return s.transliteration.toLowerCase().contains(q) ||
                s.englishTitle.toLowerCase().contains(q) ||
                s.arabicName.contains(_searchQuery) ||
                s.number.toString() == q;
          }).toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              // Global Last Read Banner
              if (userState.lastRead != null) ...[
                Container(
                  decoration: BoxDecoration(
                    color: colors.headerBackground,
                    borderRadius: AppRadii.lgAll,
                    border: Border.all(
                      color: colors.subtleBorder,
                      width: AppSpacing.hairlineWidth,
                    ),
                  ),
                  child: InkWell(
                    borderRadius: AppRadii.lgAll,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      final lr = userState.lastRead!;
                      final surah = data.surahByNumber(lr.surahNumber);
                      if (surah != null) {
                        _openSurah(context, surah, initialAyah: lr.ayahNumber);
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.bookmark_outline_rounded,
                            color: colors.accent,
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'CONTINUE READING',
                                  style: AppTypography.sectionLabelStyle(
                                    color: colors.headerSecondary,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  userState.lastRead!.surahName,
                                  style: AppTypography.displayTitle(
                                    color: colors.headerForeground,
                                  ).copyWith(fontSize: 17),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Ayah ${userState.lastRead!.ayahNumber} · Tap to resume',
                                  style: AppTypography.captionStyle(
                                    color: colors.headerSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward_rounded,
                            color: colors.accent,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ],

              // Pinned Favorite Surahs strip
              Text(
                'PINNED SURAHS',
                style: AppTypography.sectionLabelStyle(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 38,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: userState.pinnedSurahs.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, idx) {
                    final num = userState.pinnedSurahs[idx];
                    final surah = data.surahByNumber(num);
                    if (surah == null) return const SizedBox.shrink();
                    final friHighlight = isFriday && num == 18;
                    return InkWell(
                      borderRadius: AppRadii.smAll,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        _openSurah(context, surah);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: friHighlight
                              ? colors.activeRowTint
                              : colors.cardSurface,
                          borderRadius: AppRadii.smAll,
                          border: Border.all(
                            color: friHighlight
                                ? colors.accent
                                : colors.subtleBorder,
                            width: AppSpacing.hairlineWidth,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (friHighlight) ...[
                              Icon(
                                Icons.wb_sunny_outlined,
                                size: 14,
                                color: colors.accent,
                              ),
                              const SizedBox(width: 6),
                            ],
                            Text(
                              friHighlight
                                  ? '${surah.transliteration} · Friday'
                                  : '${surah.number}. ${surah.transliteration}',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: friHighlight
                                    ? colors.accent
                                    : colors.textPrimary,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 18),

              // Search & Bookmarks filter
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      decoration: InputDecoration(
                        prefixIcon: Icon(
                          Icons.search_rounded,
                          size: 20,
                          color: colors.textSecondary,
                        ),
                        hintText: 'Search surah or number...',
                        isDense: true,
                        filled: true,
                        fillColor: colors.cardSurface,
                        enabledBorder: OutlineInputBorder(
                          borderRadius: AppRadii.mdAll,
                          borderSide: BorderSide(
                            color: colors.subtleBorder,
                            width: AppSpacing.hairlineWidth,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: AppRadii.mdAll,
                          borderSide: BorderSide(
                            color: colors.accent,
                            width: AppSpacing.hairlineWidth,
                          ),
                        ),
                      ),
                      onChanged: (v) => setState(() => _searchQuery = v),
                    ),
                  ),
                  const SizedBox(width: 10),
                  InkWell(
                    borderRadius: AppRadii.mdAll,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _showBookmarksOnly = !_showBookmarksOnly);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: _showBookmarksOnly
                            ? colors.activeRowTint
                            : colors.cardSurface,
                        borderRadius: AppRadii.mdAll,
                        border: Border.all(
                          color: _showBookmarksOnly
                              ? colors.accent
                              : colors.subtleBorder,
                          width: AppSpacing.hairlineWidth,
                        ),
                      ),
                      child: Text(
                        'Bookmarks (${userState.bookmarks.length})',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: _showBookmarksOnly
                              ? colors.accent
                              : colors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              if (_showBookmarksOnly)
                _buildBookmarkList(context, data, userState.bookmarks, colors)
              else
                _buildSurahIndex(
                  context: context,
                  data: data,
                  surahs: filtered,
                  pinnedSurahs: userState.pinnedSurahs,
                  colors: colors,
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSurahIndex({
    required BuildContext context,
    required QuranOfflineData data,
    required List<SurahSummary> surahs,
    required List<int> pinnedSurahs,
    required ImanThemeColors colors,
  }) {
    if (surahs.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: Center(
          child: Text(
            'No matching surahs found.',
            style: AppTypography.captionStyle(color: colors.textSecondary),
          ),
        ),
      );
    }

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < surahs.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                thickness: AppSpacing.hairlineWidth,
                indent: 16,
                endIndent: 16,
                color: colors.subtleBorder,
              ),
            _buildSurahRow(
              context: context,
              surah: surahs[i],
              hasOfflineAyahs: data.ayahsBySurah.containsKey(surahs[i].number),
              isPinned: pinnedSurahs.contains(surahs[i].number),
              colors: colors,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSurahRow({
    required BuildContext context,
    required SurahSummary surah,
    required bool hasOfflineAyahs,
    required bool isPinned,
    required ImanThemeColors colors,
  }) {
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        _openSurah(context, surah);
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Row(
          children: [
            SizedBox(
              width: 34,
              child: Text(
                '${surah.number}'.padLeft(2, '0'),
                style: AppTypography.prayerTimeStyle(
                  color: colors.accent,
                ).copyWith(fontSize: 13.5, fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    surah.transliteration,
                    style: AppTypography.prayerNameStyle(
                      color: colors.textPrimary,
                      isActive: true,
                    ).copyWith(fontSize: 15.5),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${surah.englishTitle} · ${surah.ayahCount} ayahs'
                    '${hasOfflineAyahs ? ' · Offline ready' : ''}',
                    style: AppTypography.captionStyle(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              surah.arabicName,
              textDirection: TextDirection.rtl,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w500,
                color: colors.textPrimary,
              ),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: isPinned ? 'Unpin Surah' : 'Pin Surah',
              icon: Icon(
                isPinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
                size: 18,
                color: isPinned ? colors.accent : colors.textSecondary,
              ),
              onPressed: () {
                HapticFeedback.selectionClick();
                ref
                    .read(quranUserStateProvider.notifier)
                    .togglePinnedSurah(surah.number);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBookmarkList(
    BuildContext context,
    QuranOfflineData data,
    Set<String> bookmarks,
    ImanThemeColors colors,
  ) {
    if (bookmarks.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: Text(
              'No ayah bookmarks yet. Tap the bookmark icon inside any Surah.',
              textAlign: TextAlign.center,
              style: AppTypography.captionStyle(color: colors.textSecondary),
            ),
          ),
        ),
      );
    }

    final sorted = bookmarks.toList()..sort();
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < sorted.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                thickness: AppSpacing.hairlineWidth,
                indent: 16,
                endIndent: 16,
                color: colors.subtleBorder,
              ),
            _buildBookmarkRow(context, data, sorted[i], colors),
          ],
        ],
      ),
    );
  }

  Widget _buildBookmarkRow(
    BuildContext context,
    QuranOfflineData data,
    String key,
    ImanThemeColors colors,
  ) {
    final parts = key.split(':');
    final sNum = int.tryParse(parts.first) ?? 1;
    final aNum = int.tryParse(parts.last) ?? 1;
    final surah = data.surahByNumber(sNum);
    if (surah == null) return const SizedBox.shrink();

    return ListTile(
      leading: Icon(Icons.bookmark_outline, color: colors.accent, size: 20),
      title: Text(
        '${surah.transliteration} · Ayah $aNum',
        style: AppTypography.prayerNameStyle(
          color: colors.textPrimary,
          isActive: true,
        ).copyWith(fontSize: 15),
      ),
      subtitle: Text(
        surah.englishTitle,
        style: AppTypography.captionStyle(color: colors.textSecondary),
      ),
      onTap: () {
        HapticFeedback.selectionClick();
        _openSurah(context, surah, initialAyah: aNum);
      },
      trailing: IconButton(
        icon: Icon(Icons.delete_outline, color: colors.textSecondary, size: 20),
        onPressed: () {
          HapticFeedback.selectionClick();
          ref.read(quranUserStateProvider.notifier).toggleBookmark(sNum, aNum);
        },
      ),
    );
  }

  void _openSurah(
    BuildContext context,
    SurahSummary surah, {
    int? initialAyah,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SurahReaderScreen(
          surah: surah,
          initialAyahNumber: initialAyah,
        ),
      ),
    );
  }

  Future<void> _showImportDialog(BuildContext context) async {
    final ctrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Import Offline Quran JSON Pack'),
        content: TextField(
          controller: ctrl,
          maxLines: 6,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            hintText:
                '{"ayahs": {"1": [{"number":1,"arabic":"...","en":"..."}]}}',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final raw = ctrl.text.trim();
              if (raw.isEmpty) return;
              try {
                final decoded = jsonDecode(raw);
                if (decoded is! Map || decoded['ayahs'] is! Map) {
                  throw const FormatException('Missing ayahs object.');
                }
                await ref
                    .read(preferencesStoreProvider)
                    .saveImportedQuranJson(raw);
                ref.invalidate(quranOfflineDataProvider);
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Offline Quran pack saved locally.'),
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Invalid JSON pack: $e')),
                  );
                }
              }
            },
            child: const Text('Import'),
          ),
        ],
      ),
    );
  }
}
