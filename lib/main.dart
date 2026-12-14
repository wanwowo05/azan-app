import 'package:azan_app/app.dart';
import 'package:azan_app/core/services/timezone_guardian.dart';
import 'package:azan_app/core/storage/local_preferences_store.dart';
import 'package:azan_app/state/app_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest.dart' as tz_data;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tz_data.initializeTimeZones();

  final store = await LocalPreferencesStore.open();
  await TimezoneGuardian.syncAndDetectChange(store);

  runApp(
    ProviderScope(
      overrides: [
        preferencesStoreProvider.overrideWithValue(store),
      ],
      child: const AzanApp(),
    ),
  );
}
