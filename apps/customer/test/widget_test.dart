import 'package:customer/app.dart';
import 'package:customer/core/l10n/locale_controller.dart';
import 'package:customer/core/storage/app_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';

void main() {
  for (final entry in {
    'az': 'Bakının dadını kəşf et',
    'en': 'Discover the taste of Baku',
    'ru': 'Откройте вкус Баку',
  }.entries) {
    testWidgets('Starts in ${entry.key}', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storageProvider.overrideWithValue(MemoryStorage()),
            initialLocaleProvider.overrideWithValue(entry.key),
          ],
          child: const RestoApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(entry.value), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('Language selection persists and updates UI', (tester) async {
    final storage = MemoryStorage();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [storageProvider.overrideWithValue(storage)],
        child: const RestoApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English').last);
    await tester.pumpAndSettle();
    expect(find.text('Discover the taste of Baku'), findsOneWidget);
    expect(storage.values[StorageKeys.locale], 'en');
  });
  for (final locale in ['az', 'en', 'ru']) {
    testWidgets('Foundation fits 320 px in $locale', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storageProvider.overrideWithValue(MemoryStorage()),
            initialLocaleProvider.overrideWithValue(locale),
          ],
          child: const RestoApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byType(DropdownButtonFormField<String>),
        120,
        scrollable: find
            .descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
