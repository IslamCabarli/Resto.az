import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:resto_core/resto_core.dart';

import '../domain/ticket.dart';

final feedProvider = Provider((ref) => KitchenFeed(ref.watch(dioProvider)));

class KitchenFeed {
  const KitchenFeed(this.dio);
  final Dio dio;

  // Only the public app key goes in the handshake. No bearer on the socket.
  static Uri? endpoint(String address, String key) {
    if (address.isEmpty || !RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(key)) {
      return null;
    }
    final base = Uri.tryParse(address);
    if (base == null ||
        base.host.isEmpty ||
        base.authority.contains('@') ||
        base.hasQuery ||
        base.hasFragment ||
        (base.path.isNotEmpty && base.path != '/') ||
        !(base.scheme == 'wss' || (kDebugMode && base.scheme == 'ws'))) {
      return null;
    }
    return base.replace(
      path: '/app/$key',
      queryParameters: {'protocol': '7', 'client': 'resto', 'version': '1.0'},
    );
  }

  static CustomerOrder? decodeEvent(Map<String, dynamic> frame, int venue) {
    if (frame['channel'] != 'private-restaurant.$venue.orders') return null;
    final name = frame['event'];
    if (name != 'OrderCreated' && name != 'OrderStatusChanged') return null;
    final data = frame['data'];
    final value = checkedOrder(data is String ? jsonDecode(data) : data, venue);
    if ((name == 'OrderCreated') != (value.status == OrderStatus.paid) ||
        value.status == OrderStatus.created) {
      throw const AppError('invalid_response');
    }
    return value;
  }

  Future<String> authorize(
    String socketId,
    String channel,
    CancelToken cancel,
  ) async {
    // Pusher auth is at the API origin root, not /api/v1 or the socket host.
    final uri = Uri.parse(dio.options.baseUrl).resolve('/broadcasting/auth');
    try {
      final response = await dio.postUri<Object?>(
        uri,
        options: Options(followRedirects: false),
        data: {'socket_id': socketId, 'channel_name': channel},
        cancelToken: cancel,
      );
      final auth = jsonObject(response.data)['auth'];
      if (auth is! String || auth.isEmpty) {
        throw const AppError('invalid_response');
      }
      return auth;
    } on DioException catch (error) {
      throw AppError.fromDio(error);
    }
  }

  Future<void> listen(
    int venue,
    CancelToken stop,
    void Function() ready,
    void Function(CustomerOrder) receive,
  ) async {
    final uri = endpoint(
      const String.fromEnvironment('REVERB_URL'),
      const String.fromEnvironment('REVERB_APP_KEY'),
    );
    if (uri == null) return;
    final origin = const String.fromEnvironment(
      'REVERB_ORIGIN',
      defaultValue: '',
    );
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 7);
    WebSocket? connection;
    unawaited(
      stop.whenCancel.then((_) {
        connection?.close();
        client.close(force: true);
      }),
    );
    try {
      final socket = await WebSocket.connect(
        uri.toString(),
        customClient: client,
        headers: {
          'Origin': origin.isEmpty
              ? uri
                    .replace(scheme: uri.scheme == 'wss' ? 'https' : 'http')
                    .origin
              : origin,
        },
      );
      connection = socket;
      if (stop.isCancelled) return;
      socket.pingInterval = const Duration(seconds: 20);
      final channel = 'private-restaurant.$venue.orders';
      var requested = false, subscribed = false;
      final deadline = Timer(const Duration(seconds: 15), () {
        if (!subscribed) socket.close();
      });
      try {
        await for (final text in socket) {
          if (stop.isCancelled) return;
          if (text is! String) continue;
          final frame = jsonObject(jsonDecode(text));
          final name = frame['event'];
          if (name == 'pusher:ping') {
            socket.add(jsonEncode({'event': 'pusher:pong', 'data': {}}));
          } else if (name == 'pusher:error' ||
              name == 'pusher:subscription_error') {
            throw const AppError('realtime');
          } else if (name == 'pusher:connection_established' && !requested) {
            requested = true;
            final raw = frame['data'];
            final id = jsonObject(
              raw is String ? jsonDecode(raw) : raw,
            )['socket_id'];
            if (id is! String ||
                !RegExp(r'^[0-9]{1,20}\.[0-9]{1,20}$').hasMatch(id)) {
              throw const AppError('invalid_response');
            }
            final auth = await authorize(id, channel, stop);
            if (stop.isCancelled) return;
            socket.add(
              jsonEncode({
                'event': 'pusher:subscribe',
                'data': {'channel': channel, 'auth': auth},
              }),
            );
          } else if (requested &&
              name == 'pusher_internal:subscription_succeeded' &&
              frame['channel'] == channel) {
            subscribed = true;
            deadline.cancel();
            ready();
          } else if (subscribed) {
            final order = decodeEvent(frame, venue);
            if (order != null) receive(order);
          }
        }
      } finally {
        deadline.cancel();
      }
    } finally {
      connection?.close();
      client.close(force: true);
    }
  }
}
