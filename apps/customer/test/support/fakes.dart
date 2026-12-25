import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:resto_core/resto_core.dart';

// Explicit origin for unit/widget containers; device tests use their build settings.
final testApi = configProvider.overrideWithValue(
  AppConfig('https://api.test/api/v1'),
);

class MemoryStorage implements AppStorage {
  final values = <String, String>{};
  bool failWrites = false;
  bool failReads = false;
  bool failDeletes = false;
  final reads = <String>[];
  final deletes = <String>[];
  @override
  Future<String?> read(String key) async {
    reads.add(key);
    if (failReads) throw StateError('Simulated storage failure');
    return values[key];
  }

  @override
  Future<void> write(String key, String value) async {
    if (failWrites) throw StateError('Simulated storage failure');
    values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    deletes.add(key);
    if (failDeletes) throw StateError('Simulated storage failure');
    values.remove(key);
  }
}

class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.reply);
  final FutureOr<(int, Object?)> Function(RequestOptions) reply;
  final requests = <RequestOptions>[];
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final (status, body) = await reply(options);
    return ResponseBody.fromString(
      body == null ? '' : jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
