// Debug-only. Writes a profile name and one public review on the isolated
// LOCAL demo server with one pre-seeded served order. Never use real accounts.
import 'package:customer/app.dart';
import 'package:customer/core/api/api_client.dart';
import 'package:customer/core/storage/app_storage.dart';
import 'package:customer/features/auth/presentation/session_controller.dart';
import 'package:customer/features/restaurants/presentation/restaurant_detail_providers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/support/fakes.dart' show MemoryStorage;
import 'real_auth_device_test.dart' show enterRealAuthFixtureText;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('LOCAL profile, history, review and public detail', (t) async {
    final c = ProviderContainer(
      overrides: [storageProvider.overrideWithValue(MemoryStorage())],
    );
    addTearDown(c.dispose);
    const local = 'http://10.0.2.2:18130/api/v1/';
    final config = c.read(configProvider);
    if (!kDebugMode ||
        !const bool.fromEnvironment('T13_ISOLATED') ||
        config.apiBaseUrl != local ||
        config.discoveryBaseUrl != local) {
      fail('Only the isolated server is allowed');
    }
    Finder key(String s) => find.byKey(ValueKey(s));
    Future<void> visible(Finder f, String tag) async {
      for (var i = 0; i < 350; i++) {
        await t.pump(const Duration(milliseconds: 100));
        if (f.evaluate().isNotEmpty) {
          await t.pumpAndSettle();
          return;
        }
      }
      fail('Timeout at $tag');
    }

    Future<void> press(Finder f) async {
      await t.ensureVisible(f);
      await t.pumpAndSettle();
      await t.tap(f);
      await t.pumpAndSettle();
    }

    Future<void> fill(String field, String value) async {
      t.binding.focusedEditable = null;
      await t.enterText(key(field), value);
      await t.pumpAndSettle();
    }

    await t.pumpWidget(
      UncontrolledProviderScope(container: c, child: const RestoApp()),
    );
    await visible(find.text('5 restoran'), 'catalog');
    await press(find.text('Daxil ol'));
    await enterRealAuthFixtureText(t, const Key('phoneInput'), '501234567');
    await press(key('requestOtp'));
    await visible(key('otpInput'), 'challenge');
    await enterRealAuthFixtureText(t, const Key('otpInput'), '123456');
    await press(key('verifyOtp'));
    await visible(key('edit-name'), 'profile');
    await press(key('edit-name'));
    await fill('profile-name', 'Resto Tester');
    await press(key('save-profile'));
    // find.text also matches the editor while the real PATCH is pending.
    await visible(
      find.byWidgetPredicate((w) => w is Text && w.data == 'Resto Tester'),
      'updated profile',
    );
    expect(key('save-profile'), findsNothing);
    expect(c.read(sessionProvider).asData?.value?.name == 'Resto Tester', true);
    await press(key('history'));
    await visible(key('history-1'), 'history');
    await press(key('history-1'));
    await visible(key('write-review'), 'served order');
    await press(key('write-review'));
    await press(key('rating-5'));
    await fill('review-text', 'Təzə və dadlı');
    await press(key('publish-review'));
    await visible(key('view-reviewed-restaurant'), 'review confirmation');
    await press(key('view-reviewed-restaurant'));
    await visible(key('restaurant-name'), 'restaurant');
    final restaurant = await c.read(restaurantDetailProvider(1).future);
    expect(restaurant.name, 'Demo Nar Bağı');
    expect(restaurant.reviewsCount, 1);
    expect(restaurant.rating, 5);
    final reviews = await c.read(restaurantReviewsProvider(1).future);
    expect(reviews.single.rating, 5);
    expect(reviews.single.userName == 'Resto Tester', true);
    final comment = find.text('Təzə və dadlı');
    await t.dragUntilVisible(
      comment,
      find.byType(Scrollable).first,
      const Offset(0, -240),
    );
    await t.pumpAndSettle();
    expect(comment, findsOneWidget);
    expect(t.takeException(), isNull);
    debugPrint('RESTO_T13_REVIEWS_PASS');
  });
}
