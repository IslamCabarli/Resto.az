import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:resto_core/resto_core.dart';

void main() {
  const dsn = 'https://public@errors.test/42';
  test('missing DSN leaves both existing handlers untouched', () {
    final framework = FlutterError.onError;
    final platform = PlatformDispatcher.instance.onError;
    SentrySignal.install(MobileApp.customer);
    expect(FlutterError.onError, same(framework));
    expect(PlatformDispatcher.instance.onError, same(platform));
  });

  test(
    'no fallback for insecure, secret-bearing or malformed destinations',
    () {
      for (final value in [
        '',
        'http://public@errors.test/42',
        'https://public:secret@errors.test/42',
        'https://public@errors..test/42',
        '$dsn?query',
        '$dsn#fragment',
        '$dsn/path',
        '$dsn\n',
      ]) {
        expect(SentrySignal.configure(MobileApp.kitchen, value), isNull);
      }
    },
  );

  for (final app in MobileApp.values) {
    test(
      '${app.name} sends only fixed categories and preserves error handling',
      () async {
        final priorFramework = FlutterError.onError;
        final priorPlatform = PlatformDispatcher.instance.onError;
        final bodies = <String>[];
        final urls = <Uri>[];
        final headers = <String>[];
        final reporter = SentrySignal.configure(
          app,
          dsn,
          send: (url, auth, body) async {
            urls.add(url);
            headers.add(auth);
            bodies.add(body);
          },
        )!;
        var handled = 0;
        const private = 'fixture-phone otp bearer private-order-note';
        final error = StateError(private);
        try {
          FlutterError.onError = (_) {
            handled++;
          };
          PlatformDispatcher.instance.onError = (_, _) {
            handled++;
            return true;
          };
          reporter.attach();
          FlutterError.reportError(
            FlutterErrorDetails(exception: error, library: private),
          );
          final result = PlatformDispatcher.instance.onError!(
            error,
            StackTrace.fromString(private),
          );
          expect(result, isTrue);
        } finally {
          FlutterError.onError = priorFramework;
          PlatformDispatcher.instance.onError = priorPlatform;
        }
        await reporter.capture(Incident.framework);
        expect(handled, 2);
        expect(bodies, hasLength(2));
        expect(
          urls,
          everyElement(Uri.parse('https://errors.test/api/42/envelope/')),
        );
        expect(
          headers,
          everyElement('Sentry sentry_version=7, sentry_key=public'),
        );
        for (var i = 0; i < bodies.length; i++) {
          final payload = bodies[i];
          expect(payload, isNot(contains('fixture')));
          final lines = const LineSplitter().convert(payload);
          expect(lines, hasLength(3));
          final event = jsonDecode(lines[2]) as Map<String, dynamic>;
          expect(
            event.keys,
            unorderedEquals([
              'event_id',
              'timestamp',
              'level',
              'environment',
              'platform',
              'message',
            ]),
          );
          expect(event['event_id'], matches(RegExp(r'^[a-f0-9]{32}$')));
          expect(
            event['message'],
            'Resto ${app.name} ${Incident.values[i].name} error',
          );
          expect(jsonDecode(lines[0]), {'event_id': event['event_id']});
          expect(jsonDecode(lines[1]), {'type': 'event'});
        }
      },
    );
  }

  test('transport exceptions are contained and not retried', () async {
    var requests = 0;
    final reporter = SentrySignal.configure(
      MobileApp.customer,
      dsn,
      send: (_, _, _) async {
        requests++;
        throw StateError('sensitive transport details');
      },
    )!;
    await reporter.capture(Incident.platform);
    await reporter.capture(Incident.platform);
    expect(requests, 1);
  });
}
