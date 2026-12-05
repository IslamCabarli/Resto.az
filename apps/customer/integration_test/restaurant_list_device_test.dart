import 'package:customer/app.dart';
import 'package:customer/core/storage/app_storage.dart';
import 'package:customer/features/restaurants/presentation/restaurant_list_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'auth_device_test.dart' show waitFor;

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Prism HTTP: list, debounced search, integer filters, repeat-page guard',
    (tester) async {
      const storage = SecureAppStorage();
      await storage.delete(StorageKeys.token);
      await storage.delete(StorageKeys.locale);
      final container = ProviderContainer();
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const RestoApp(),
        ),
      );
      await waitFor(tester, find.text('42 restoran'));
      await tester.pumpAndSettle();
      await binding.convertFlutterSurfaceToImage();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('restaurant-1')), findsOneWidget);
      await binding.takeScreenshot('restaurants-list-az');
      await tester.enterText(
        find.byKey(const ValueKey('restaurant-search')),
        'Dolma',
      );
      await tester.pump(const Duration(milliseconds: 450));
      await waitFor(tester, find.text('42 restoran'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('open-filters')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('min-budget')), '20,50');
      await tester.enterText(find.byKey(const ValueKey('max-budget')), '50');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, 'Azərbaycan'));
      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();
      await binding.takeScreenshot('restaurants-filters-az');
      await tester.ensureVisible(find.byKey(const ValueKey('apply-filters')));
      await tester.tap(find.byKey(const ValueKey('apply-filters')));
      await tester.pumpAndSettle();
      await waitFor(tester, find.text('42 restoran'));
      final filters = container.read(restaurantFiltersProvider);
      expect(filters.query, 'Dolma');
      expect(filters.minMinor, 2050);
      expect(filters.maxMinor, 5000);
      expect(filters.cuisine, 'azerbaijani');
      expect(filters.discountOnly, isTrue);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('load-more')));
      for (var i = 0; i < 150; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        if (container.read(restaurantListProvider).asData?.value.pageError !=
            null) {
          break;
        }
      }
      expect(
        container.read(restaurantListProvider).requireValue.pageError,
        isNotNull,
      );
      expect(
        container.read(restaurantListProvider).requireValue.page.items.length,
        1,
      );
      await tester.pumpAndSettle();
      await binding.takeScreenshot('restaurants-page-error-az');
      expect(tester.takeException(), isNull);
    },
  );
}
