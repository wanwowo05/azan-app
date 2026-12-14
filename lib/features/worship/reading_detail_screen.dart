import 'dart:convert';

import 'package:azan_app/core/theme/app_theme.dart';
import 'package:azan_app/core/theme/design_tokens.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

class ReadingEntry {
  final String id;
  final String category;
  final String title;
  final String arabic;
  final String transliteration;
  final String translation;
  final int repeatCount;

  const ReadingEntry({
    required this.id,
    required this.category,
    required this.title,
    required this.arabic,
    required this.transliteration,
    required this.translation,
    required this.repeatCount,
  });

  factory ReadingEntry.fromJson(Map<String, dynamic> json) {
    return ReadingEntry(
      id: json['id']?.toString() ?? '',
      category: json['category']?.toString() ?? 'General',
      title: json['title']?.toString() ?? '',
      arabic: json['arabic']?.toString() ?? '',
      transliteration: json['transliteration']?.toString() ?? '',
      translation: json['translation']?.toString() ?? '',
      repeatCount: (json['repeatCount'] as num?)?.toInt() ?? 1,
    );
  }
}

class ReadingCollection {
  final String key;
  final String title;
  final String subtitle;
  final List<ReadingEntry> items;

  const ReadingCollection({
    required this.key,
    required this.title,
    required this.subtitle,
    required this.items,
  });
}

/// Interactive distraction-free reader for Al-Mathurat, Manzil, Hisnul Muslim,
/// After-Solah Remembrance, and Daily Dzikr.
class ReadingDetailScreen extends StatefulWidget {
  final String collectionKey;

  const ReadingDetailScreen({
    super.key,
    required this.collectionKey,
  });

  @override
  State<ReadingDetailScreen> createState() => _ReadingDetailScreenState();
}

class _ReadingDetailScreenState extends State<ReadingDetailScreen> {
  ReadingCollection? _collection;
  String _selectedCategory = 'All';
  final Map<String, int> _remainingById = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final raw =
        await rootBundle.loadString('assets/readings/worship_readings.json');
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final collections = decoded['collections'] as Map<String, dynamic>? ?? {};
    final node = collections[widget.collectionKey] as Map<String, dynamic>?;
    if (node != null) {
      final items = (node['items'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(ReadingEntry.fromJson)
          .toList();
      for (final item in items) {
        _remainingById[item.id] = item.repeatCount;
      }
      _collection = ReadingCollection(
        key: widget.collectionKey,
        title: node['title']?.toString() ?? '',
        subtitle: node['subtitle']?.toString() ?? '',
        items: items,
      );
    }
    if (mounted) setState(() => _loading = false);
  }

  void _tapItem(ReadingEntry item) {
    final current = _remainingById[item.id] ?? item.repeatCount;
    if (current <= 0) return;
    final next = current - 1;
    if (next == 0) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.lightImpact();
    }
    setState(() => _remainingById[item.id] = next);
  }

  void _resetAll() {
    if (_collection == null) return;
    HapticFeedback.selectionClick();
    setState(() {
      for (final item in _collection!.items) {
        _remainingById[item.id] = item.repeatCount;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.imanColors;
    if (_loading) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final col = _collection;
    if (col == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Readings')),
        body: const Center(child: Text('Collection not found.')),
      );
    }

    final categories = <String>{'All', ...col.items.map((e) => e.category)};
    final visibleItems = _selectedCategory == 'All'
        ? col.items
        : col.items.where((e) => e.category == _selectedCategory).toList();

    final completedCount = col.items
        .where((e) => (_remainingById[e.id] ?? e.repeatCount) == 0)
        .length;
    final progress =
        col.items.isEmpty ? 0.0 : completedCount / col.items.length;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          col.title,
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
            tooltip: 'Reset Counters',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _resetAll,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 40),
        children: [
          Text(
            col.subtitle,
            style: AppTypography.captionStyle(color: colors.textSecondary),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 3,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(1.5),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 3,
                color: colors.accent,
                backgroundColor: colors.subtleBorder,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$completedCount of ${col.items.length} completed · Tap any card to count down',
            style: AppTypography.captionStyle(color: colors.textSecondary),
          ),
          if (categories.length > 2) ...[
            const SizedBox(height: 14),
            SizedBox(
              height: 36,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final cat in categories)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: InkWell(
                        borderRadius: AppRadii.smAll,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _selectedCategory = cat);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: _selectedCategory == cat
                                ? colors.activeRowTint
                                : colors.cardSurface,
                            borderRadius: AppRadii.smAll,
                            border: Border.all(
                              color: _selectedCategory == cat
                                  ? colors.accent
                                  : colors.subtleBorder,
                              width: AppSpacing.hairlineWidth,
                            ),
                          ),
                          child: Text(
                            cat,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: _selectedCategory == cat
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: _selectedCategory == cat
                                  ? colors.accent
                                  : colors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          for (final item in visibleItems) ...[
            _buildReadingCard(context, item, colors),
            const SizedBox(height: 14),
          ],
        ],
      ),
    );
  }

  Widget _buildReadingCard(
    BuildContext context,
    ReadingEntry item,
    ImanThemeColors colors,
  ) {
    final rem = _remainingById[item.id] ?? item.repeatCount;
    final done = rem <= 0;

    return Card(
      child: InkWell(
        onTap: () => _tapItem(item),
        borderRadius: AppRadii.lgAll,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      item.title,
                      style: AppTypography.prayerNameStyle(
                        color: colors.textPrimary,
                        isActive: true,
                      ).copyWith(fontSize: 16),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: done ? colors.accent : colors.activeRowTint,
                      borderRadius: AppRadii.smAll,
                      border: Border.all(
                        color: done ? colors.accent : colors.subtleBorder,
                        width: AppSpacing.hairlineWidth,
                      ),
                    ),
                    child: Text(
                      done ? 'Done ✓' : '${rem}x left',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: done ? colors.cardSurface : colors.accent,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                item.arabic,
                textAlign: TextAlign.right,
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontSize: 23,
                  height: 1.85,
                  color: done ? colors.textSecondary : colors.textPrimary,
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
                item.transliteration,
                style: TextStyle(
                  fontSize: 13,
                  color: colors.accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                item.translation,
                style: AppTypography.captionStyle(
                  color: colors.textSecondary,
                ).copyWith(fontSize: 13, height: 1.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
