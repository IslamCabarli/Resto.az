// Use only on a disposable Android emulator against the LOCAL demo backend.
// Run the same APK twice, returning to it after the first external map opens.
import 'package:customer/app.dart';
import 'package:customer/core/api/api_client.dart';
import 'package:customer/core/l10n/locale_controller.dart';
import 'package:customer/core/storage/app_storage.dart';
import 'package:customer/features/restaurants/data/restaurant_links.dart';
import 'package:customer/features/restaurants/domain/restaurant.dart';
import 'package:customer/features/restaurants/presentation/restaurant_detail_providers.dart';
import 'package:customer/features/restaurants/presentation/restaurant_list_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../test/support/fakes.dart' show MemoryStorage;
import 'auth_device_test.dart' show waitFor;

class _MapProbe implements LinkLauncher {
  final launches = <({Uri uri, LaunchMode mode})>[];
  final success = <bool>[];

  @override
  Future<bool> launch(Uri uri, LaunchMode mode) async {
    launches.add((uri: uri, mode: mode));
    final opened = await const DeviceLinkLauncher().launch(uri, mode);
    success.add(opened);
    return opened;
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('LOCAL real discovery: guest filters, detail, reviews, directions', (
    tester,
  ) async {
    const key = 'test.t07.discovery.map';
    const probeStorage = SecureAppStorage();
    final waze = await probeStorage.read(key) == 'waze';
    final launcher = _MapProbe();
    final c = ProviderContainer(
      overrides: [
        storageProvider.overrideWithValue(MemoryStorage()),
        linkLauncherProvider.overrideWithValue(launcher),
      ],
    );
    addTearDown(c.dispose);
    final config = c.read(configProvider);
    expect(config.apiBaseUrl, 'http://10.0.2.2:8000/api/v1/');
    expect(config.discoveryBaseUrl, config.apiBaseUrl);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: c, child: const RestoApp()),
    );
    await waitFor(tester, find.text('5 restoran'));
    await tester.pumpAndSettle();
    RestaurantPage page() => c.read(restaurantListProvider).requireValue.page;
    expect(page().items.map((r) => r.averageMinor), [
      2670,
      2820,
      2970,
      3120,
      3270,
    ]);
    expect(page().items.map((r) => r.id).toSet(), hasLength(5));
    final id = page().items.first.id;
    Future<void> input(String field, String text) async {
      tester.binding.focusedEditable = null;
      await tester.enterText(find.byKey(ValueKey(field)), text);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
    }

    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    if (!waze) {
      for (final entry in {
        'en': 'Demo Pomegranate Garden',
        'ru': 'Демо Гранатовый сад',
        'az': 'Demo Nar Bağı',
      }.entries) {
        await c.read(localeProvider.notifier).select(entry.key);
        await waitFor(tester, find.text(entry.value));
        expect(page().items.first.name, entry.value);
      }
      await input('restaurant-search', 't07-none-found');
      await waitFor(
        tester,
        find.text('Uyğun restoran tapılmadı. Axtarışı və filtrləri dəyişin.'),
      );
      expect(page().meta.total, 0);
      await input('restaurant-search', 'Nar Bağı');
      await waitFor(tester, find.text('1 restoran'));
      expect(page().items.single.id, id);
      await input('restaurant-search', '');
      await waitFor(tester, find.text('5 restoran'));
      await tap(find.byKey(const ValueKey('open-filters')));
      await input('max-budget', '28,20');
      await tap(find.widgetWithText(ChoiceChip, 'Azərbaycan (demo)'));
      await tap(find.byType(SwitchListTile));
      await tap(find.byKey(const ValueKey('apply-filters')));
      await waitFor(tester, find.text('2 restoran'));
      expect(c.read(restaurantFiltersProvider).cuisine, 'demo-azerbaijani');
      expect(c.read(restaurantFiltersProvider).discountOnly, isTrue);
      expect(page().items.map((r) => r.averageMinor), [2670, 2820]);
      final api = c.read(publicApiClientProvider);
      for (final n in [1, 2]) {
        final result = jsonObject(
          await api.request(
            'restaurants',
            authenticated: false,
            queryParameters: {'page': n, 'per_page': 2},
          ),
        );
        final meta = PageMeta.fromJson(result['meta']);
        expect((meta.page, meta.perPage, meta.total), (n, 2, 5));
        expect(
          (result['data'] as List)
              .map(Restaurant.fromJson)
              .map((r) => r.averageMinor),
          n == 1 ? [2670, 2820] : [2970, 3120],
        );
      }
      debugPrint('RESTO_T07_LIST_LOCALES_EMPTY_FILTERS_PAGING_PASS');
    }
    await tap(find.byKey(ValueKey('restaurant-$id')));
    await waitFor(tester, find.byKey(const ValueKey('restaurant-name')));
    await tester.pumpAndSettle();
    final detail = c.read(restaurantDetailProvider(id)).requireValue;
    expect(detail.name, 'Demo Nar Bağı');
    expect(detail.coordinates!.latitude, 40.3667);
    expect(detail.coordinates!.longitude, 49.8372);
    await tester.drag(find.byType(ListView).first, const Offset(0, -900));
    await tester.pumpAndSettle();
    await waitFor(tester, find.text('Hələ rəy yoxdur.'));
    expect(c.read(restaurantReviewsProvider(id)).requireValue, isEmpty);
    debugPrint('RESTO_T07_DETAIL_EMPTY_REVIEWS_PASS');
    final button = find.byKey(ValueKey(waze ? 'waze' : 'google-maps'));
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    for (var i = 0; i < 100 && !launcher.success.contains(true); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    expect(launcher.success.last, isTrue);
    expect(
      launcher.launches.last.uri.queryParameters[waze ? 'll' : 'destination'],
      '40.3667,49.8372',
    );
    expect(
      launcher.launches.first.mode,
      LaunchMode.externalNonBrowserApplication,
    );
    if (waze) {
      expect(launcher.launches.last.uri.host, 'waze.com');
      await probeStorage.delete(key);
      debugPrint(
        'RESTO_T07_WAZE_${launcher.launches.length == 2 ? 'FALLBACK' : 'NATIVE'}_PASS',
      );
    } else {
      expect(launcher.launches.last.uri.host, 'www.google.com');
      await probeStorage.write(key, 'waze');
      debugPrint(
        'RESTO_T07_GOOGLE_${launcher.launches.length == 2 ? 'FALLBACK' : 'NATIVE'}_PASS',
      );
    }
  });
}
