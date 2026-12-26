import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';

enum MobileApp { customer, kitchen }

enum Incident { framework, platform }

typedef SignalTransport = Future<void> Function(
  Uri url,
  String auth,
  String body,
);

/// Fixed Sentry envelopes only. Never accept exception strings, request context,
/// screenshots, identifiers, stack traces or route arguments.
class SentrySignal {
  SentrySignal._(this._app, this._target, this._auth, this._send);

  final MobileApp _app;
  final Uri _target;
  final String _auth;
  final SignalTransport _send;
  final _last = <Incident, DateTime>{};

  static SentrySignal? configure(
    MobileApp app,
    String dsn, {
    SignalTransport? send,
  }) {
    final parts = RegExp(
      r'^https://([A-Za-z0-9]{1,128})@([a-zA-Z0-9.-]{1,253})/([1-9][0-9]{0,19})$',
    ).firstMatch(dsn);
    if (parts == null || parts.end != dsn.length) return null;
    final host = parts[2]!;
    if (!host
        .split('.')
        .every(
          (label) =>
              RegExp(r'^[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?$')
                  .hasMatch(label),
        )) {
      return null;
    }
    return SentrySignal._(
      app,
      Uri.https(host, '/api/${parts[3]}/envelope/'),
      'Sentry sentry_version=7, sentry_key=${parts[1]}',
      send ?? _post,
    );
  }

  static void install(MobileApp app) {
    final reporter = configure(app, const String.fromEnvironment('SENTRY_DSN'));
    reporter?.attach();
  }

  @visibleForTesting
  void attach() {
    final priorFramework = FlutterError.onError;
    final priorPlatform = PlatformDispatcher.instance.onError;
    FlutterError.onError = (details) {
      unawaited(capture(Incident.framework));
      priorFramework?.call(details);
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      unawaited(capture(Incident.platform));
      return priorPlatform?.call(error, stack) ?? false;
    };
  }

  Future<void> capture(Incident kind) async {
    try {
      final now = DateTime.now().toUtc();
      final last = _last[kind];
      if (last != null && now.difference(last) < const Duration(minutes: 1)) {
        return;
      }
      _last[kind] = now;
      final random = Random.secure();
      final id = List.generate(
        16,
        (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
      ).join();
      final event = {
        'event_id': id,
        'timestamp': now.toIso8601String(),
        'level': 'error',
        'environment': kReleaseMode ? 'release' : 'development',
        'platform': 'other',
        'message': 'Resto ${_app.name} ${kind.name} error',
      };
      final payload = [
        jsonEncode({'event_id': id}),
        jsonEncode({'type': 'event'}),
        jsonEncode(event),
        '',
      ].join('\n');
      await _send(_target, _auth, payload);
    } catch (_) {
      // A failed incident report is never logged or recursively reported.
    }
  }

  static Future<void> _post(Uri target, String auth, String payload) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 2);
    try {
      final request = await client
          .postUrl(target)
          .timeout(const Duration(seconds: 3));
      request.followRedirects = false;
      request.headers.set('Content-Type', 'application/x-sentry-envelope');
      request.headers.set('X-Sentry-Auth', auth);
      request.add(utf8.encode(payload));
      final response = await request.close().timeout(
        const Duration(seconds: 3),
      );
      await response.drain<void>().timeout(const Duration(seconds: 3));
    } finally {
      client.close(force: true);
    }
  }
}
