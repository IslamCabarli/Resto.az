import 'package:customer/app.dart';
import 'package:customer/core/api/api_client.dart';
import 'package:customer/core/api/app_error.dart';
import 'package:customer/core/config/app_config.dart';
import 'package:customer/core/l10n/generated/app_localizations.dart';
import 'package:customer/core/storage/app_storage.dart';
import 'package:customer/features/auth/presentation/session_controller.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

const _fixturePhone = '+994501234567';
const _localOnlyOtp = '123456';

Future<void> _waitFor(
  WidgetTester tester,
  bool Function() ready,
  String milestone,
) async {
  for (var i = 0; i < 600; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    if (ready()) return;
  }
  // Milestone names only: never include raw HTTP, user, phone or token data.
  fail('Timed out at $milestone');
}

Future<void> enterRealAuthFixtureText(
  WidgetTester tester,
  Key key,
  String value,
) async {
  // Native integration bindings do not reset focusedEditable on clearClient.
  // After the app unfocuses an OTP field, showKeyboard can otherwise treat the
  // same EditableTextState as still focused and silently drop the next input.
  tester.binding.focusedEditable = null;
  final field = find.byKey(key);
  await tester.enterText(field, value);
  await tester.pump();
  expect(
    tester.widget<TextFormField>(field).controller?.text == value,
    isTrue,
    reason:
        'Fixture input must be applied before submitting; values are private',
  );
}

Future<void> _expectRevokedAtMain(AppConfig config, String revokedToken) async {
  // A separate MAIN-only probe checks the old snapshot after secure deletion.
  // No logging interceptors, public client, response overrides or storage writes.
  final dio = Dio(
    BaseOptions(
      baseUrl: config.apiBaseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 20),
      headers: {
        'Accept': 'application/json',
        'Accept-Language': 'az',
        'Authorization': 'Bearer $revokedToken',
      },
    ),
  );
  try {
    var unauthorized = false;
    try {
      await ApiClient(dio).request('me');
    } on AppError catch (error) {
      unauthorized = error.status == 401;
    }
    expect(unauthorized, isTrue, reason: 'Server must reject revoked session');
  } finally {
    dio.close(force: true);
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('T03 LOCAL real auth; SAME APK process-restart phases', (
    tester,
  ) async {
    // Opt-in prevents accidental live quota consumption by a blanket test run.
    const enabled = bool.fromEnvironment('RUN_REAL_AUTH');
    const runId = String.fromEnvironment('REAL_AUTH_RUN_ID');
    const scenario = String.fromEnvironment(
      'REAL_AUTH_SCENARIO',
      defaultValue: 'session',
    );
    expect(
      kDebugMode && enabled && runId.isNotEmpty,
      isTrue,
      reason: 'Requires explicit disposable LOCAL fixture opt-in and run ID',
    );
    final config = AppConfig.fromEnvironment();
    final main = Uri.parse(config.apiBaseUrl);
    final discovery = Uri.parse(config.discoveryBaseUrl);
    expect(
      main.scheme == 'http' &&
          const ['10.0.2.2', '127.0.0.1'].contains(main.host) &&
          main.port == 8000 &&
          main.path == '/api/v1/',
      isTrue,
      reason: 'This fixture must only contact the local real auth backend',
    );
    expect(
      discovery.scheme == 'http' &&
          discovery.host == main.host &&
          discovery.port == 4010 &&
          discovery.path == '/api/v1/',
      isTrue,
      reason: 'Explicit DEVELOPMENT-ONLY discovery mock is required',
    );
    expect(['session', 'externalRateLimit'].contains(scenario), isTrue);

    const storage = SecureAppStorage();
    final phaseKey = 'test.t03.real_auth.$runId.phase';
    final phase = await storage.read(phaseKey);
    final storedToken = await storage.read(StorageKeys.token);
    final c = ProviderContainer();
    addTearDown(c.dispose);
    var meRequests = 0;
    var otpRequests = 0;
    var verifies = 0;
    c
        .read(dioProvider)
        .interceptors
        .add(
          InterceptorsWrapper(
            onRequest: (request, handler) {
              // Observe paths/counts only, without printing or altering responses.
              if (request.path == 'me') meRequests++;
              if (request.path == 'auth/otp/request') otpRequests++;
              if (request.path == 'auth/otp/verify') verifies++;
              handler.next(request);
            },
          ),
        );
    final l = await AppLocalizations.delegate.load(const Locale('az'));

    Future<void> mount() async {
      await tester.pumpWidget(
        UncontrolledProviderScope(container: c, child: const RestoApp()),
      );
      await _waitFor(
        tester,
        () => !c.read(sessionProvider).isLoading,
        'initial-session',
      );
    }

    if (scenario == 'externalRateLimit') {
      // The lead prepares the REAL phone/IP quota externally. This is ONE actual
      // request, not a request loop and not a fake 429 interceptor/adapter.
      expect(
        storedToken == null,
        isTrue,
        reason: 'Use a signed-out disposable app',
      );
      await mount();
      await tester.tap(find.text(l.signIn));
      await _waitFor(
        tester,
        () => find.byKey(const Key('phoneInput')).evaluate().isNotEmpty,
        'phone',
      );
      await enterRealAuthFixtureText(
        tester,
        const Key('phoneInput'),
        '501234567',
      );
      await tester.tap(find.byKey(const Key('requestOtp')));
      await _waitFor(
        tester,
        () => find.text(l.errorRateLimit).evaluate().isNotEmpty,
        'real-rate-limit',
      );
      expect(otpRequests, 1);
      expect(verifies, 0);
      debugPrint('RESTO_T03_EXTERNAL_RATE_LIMIT_PASS');
    } else if (phase == null) {
      expect(
        storedToken == null,
        isTrue,
        reason: 'Sign out/prepare disposable app data before phase 1; do not erase active credentials here',
      );
      await mount();
      expect(c.read(sessionProvider).value == null, isTrue);
      await tester.tap(find.text(l.signIn));
      await _waitFor(
        tester,
        () => find.byKey(const Key('phoneInput')).evaluate().isNotEmpty,
        'phone',
      );
      await enterRealAuthFixtureText(
        tester,
        const Key('phoneInput'),
        '501234567',
      );
      await tester.tap(find.byKey(const Key('requestOtp')));
      await _waitFor(
        tester,
        () => find.byKey(const Key('otpInput')).evaluate().isNotEmpty,
        'otp-request',
      );
      // One real invalid attempt, then the LOCAL-only fixed code. No extra OTP
      // request: retain the existing 60-second app cooldown and server quotas.
      await enterRealAuthFixtureText(tester, const Key('otpInput'), '000000');
      await tester.tap(find.byKey(const Key('verifyOtp')));
      await _waitFor(
        tester,
        () => find.text(l.errorValidation).evaluate().isNotEmpty,
        'invalid-otp',
      );
      expect(c.read(sessionProvider).value == null, isTrue);
      expect(await storage.read(StorageKeys.token) == null, isTrue);
      await enterRealAuthFixtureText(
        tester,
        const Key('otpInput'),
        _localOnlyOtp,
      );
      await tester.tap(find.byKey(const Key('verifyOtp')));
      await _waitFor(
        tester,
        () => c.read(sessionProvider).value != null,
        'login',
      );
      expect(c.read(sessionProvider).value?.phone == _fixturePhone, isTrue);
      expect(
        (await storage.read(StorageKeys.token))?.isNotEmpty == true,
        isTrue,
      );
      expect(otpRequests, 1);
      expect(verifies, 2);
      expect(meRequests, 0);
      await storage.write(phaseKey, 'restore');
      debugPrint('RESTO_T03_LOGIN_SAVED_PASS');
    } else if (phase == 'restore') {
      expect(
        storedToken?.isNotEmpty == true,
        isTrue,
        reason: 'Same installed APK must retain secure token across force-stop/start',
      );
      await mount();
      expect(c.read(sessionProvider).hasError, isFalse);
      expect(c.read(sessionProvider).value?.phone == _fixturePhone, isTrue);
      expect(meRequests, 1);
      expect(otpRequests, 0);
      expect(verifies, 0);
      await tester.tap(find.byTooltip(l.profile));
      await _waitFor(
        tester,
        () => find.byKey(const Key('logout')).evaluate().isNotEmpty,
        'restored-profile',
      );
      await tester.tap(find.byKey(const Key('logout')));
      await _waitFor(
        tester,
        () => c.read(sessionProvider).value == null,
        'server-logout',
      );
      expect(await storage.read(StorageKeys.token) == null, isTrue);
      await _expectRevokedAtMain(config, storedToken!);
      await storage.write(phaseKey, 'signedOut');
      debugPrint('RESTO_T03_RESTORE_LOGOUT_REVOKED_PASS');
    } else if (phase == 'signedOut') {
      expect(storedToken == null, isTrue);
      await mount();
      expect(c.read(sessionProvider).hasError, isFalse);
      expect(c.read(sessionProvider).value == null, isTrue);
      expect(meRequests, 0);
      expect(otpRequests, 0);
      // Next restart exercises actual backend /me 401 cleanup. This deliberately
      // invalid fixture string is not a real API token and is never printed.
      await storage.write(
        StorageKeys.token,
        't03-deliberately-invalid-session',
      );
      await storage.write(phaseKey, 'invalidSession');
      debugPrint('RESTO_T03_SIGNED_OUT_RESTART_PASS');
    } else if (phase == 'invalidSession') {
      expect(storedToken?.isNotEmpty == true, isTrue);
      await mount();
      expect(c.read(sessionProvider).hasError, isFalse);
      expect(c.read(sessionProvider).value == null, isTrue);
      expect(await storage.read(StorageKeys.token) == null, isTrue);
      expect(meRequests, 1);
      expect(otpRequests, 0);
      await storage.write(phaseKey, 'complete');
      debugPrint('RESTO_T03_INVALID_SESSION_CLEARED_PASS');
    } else {
      expect(phase == 'complete', isTrue);
      fail(
        'Run already complete; use a new run ID only for an intentional new LOCAL run',
      );
    }
    expect(tester.takeException(), isNull);
    // No screenshots, raw HTTP/body diagnostics, credentials or personal logs.
  });
}
