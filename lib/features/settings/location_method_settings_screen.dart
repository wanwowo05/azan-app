import 'package:azan_app/core/models/location_models.dart';
import 'package:azan_app/core/models/prayer_models.dart';
import 'package:azan_app/core/models/travel_models.dart';
import 'package:azan_app/core/theme/app_theme.dart';
import 'package:azan_app/core/theme/design_tokens.dart';
import 'package:azan_app/state/app_providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Location Mode (Automatic GPS vs Fixed Offline), Home Base & Musafir Controls,
/// Official Regional Authority selector (JAKIM, MUIS, KHEU, KEMENAG, FIANZ),
/// Global Calculation Methods, Custom angle/offset fine-tuning, and Sunnah windows.
class LocationMethodSettingsScreen extends ConsumerStatefulWidget {
  const LocationMethodSettingsScreen({super.key});

  @override
  ConsumerState<LocationMethodSettingsScreen> createState() =>
      _LocationMethodSettingsScreenState();
}

class _LocationMethodSettingsScreenState
    extends ConsumerState<LocationMethodSettingsScreen> {
  bool _detectingGps = false;

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final travel = settings.travel;
    final musafirStatus = ref.watch(musafirStatusProvider);
    final timetable = ref.watch(regionalTimetableServiceProvider);
    final colors = context.imanColors;
    final thresholdKm = travel.distanceThresholdKm.clamp(70.0, 100.0);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Location & Prayer Engine',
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
              'LOCATION MODE',
              style: AppTypography.sectionLabelStyle(color: colors.textSecondary),
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SegmentedButton<LocationMode>(
                    segments: const [
                      ButtonSegment(
                        value: LocationMode.automaticGps,
                        label: Text('Auto GPS'),
                        icon: Icon(Icons.my_location_rounded, size: 17),
                      ),
                      ButtonSegment(
                        value: LocationMode.fixedOffline,
                        label: Text('Fixed Offline'),
                        icon: Icon(Icons.pin_drop_outlined, size: 17),
                      ),
                    ],
                    selected: {settings.location.mode},
                    onSelectionChanged: (sel) async {
                      HapticFeedback.selectionClick();
                      final mode = sel.first;
                      if (mode == LocationMode.automaticGps) {
                        await _detectGps();
                      } else {
                        await ref
                            .read(appSettingsProvider.notifier)
                            .updateLocation(
                              settings.location
                                  .copyWith(mode: LocationMode.fixedOffline),
                            );
                      }
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const Divider(height: 1),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      '${settings.location.label} (${settings.location.country})',
                      style: AppTypography.prayerNameStyle(
                        color: colors.textPrimary,
                        isActive: true,
                      ),
                    ),
                    subtitle: Text(
                      'Lat ${settings.location.latitude.toStringAsFixed(4)}, '
                      'Lng ${settings.location.longitude.toStringAsFixed(4)} • '
                      'UTC${settings.location.utcOffsetHours >= 0 ? '+' : ''}${settings.location.utcOffsetHours}',
                      style: AppTypography.captionStyle(
                        color: colors.textSecondary,
                      ),
                    ),
                    trailing: _detectingGps
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: colors.accent,
                            ),
                          )
                        : Icon(Icons.public_rounded, color: colors.accent),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.search_rounded, size: 18),
                          label: const Text('Offline Cities'),
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            _showOfflineCityPicker(
                              context,
                              searchHint:
                                  'Search city, country, or JAKIM/MUIS/FIANZ zone',
                              onCitySelected: (city) async {
                                await ref
                                    .read(appSettingsProvider.notifier)
                                    .updateLocation(
                                      city.toUserLocation(),
                                      recommendedMethod: city.recommendedMethod,
                                    );
                              },
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(
                            Icons.edit_location_alt_outlined,
                            size: 18,
                          ),
                          label: const Text('Manual Lat/Lng'),
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            _showManualCoordsDialog(context);
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Home Base & Traveller (Musafir) Controls
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Text(
              'HOME BASE & TRAVELLER (MUSAFIR)',
              style: AppTypography.sectionLabelStyle(color: colors.textSecondary),
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.home_outlined,
                        color: colors.accent,
                        size: 20,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              travel.homeBase == null
                                  ? 'Home Base Not Set'
                                  : '${travel.homeBase!.label}${travel.homeBase!.country.isNotEmpty ? ', ${travel.homeBase!.country}' : ''}',
                              style: AppTypography.prayerNameStyle(
                                color: colors.textPrimary,
                                isActive: travel.homeBase != null,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              travel.homeBase == null
                                  ? 'Designate your home city to detect Musafir travel distance automatically.'
                                  : 'Lat ${travel.homeBase!.latitude.toStringAsFixed(4)}, '
                                      'Lng ${travel.homeBase!.longitude.toStringAsFixed(4)}',
                              style: AppTypography.captionStyle(
                                color: colors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (travel.homeBase != null)
                        TextButton(
                          onPressed: () async {
                            HapticFeedback.selectionClick();
                            await ref
                                .read(appSettingsProvider.notifier)
                                .setHomeBase(null);
                          },
                          child: const Text('Clear'),
                        ),
                    ],
                  ),
                  if (musafirStatus.hasHomeBase &&
                      musafirStatus.distanceFromHomeKm != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: musafirStatus.isDistanceEligible
                            ? colors.activeRowTint
                            : colors.bodyBackground,
                        borderRadius: AppRadii.mdAll,
                        border: Border.all(
                          color: musafirStatus.isDistanceEligible
                              ? colors.accent.withAlpha(90)
                              : colors.subtleBorder,
                          width: AppSpacing.hairlineWidth,
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${musafirStatus.distanceFromHomeKm!.toStringAsFixed(1)} km from Home Base',
                              style: AppTypography.prayerTimeStyle(
                                color: colors.textPrimary,
                                isActive: true,
                              ).copyWith(fontSize: 13.5),
                            ),
                          ),
                          Text(
                            musafirStatus.isDistanceEligible
                                ? 'Musafir eligible'
                                : 'Within ${thresholdKm.round()} km',
                            style: AppTypography.captionStyle(
                              color: musafirStatus.isDistanceEligible
                                  ? colors.accent
                                  : colors.textSecondary,
                            ).copyWith(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.my_location_rounded, size: 17),
                          label: const Text('Use Current'),
                          onPressed: () async {
                            HapticFeedback.selectionClick();
                            final home = HomeBaseLocation.fromUserLocation(
                              settings.location,
                            );
                            await ref
                                .read(appSettingsProvider.notifier)
                                .setHomeBase(home);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Home Base set to ${home.label}',
                                  ),
                                ),
                              );
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.location_city_outlined, size: 17),
                          label: const Text('Pick City'),
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            _showOfflineCityPicker(
                              context,
                              searchHint: 'Select Home Base city',
                              onCitySelected: (city) async {
                                final home = HomeBaseLocation(
                                  label: city.name,
                                  country: city.country,
                                  latitude: city.latitude,
                                  longitude: city.longitude,
                                );
                                await ref
                                    .read(appSettingsProvider.notifier)
                                    .setHomeBase(home);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Home Base set to ${city.name}',
                                      ),
                                    ),
                                  );
                                }
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const Divider(height: 1),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Musafir Distance Threshold'),
                          Text(
                            'Default 81 km (slider 70–100 km)',
                            style: AppTypography.captionStyle(
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        '${thresholdKm.round()} km',
                        style: AppTypography.prayerTimeStyle(
                          color: colors.accent,
                          isActive: true,
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: thresholdKm,
                    min: 70.0,
                    max: 100.0,
                    divisions: 30,
                    label: '${thresholdKm.round()} km',
                    onChanged: (v) => ref
                        .read(appSettingsProvider.notifier)
                        .setMusafirThresholdKm(v),
                    onChangeEnd: (_) => HapticFeedback.selectionClick(),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Traveller (Musafir) Mode'),
                    subtitle: Text(
                      "Display Jamak Taqdim / Ta'khir windows and 2-rakaat Qasr reminders",
                      style: AppTypography.captionStyle(
                        color: colors.textSecondary,
                      ),
                    ),
                    value: travel.musafirModeEnabled,
                    onChanged: (val) {
                      HapticFeedback.selectionClick();
                      ref
                          .read(appSettingsProvider.notifier)
                          .setMusafirMode(val);
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Official Regional Authority & Zone
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Text(
              'OFFICIAL REGIONAL TIMETABLE AUTHORITY',
              style: AppTypography.sectionLabelStyle(color: colors.textSecondary),
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownButtonFormField<RegionalAuthority>(
                    initialValue: settings.regionalAuthority,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      labelText: 'Regional Authority',
                    ),
                    items: RegionalAuthority.values
                        .map(
                          (a) => DropdownMenuItem(
                            value: a,
                            child: Text(a.fullName),
                          ),
                        )
                        .toList(),
                    onChanged: (auth) async {
                      if (auth == null) return;
                      HapticFeedback.selectionClick();
                      final zones = timetable.zonesFor(auth);
                      final nextZone =
                          zones.isNotEmpty ? zones.first.code : null;
                      await ref
                          .read(appSettingsProvider.notifier)
                          .updateLocation(
                            settings.location.copyWith(
                              regionalAuthority: auth,
                              regionalZoneCode: nextZone,
                              clearZoneCode: auth == RegionalAuthority.none,
                            ),
                            recommendedMethod: auth.defaultMethod,
                          );
                    },
                  ),
                  if (settings.regionalAuthority != RegionalAuthority.none &&
                      timetable
                          .zonesFor(settings.regionalAuthority)
                          .isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.md),
                    DropdownButtonFormField<String>(
                      initialValue: timetable
                              .zonesFor(settings.regionalAuthority)
                              .any((z) =>
                                  z.code == settings.location.regionalZoneCode)
                          ? settings.location.regionalZoneCode
                          : timetable
                              .zonesFor(settings.regionalAuthority)
                              .first
                              .code,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        labelText: 'Official Zone / District',
                      ),
                      items: timetable
                          .zonesFor(settings.regionalAuthority)
                          .map(
                            (z) => DropdownMenuItem(
                              value: z.code,
                              child: Text(
                                '${z.code} — ${z.description}',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (code) async {
                        if (code == null) return;
                        HapticFeedback.selectionClick();
                        await ref
                            .read(appSettingsProvider.notifier)
                            .updateLocation(
                              settings.location.copyWith(
                                regionalZoneCode: code,
                              ),
                            );
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Calculation Method & Custom Angles
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Text(
              'CALCULATION METHOD & JURISTIC RULES',
              style: AppTypography.sectionLabelStyle(color: colors.textSecondary),
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownButtonFormField<CalculationMethod>(
                    initialValue: settings.calculationMethod,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      labelText: 'Calculation Method',
                    ),
                    items: CalculationMethod.values
                        .map(
                          (m) => DropdownMenuItem(
                            value: m,
                            child: Text(m.displayName),
                          ),
                        )
                        .toList(),
                    onChanged: (m) {
                      if (m != null) {
                        HapticFeedback.selectionClick();
                        ref
                            .read(appSettingsProvider.notifier)
                            .setCalculationMethod(m);
                      }
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  DropdownButtonFormField<AsrMadhab>(
                    initialValue: settings.customParams.madhab,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      labelText: 'Asr Juristic School',
                    ),
                    items: AsrMadhab.values
                        .map(
                          (m) => DropdownMenuItem(
                            value: m,
                            child: Text(m.displayName),
                          ),
                        )
                        .toList(),
                    onChanged: (m) {
                      if (m != null) {
                        HapticFeedback.selectionClick();
                        ref
                            .read(appSettingsProvider.notifier)
                            .updateCustomParams(
                              settings.customParams.copyWith(madhab: m),
                            );
                      }
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  DropdownButtonFormField<HighLatitudeRule>(
                    initialValue: settings.customParams.highLatitudeRule,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      labelText: 'High-Latitude Adjustment',
                    ),
                    items: HighLatitudeRule.values
                        .map(
                          (r) => DropdownMenuItem(
                            value: r,
                            child: Text(r.displayName),
                          ),
                        )
                        .toList(),
                    onChanged: (r) {
                      if (r != null) {
                        HapticFeedback.selectionClick();
                        ref
                            .read(appSettingsProvider.notifier)
                            .updateCustomParams(
                              settings.customParams
                                  .copyWith(highLatitudeRule: r),
                            );
                      }
                    },
                  ),
                  if (settings.calculationMethod ==
                      CalculationMethod.custom) ...[
                    const SizedBox(height: AppSpacing.md),
                    const Divider(height: 1),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Fajr Twilight Angle: ${settings.customParams.fajrAngle.toStringAsFixed(1)}°',
                      style: AppTypography.captionStyle(
                        color: colors.textPrimary,
                      ),
                    ),
                    Slider(
                      value: settings.customParams.fajrAngle,
                      min: 12.0,
                      max: 22.0,
                      divisions: 20,
                      onChanged: (v) => ref
                          .read(appSettingsProvider.notifier)
                          .updateCustomParams(
                            settings.customParams.copyWith(fajrAngle: v),
                          ),
                    ),
                    Text(
                      'Isha Twilight Angle: ${settings.customParams.ishaAngle.toStringAsFixed(1)}°',
                      style: AppTypography.captionStyle(
                        color: colors.textPrimary,
                      ),
                    ),
                    Slider(
                      value: settings.customParams.ishaAngle,
                      min: 12.0,
                      max: 22.0,
                      divisions: 20,
                      onChanged: (v) => ref
                          .read(appSettingsProvider.notifier)
                          .updateCustomParams(
                            settings.customParams.copyWith(
                              ishaAngle: v,
                              clearIshaInterval: true,
                            ),
                          ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Sunnah Windows Visibility
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Text(
              'VISIBLE SUNNAH & FASTING WINDOWS',
              style: AppTypography.sectionLabelStyle(color: colors.textSecondary),
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < _sunnahWindows.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(_sunnahWindows[i].displayName),
                      value: settings.visibleSunnahWindows
                          .contains(_sunnahWindows[i]),
                      onChanged: (val) {
                        HapticFeedback.selectionClick();
                        ref
                            .read(appSettingsProvider.notifier)
                            .toggleSunnahWindow(_sunnahWindows[i], val);
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Per-Prayer Minute Offsets
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Text(
              'MANUAL MINUTE FINE-TUNING',
              style: AppTypography.sectionLabelStyle(color: colors.textSecondary),
            ),
          ),
          Card(
            child: ExpansionTile(
              title: const Text(
                'Per-Prayer Offset (±15m)',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5),
              ),
              children: [
                for (final w in const [
                  PrayerWindow.fajr,
                  PrayerWindow.sunrise,
                  PrayerWindow.dhuhr,
                  PrayerWindow.asr,
                  PrayerWindow.maghrib,
                  PrayerWindow.isha,
                ]) ...[
                  const Divider(height: 1),
                  ListTile(
                    title: Text(w.displayName),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.remove_circle_outline),
                          onPressed: () => _adjustOffset(w, -1),
                        ),
                        SizedBox(
                          width: 44,
                          child: Text(
                            '${settings.customParams.offsetFor(w)}m',
                            textAlign: TextAlign.center,
                            style: AppTypography.prayerTimeStyle(
                              color: colors.textPrimary,
                              isActive: true,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.add_circle_outline),
                          onPressed: () => _adjustOffset(w, 1),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  static const List<PrayerWindow> _sunnahWindows = [
    PrayerWindow.suhoor,
    PrayerWindow.imsak,
    PrayerWindow.sunrise,
    PrayerWindow.ishraq,
    PrayerWindow.duha,
    PrayerWindow.qiyam,
  ];

  Future<void> _adjustOffset(PrayerWindow w, int delta) async {
    HapticFeedback.selectionClick();
    final params = ref.read(appSettingsProvider).customParams;
    final nextMap = Map<PrayerWindow, int>.from(params.manualOffsetsMinutes);
    final updated = ((nextMap[w] ?? 0) + delta).clamp(-15, 15);
    nextMap[w] = updated;
    await ref
        .read(appSettingsProvider.notifier)
        .updateCustomParams(params.copyWith(manualOffsetsMinutes: nextMap));
  }

  Future<void> _detectGps() async {
    setState(() => _detectingGps = true);
    final timetable = ref.read(regionalTimetableServiceProvider);
    await timetable.ensureLoaded();
    final result = await ref
        .read(locationServiceProvider)
        .detectCurrentLocation(offlineCities: timetable.cities);

    if (!mounted) return;
    setState(() => _detectingGps = false);

    if (result.location != null) {
      await ref.read(appSettingsProvider.notifier).updateLocation(
            result.location!,
            recommendedMethod: result.nearestCity?.recommendedMethod,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('GPS updated: ${result.location!.label}'),
          ),
        );
      }
    } else if (result.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.errorMessage!)),
      );
    }
  }

  Future<void> _showOfflineCityPicker(
    BuildContext context, {
    required String searchHint,
    required Future<void> Function(OfflineCity city) onCitySelected,
  }) async {
    final timetable = ref.read(regionalTimetableServiceProvider);
    await timetable.ensureLoaded();
    if (!context.mounted) return;

    var query = '';
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final matches = timetable.searchCities(query);
          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.75,
            builder: (_, scrollCtrl) => Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: TextField(
                    autofocus: true,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search_rounded),
                      hintText: searchHint,
                      border: const OutlineInputBorder(),
                    ),
                    onChanged: (v) => setModalState(() => query = v),
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView.separated(
                    controller: scrollCtrl,
                    itemCount: matches.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (_, idx) {
                      final c = matches[idx];
                      return ListTile(
                        title: Text('${c.name}, ${c.country}'),
                        subtitle: Text(
                          c.regionalZoneCode != null
                              ? '${c.regionalAuthority.shortLabel} • ${c.regionalZoneCode}'
                              : c.recommendedMethod.displayName,
                        ),
                        onTap: () async {
                          HapticFeedback.selectionClick();
                          await onCitySelected(c);
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _showManualCoordsDialog(BuildContext context) async {
    final loc = ref.read(appSettingsProvider).location;
    final labelCtrl = TextEditingController(text: loc.label);
    final latCtrl = TextEditingController(text: loc.latitude.toStringAsFixed(4));
    final lngCtrl =
        TextEditingController(text: loc.longitude.toStringAsFixed(4));
    final utcCtrl =
        TextEditingController(text: loc.utcOffsetHours.toStringAsFixed(1));

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Manual Offline Coordinates'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: labelCtrl,
                decoration: const InputDecoration(labelText: 'Location Name'),
              ),
              TextField(
                controller: latCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  signed: true,
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Latitude (-90 to 90)',
                ),
              ),
              TextField(
                controller: lngCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  signed: true,
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Longitude (-180 to 180)',
                ),
              ),
              TextField(
                controller: utcCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  signed: true,
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'UTC Offset (Hours)',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final lat = double.tryParse(latCtrl.text.trim());
              final lng = double.tryParse(lngCtrl.text.trim());
              final utc = double.tryParse(utcCtrl.text.trim());
              if (lat == null ||
                  lng == null ||
                  utc == null ||
                  lat < -90 ||
                  lat > 90 ||
                  lng < -180 ||
                  lng > 180) {
                return;
              }
              await ref.read(appSettingsProvider.notifier).updateLocation(
                    UserLocation(
                      mode: LocationMode.fixedOffline,
                      label: labelCtrl.text.trim().isEmpty
                          ? 'Custom Location'
                          : labelCtrl.text.trim(),
                      country: 'Offline Manual',
                      latitude: lat,
                      longitude: lng,
                      elevation: loc.elevation,
                      utcOffsetHours: utc,
                      timezoneId: 'Manual',
                      regionalAuthority: RegionalAuthority.none,
                      regionalZoneCode: null,
                      updatedAt: DateTime.now(),
                    ),
                  );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
