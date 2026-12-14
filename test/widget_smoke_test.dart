import 'package:azan_app/app.dart';
import 'package:azan_app/core/storage/local_preferences_store.dart';
import 'package:azan_app/state/app_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz_data;

void main() {
  testWidgets('AzanApp renders minimalist dashboard and 4 navigation tabs',
      (WidgetTester tester) async {
    tz_data.initializeTimeZones();
    SharedPreferences.setMockInitialValues({});
    final store = await LocalPreferencesStore.open();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          preferencesStoreProvider.overrideWithValue(store),
        ],
        child: const AzanApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.textContaining('UPCOMING'), findsOneWidget);
    expect(find.text('Fajr'), findsOneWidget);
    expect(find.text('Dhuhr'), findsOneWidget);
    expect(find.text('Asr'), findsOneWidget);
    expect(find.text('Maghrib'), findsOneWidget);
    expect(find.text('Isha'), findsOneWidget);

    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Quran'), findsOneWidget);
    expect(find.text('Worship'), findsOneWidget);
    expect(find.text('Tools'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
