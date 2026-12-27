import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:resto_core/resto_core.dart';

import 'checkout_widget_test.dart' as checkout;
import 'restaurant_detail_widget_test.dart' as detail;
import 'support/fakes.dart';
import 'support/restaurant_detail_fakes.dart';

Future<void> reveal(WidgetTester t, Finder button) async {
  await t.scrollUntilVisible(
    button,
    240,
    scrollable: find.byType(Scrollable).first,
  );
  await t.pumpAndSettle();
  expect(button.hitTestable(), findsOneWidget);
  final rect = t.getRect(button);
  expect(rect.left, greaterThanOrEqualTo(0));
  expect(rect.right, lessThanOrEqualTo(320));
  expect(rect.top, greaterThanOrEqualTo(0));
  expect(rect.bottom, lessThanOrEqualTo(700));
  expect(t.takeException(), isNull);
}

void main() {
  for (final (locale, retry, reviews) in [
    ('az', 'Yenidən göndər', 'Rəyləri yenilə'),
    ('ru', 'Отправить снова', 'Обновить отзывы'),
  ]) {
    testWidgets('$locale retry checkout at 320 px and 200%', (t) async {
      final fake = FakeAdapter(
        (r) => r.method == 'POST' ? (503, {}) : (200, {'data': []}),
      );
      await checkout.mount(t, fake, locale: locale, narrow: true);
      await reveal(t, checkout.key('place-order'));
      await checkout.tap(t, checkout.key('place-order'));
      await reveal(t, checkout.key('retry-checkout'));
      expect(find.text(retry), findsOneWidget);
      if (locale == 'az') {
        expect(find.textContaining('Təsdiq alınmadı.'), findsOneWidget);
      }
      expect(fake.requests.where((r) => r.method == 'POST'), hasLength(1));
    });
    testWidgets('$locale retry reviews at 320 px and 200%', (t) async {
      t.view.physicalSize = const Size(320, 700);
      t.view.devicePixelRatio = 1;
      t.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(() {
        t.view.resetPhysicalSize();
        t.view.resetDevicePixelRatio();
        t.platformDispatcher.clearTextScaleFactorTestValue();
      });
      final repo = FakeRestaurantDetail()
        ..reviewsReply = (_) => throw const AppError('network');
      await detail.mountDetail(t, repo, locale: locale);
      await reveal(t, find.text(reviews));
    });
  }
}
