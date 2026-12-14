import 'package:azan_app/core/models/location_models.dart';
import 'package:azan_app/core/models/travel_models.dart';
import 'package:azan_app/core/theme/app_theme.dart';
import 'package:azan_app/core/theme/design_tokens.dart';
import 'package:azan_app/state/app_providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Offline Travel Packs manager: search destination cities from the bundled
/// directory, pre-cache full annual SQLite schedules, activate destinations on
/// arrival, or remove saved packs.
class OfflineTravelPacksScreen extends ConsumerStatefulWidget {
  const OfflineTravelPacksScreen({super.key});

  @override
  ConsumerState<OfflineTravelPacksScreen> createState() =>
      _OfflineTravelPacksScreenState();
}

class _OfflineTravelPacksScreenState
    extends ConsumerState<OfflineTravelPacksScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  bool _citiesLoaded = false;
  String? _cachingCityId;

  @override
  void initState() {
    super.initState();
    _loadCities();
  }

  Future<void> _loadCities() async {
    final store = ref.read(preferencesStoreProvider);
    await ref.read(regionalTimetableServiceProvider).ensureLoaded(
          importedRegionalJson: store.loadImportedRegionalJson(),
        );
    if (mounted) {
      setState(() => _citiesLoaded = true);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.imanColors;
    final settings = ref.watch(appSettingsProvider);
    final savedPacks = ref.watch(travelPacksProvider);
    final timetable = ref.watch(regionalTimetableServiceProvider);
    final savedIds = savedPacks.map((p) => p.cityId).toSet();

    final matchingCities = _citiesLoaded
        ? timetable.searchCities(_query).take(12).toList()
        : const <OfflineCity>[];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Offline Travel Packs'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.xxl,
        ),
        children: [
          // Searchable destination city picker
          Text(
            'PRE-CACHE DESTINATION',
            style: AppTypography.sectionLabelStyle(color: colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.sm),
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
                  'Search any destination city before your flight to store its full annual timetable locally in SQLite.',
                  style: AppTypography.captionStyle(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                          )
                        : null,
                    hintText: 'Search city, country, or zone code...',
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) => setState(() => _query = v),
                ),
                const SizedBox(height: AppSpacing.md),
                if (!_citiesLoaded)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (matchingCities.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                    child: Text(
                      'No offline cities matched "$_query".',
                      style: AppTypography.captionStyle(
                        color: colors.textSecondary,
                      ),
                    ),
                  )
                else
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: AppRadii.mdAll,
                      border: Border.all(
                        color: colors.subtleBorder,
                        width: AppSpacing.hairlineWidth,
                      ),
                    ),
                    child: Column(
                      children: [
                        for (var i = 0; i < matchingCities.length; i++) ...[
                          if (i > 0)
                            Divider(height: 1, color: colors.subtleBorder),
                          _CityPickerRow(
                            city: matchingCities[i],
                            isSaved: savedIds.contains(matchingCities[i].id),
                            isCaching: _cachingCityId == matchingCities[i].id,
                            colors: colors,
                            onCache: () => _cacheCity(matchingCities[i]),
                          ),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.xl),

          // Saved Offline Packs
          Row(
            children: [
              Expanded(
                child: Text(
                  'SAVED OFFLINE PACKS (${savedPacks.length})',
                  style: AppTypography.sectionLabelStyle(
                    color: colors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (savedPacks.isEmpty)
            Container(
              padding: const EdgeInsets.all(AppSpacing.xl),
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
                  Icon(
                    Icons.luggage_outlined,
                    size: 28,
                    color: colors.textSecondary,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'No destinations cached yet',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Tap "Pre-Cache Offline Pack" on any city above to store a full year of offline prayer times.',
                    textAlign: TextAlign.center,
                    style: AppTypography.captionStyle(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            )
          else
            Container(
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
                  for (var i = 0; i < savedPacks.length; i++) ...[
                    if (i > 0) Divider(height: 1, color: colors.subtleBorder),
                    _SavedPackTile(
                      pack: savedPacks[i],
                      isActive:
                          settings.location.label == savedPacks[i].cityName &&
                              settings.location.country == savedPacks[i].country,
                      colors: colors,
                      onActivate: () => _activatePack(savedPacks[i]),
                      onDelete: () => _deletePack(savedPacks[i]),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _cacheCity(OfflineCity city) async {
    HapticFeedback.lightImpact();
    setState(() => _cachingCityId = city.id);
    try {
      await ref.read(travelPacksProvider.notifier).addAndCachePack(city);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Cached annual offline pack for ${city.name}.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _cachingCityId = null);
    }
  }

  Future<void> _activatePack(OfflineTravelPack pack) async {
    HapticFeedback.mediumImpact();
    await ref.read(travelPacksProvider.notifier).activatePack(pack);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Active destination switched to ${pack.cityName}.',
          ),
        ),
      );
    }
  }

  Future<void> _deletePack(OfflineTravelPack pack) async {
    HapticFeedback.selectionClick();
    await ref.read(travelPacksProvider.notifier).removePack(pack.cityId);
  }
}

class _CityPickerRow extends StatelessWidget {
  final OfflineCity city;
  final bool isSaved;
  final bool isCaching;
  final ImanThemeColors colors;
  final VoidCallback onCache;

  const _CityPickerRow({
    required this.city,
    required this.isSaved,
    required this.isCaching,
    required this.colors,
    required this.onCache,
  });

  @override
  Widget build(BuildContext context) {
    final offsetSign = city.utcOffsetHours >= 0 ? '+' : '';
    final zoneText =
        city.regionalZoneCode != null && city.regionalZoneCode!.isNotEmpty
            ? ' • ${city.regionalZoneCode}'
            : '';

    return Padding(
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
                  '${city.name}, ${city.country}',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${city.recommendedMethod.displayName} • UTC$offsetSign${city.utcOffsetHours.toStringAsFixed(1)}$zoneText',
                  style: AppTypography.captionStyle(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          if (isCaching)
            const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else
            OutlinedButton(
              onPressed: onCache,
              child: Text(
                isSaved ? 'Refresh Pack' : 'Pre-Cache Offline Pack',
              ),
            ),
        ],
      ),
    );
  }
}

class _SavedPackTile extends StatelessWidget {
  final OfflineTravelPack pack;
  final bool isActive;
  final ImanThemeColors colors;
  final VoidCallback onActivate;
  final VoidCallback onDelete;

  const _SavedPackTile({
    required this.pack,
    required this.isActive,
    required this.colors,
    required this.onActivate,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final offsetSign = pack.utcOffsetHours >= 0 ? '+' : '';
    final zoneLabel =
        pack.zoneCode != null && pack.zoneCode!.isNotEmpty ? ' • ${pack.zoneCode}' : '';

    return Container(
      color: isActive ? colors.activeRowTint : Colors.transparent,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${pack.cityName}, ${pack.country}',
                      style: AppTypography.prayerNameStyle(
                        color: colors.textPrimary,
                        isActive: true,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${pack.method.displayName}$zoneLabel',
                      style: AppTypography.captionStyle(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Delete Pack',
                icon: Icon(
                  Icons.delete_outline_rounded,
                  color: colors.textSecondary,
                ),
                onPressed: onDelete,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.xs,
            children: [
              Text(
                'UTC$offsetSign${pack.utcOffsetHours.toStringAsFixed(1)}',
                style: AppTypography.captionStyle(color: colors.textSecondary),
              ),
              Text(
                '${pack.cachedDaysCount} cached days (${pack.cachedYear})',
                style: AppTypography.captionStyle(color: colors.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              if (isActive)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: colors.activeRowTint,
                    borderRadius: AppRadii.smAll,
                    border: Border.all(
                      color: colors.accent,
                      width: AppSpacing.hairlineWidth,
                    ),
                  ),
                  child: Text(
                    'Active Destination',
                    style: AppTypography.captionStyle(color: colors.accent)
                        .copyWith(fontWeight: FontWeight.w700),
                  ),
                )
              else
                FilledButton(
                  onPressed: onActivate,
                  child: const Text('Activate Destination'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
