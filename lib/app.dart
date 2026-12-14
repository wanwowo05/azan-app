import 'dart:async';

import 'package:azan_app/core/models/location_models.dart';
import 'package:azan_app/core/services/home_widget_sync_service.dart';
import 'package:azan_app/core/services/timezone_guardian.dart';
import 'package:azan_app/core/theme/app_theme.dart';
import 'package:azan_app/core/theme/design_tokens.dart';
import 'package:azan_app/features/dashboard/dashboard_screen.dart';
import 'package:azan_app/features/notifications/azan_notification_scheduler.dart';
import 'package:azan_app/features/quran/quran_home_screen.dart';
import 'package:azan_app/features/tools/tools_hub_screen.dart';
import 'package:azan_app/features/worship/worship_hub_screen.dart';
import 'package:azan_app/state/app_providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';

class AzanApp extends ConsumerStatefulWidget {
  const AzanApp({super.key});

  @override
  ConsumerState<AzanApp> createState() => _AzanAppState();
}

class _AzanAppState extends ConsumerState<AzanApp>
    with WidgetsBindingObserver {
  int _tabIndex = 0;
  StreamSubscription<Position>? _travelSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncOfflineSystems();
      _configureTravelListener();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _travelSub?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _onAppResumed();
    }
  }

  Future<void> _onAppResumed() async {
    final store = ref.read(preferencesStoreProvider);
    final tzChanged = await TimezoneGuardian.syncAndDetectChange(store);
    if (tzChanged) {
      final loc = ref.read(appSettingsProvider).location;
      if (loc.mode == LocationMode.automaticGps) {
        final offsetHours = DateTime.now().timeZoneOffset.inMinutes / 60.0;
        await ref.read(appSettingsProvider.notifier).updateLocation(
              loc.copyWith(
                utcOffsetHours: offsetHours,
                timezoneId: DateTime.now().timeZoneName,
              ),
            );
      }
      ref.invalidate(annualCacheWarmupProvider);
    }
    await _syncOfflineSystems();
  }

  Future<void> _syncOfflineSystems() async {
    final settings = ref.read(appSettingsProvider);
    final timetable = ref.read(regionalTimetableServiceProvider);
    await timetable.ensureLoaded(
      importedRegionalJson:
          ref.read(preferencesStoreProvider).loadImportedRegionalJson(),
    );

    final todaySchedule = timetable.resolveSchedule(
      date: DateTime.now(),
      settings: settings,
    );
    await HomeWidgetSyncService.sync(
      settings: settings,
      schedule: todaySchedule,
    );
    await ref.read(azanNotificationSchedulerProvider).rescheduleRollingWindow(
          settings: settings,
          timetableService: timetable,
        );
  }

  void _configureTravelListener() {
    final mode = ref.read(appSettingsProvider).location.mode;
    if (mode != LocationMode.automaticGps) return;
    try {
      _travelSub =
          ref.read(locationServiceProvider).watchTravelUpdates().listen(
        (_) async {
          final timetable = ref.read(regionalTimetableServiceProvider);
          final res = await ref
              .read(locationServiceProvider)
              .detectCurrentLocation(offlineCities: timetable.cities);
          if (res.location != null) {
            await ref.read(appSettingsProvider.notifier).updateLocation(
                  res.location!,
                  recommendedMethod: res.nearestCity?.recommendedMethod,
                );
            await _syncOfflineSystems();
          }
        },
        onError: (_) {},
      );
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final platformBrightness = MediaQuery.platformBrightnessOf(context);
    final themeData = AppThemeEngine.buildThemeData(
      settings.theme,
      platformBrightness: platformBrightness,
    );

    final pages = <Widget>[
      DashboardScreen(
        onSwitchTab: (idx) => setState(() => _tabIndex = idx),
      ),
      const QuranHomeScreen(),
      const WorshipHubScreen(),
      const ToolsHubScreen(),
    ];

    final colors = themeData.extension<ImanThemeColors>()!;

    return MaterialApp(
      title: 'Azan Minimal',
      debugShowCheckedModeBanner: false,
      theme: themeData,
      home: Scaffold(
        body: IndexedStack(
          index: _tabIndex,
          children: pages,
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.cardSurface,
            border: Border(
              top: BorderSide(
                color: colors.subtleBorder,
                width: AppSpacing.hairlineWidth,
              ),
            ),
          ),
          child: NavigationBar(
            height: 66,
            backgroundColor: Colors.transparent,
            elevation: 0,
            selectedIndex: _tabIndex,
            onDestinationSelected: (idx) {
              if (idx != _tabIndex) {
                HapticFeedback.selectionClick();
                setState(() => _tabIndex = idx);
              }
            },
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.access_time_outlined),
                selectedIcon: Icon(Icons.access_time_filled_rounded),
                label: 'Today',
              ),
              NavigationDestination(
                icon: Icon(Icons.menu_book_outlined),
                selectedIcon: Icon(Icons.menu_book_rounded),
                label: 'Quran',
              ),
              NavigationDestination(
                icon: Icon(Icons.spa_outlined),
                selectedIcon: Icon(Icons.spa_rounded),
                label: 'Worship',
              ),
              NavigationDestination(
                icon: Icon(Icons.grid_view_outlined),
                selectedIcon: Icon(Icons.grid_view_rounded),
                label: 'Tools',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
