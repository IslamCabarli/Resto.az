import 'dart:async';

import 'package:customer/app.dart';
import 'package:customer/core/l10n/generated/app_localizations.dart';
import 'package:customer/core/router/app_router.dart';
import 'package:customer/features/restaurants/data/restaurant_links.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:resto_core/resto_core.dart';
import 'package:url_launcher/url_launcher.dart';

import 'auth_test.dart' show FakeAuth;
import 'checkout_widget_test.dart' show key;
import 'reviews_profile_test.dart' show loyalty;
import 'support/fakes.dart';
import 'support/restaurant_detail_fakes.dart';

Future<void> showLinks(
  WidgetTester t,
  FakeLinkLauncher launcher, {
  String lang = 'en',
  String route = '/sign-in',
  bool signedIn = false,
  bool narrow = false,
  String base = 'https://api.test:8443/api/v1',
}) async {
  if (narrow) {
    t.view.physicalSize = const Size(320, 700);
    t.view.devicePixelRatio = 1;
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(() {
      t.view.resetPhysicalSize();
      t.view.resetDevicePixelRatio();
      t.platformDispatcher.clearTextScaleFactorTestValue();
    });
  }
  final storage = MemoryStorage();
  if (signedIn) storage.values[StorageKeys.token] = 'test-only';
  final container = ProviderContainer(
    overrides: [
      configProvider.overrideWithValue(
        AppConfig(base, discoveryBaseUrl: 'https://discovery.test/v1'),
      ),
      initialLocaleProvider.overrideWithValue(lang),
      storageProvider.overrideWithValue(storage),
      authRepositoryProvider.overrideWithValue(FakeAuth()),
      linkLauncherProvider.overrideWithValue(launcher),
    ],
  );
  addTearDown(container.dispose);
  final api = FakeAdapter((_) => (200, {'data': loyalty}));
  container.read(dioProvider).httpClientAdapter = api;
  container.read(routerProvider).go(route);
  await t.pumpWidget(
    UncontrolledProviderScope(container: container, child: const RestoApp()),
  );
  await t.pumpAndSettle();
  expect(launcher.calls, isEmpty);
  await t.scrollUntilVisible(
    key('legal-terms'),
    170,
    scrollable: find.byType(Scrollable).first,
  );
  await t.pumpAndSettle();
  expect(
    api.requests.every((r) => r.method == 'GET' && r.path == 'me/loyalty'),
    isTrue,
  );
}

void main() {
  for (final locale in ['az', 'en', 'ru']) {
    for (final (route, signedIn) in [
      ('/sign-in', false),
      ('/profile', false),
      ('/profile', true),
    ]) {
      testWidgets(
        '$locale $route signedIn=$signedIn: public links at 320px and 200% text',
        (t) async {
          final launcher = FakeLinkLauncher();
          await showLinks(
            t,
            launcher,
            lang: locale,
            route: route,
            signedIn: signedIn,
            narrow: true,
          );
          final l = AppLocalizations.of(t.element(key('legal-privacy')));
          expect(find.text(l.privacyPolicy), findsOneWidget);
          expect(find.text(l.termsOfUse), findsOneWidget);
          for (final page in ['privacy', 'terms']) {
            final button = key('legal-$page');
            await t.ensureVisible(button);
            await t.pumpAndSettle();
            await t.tap(button);
            await t.pumpAndSettle();
            expect(launcher.calls.last, (
              uri: Uri.parse('https://api.test:8443/$page#$locale'),
              mode: LaunchMode.externalApplication,
            ));
          }
          expect(launcher.calls, hasLength(2));
          expect(t.takeException(), isNull);
        },
      );
    }
  }
  for (final failure in ['http', 'exception', 'refused']) {
    testWidgets(
      '$failure never falls back to discovery or exposes platform errors',
      (t) async {
        final launcher = FakeLinkLauncher((_, _) {
          if (failure == 'exception') {
            throw StateError('private-platform-message');
          }
          return false;
        });
        await showLinks(
          t,
          launcher,
          base: failure == 'http'
              ? 'http://localhost:8000/api/v1'
              : 'https://api.test/api/v1',
        );
        final l = AppLocalizations.of(t.element(key('legal-terms')));
        await t.tap(key('legal-terms'));
        await t.pumpAndSettle();
        expect(launcher.calls, hasLength(failure == 'http' ? 0 : 1));
        expect(find.text(l.linkUnavailable), findsOneWidget);
        expect(find.textContaining('private-platform-message'), findsNothing);
      },
    );
  }
  testWidgets('only one external request until the launcher finishes', (
    t,
  ) async {
    final gate = Completer<bool>();
    final launcher = FakeLinkLauncher((_, _) => gate.future);
    await showLinks(t, launcher);
    await t.tap(key('legal-privacy'));
    await t.tap(key('legal-terms'));
    await t.pump();
    expect(launcher.calls, hasLength(1));
    await t.pumpWidget(const SizedBox());
    gate.complete(false);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });
}
