import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:resto_core/resto_core.dart';

import '../data/kitchen_feed.dart';
import '../data/staff_orders.dart';
import '../domain/ticket.dart';

class BoardController extends ChangeNotifier {
  BoardController(this.venue, this.orders, this.feed, this.alert);
  final int venue;
  final StaffOrders orders;
  final KitchenFeed feed;
  final void Function(CustomerOrder order) alert;
  final _tickets = <int, CustomerOrder>{};
  final _closed = <int>{};
  final _updates = <int, CancelToken>{};
  CancelToken? _request, _channel;
  Timer? _timer;
  int _revision = 0;
  Timer? _reconnect;
  bool loaded = false,
      live = false,
      refreshFailed = false,
      actionFailed = false;
  int? accessError;

  bool busy(int id) => _updates.containsKey(id);
  bool get active => _timer != null;
  List<CustomerOrder> lane(Lane lane) =>
      _tickets.values.where((o) => o.lane == lane).toList()..sort((a, b) {
        final at = a.createdAt.compareTo(b.createdAt);
        return at == 0 ? a.id.compareTo(b.id) : at;
      });

  void start() {
    if (active || accessError != null) return;
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => refresh());
    refresh();
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    _reconnect?.cancel();
    _reconnect = null;
    _channel?.cancel();
    _channel = null;
    _request?.cancel();
    _request = null;
    for (final c in _updates.values) {
      c.cancel();
    }
    _updates.clear();
    // Never re-display staff data after backgrounding until access is checked.
    _tickets.clear();
    loaded = false;
    live = false;
  }

  @override
  void dispose() {
    stop();
    super.dispose();
  }

  bool denyAccess(Object error) {
    if (error is! AppError || (error.status != 401 && error.status != 403)) {
      return false;
    }
    accessError = error.status;
    _tickets.clear();
    _closed.clear();
    stop();
    notifyListeners();
    return true;
  }

  void _merge(CustomerOrder order, {required bool announce}) {
    if (_closed.contains(order.id)) return;
    final old = _tickets[order.id];
    if (order.status.terminal) {
      _closed.add(order.id);
      _tickets.remove(order.id);
      return;
    }
    if (order.lane == null ||
        old != null && old.status.index >= order.status.index) {
      return;
    }
    _tickets[order.id] = order;
    if (announce && old == null && order.status == OrderStatus.paid) {
      alert(order);
    }
  }

  Future<void> refresh() async {
    if (!active || _request != null) return;
    final request = CancelToken();
    _request = request;
    final revision = _revision;
    try {
      final data = await orders.list(venue, request);
      if (request.isCancelled) return;
      if (revision == _revision) {
        final ids = data.map((o) => o.id).toSet();
        _tickets.removeWhere((id, _) => !ids.contains(id));
        for (final order in data) {
          _merge(order, announce: loaded);
        }
        loaded = true;
        refreshFailed = false;
      }
      if (_channel == null && _reconnect == null) {
        unawaited(_connect());
      }
    } catch (error) {
      if (request.isCancelled || denyAccess(error)) return;
      refreshFailed = true;
    } finally {
      if (identical(_request, request)) {
        _request = null;
        notifyListeners();
      }
    }
  }

  Future<void> _connect() async {
    final token = CancelToken();
    _channel = token;
    try {
      await feed.listen(
        venue,
        token,
        () {
          if (token.isCancelled) return;
          live = true;
          notifyListeners();
          refresh();
        },
        (order) {
          if (token.isCancelled) return;
          _revision++;
          _merge(order, announce: true);
          notifyListeners();
        },
      );
    } catch (error) {
      if (!token.isCancelled) denyAccess(error);
    } finally {
      if (identical(_channel, token)) {
        _channel = null;
        live = false;
        token.cancel();
        // Recheck REST membership before every retry. Stop cancels this timer.
        _reconnect = Timer(const Duration(seconds: 8), () {
          _reconnect = null;
          refresh();
        });
        notifyListeners();
      }
    }
  }

  Future<void> advance(CustomerOrder current) async {
    if (!active ||
        refreshFailed ||
        busy(current.id) ||
        !identical(_tickets[current.id], current) ||
        current.next == null) {
      return;
    }
    final token = CancelToken();
    _updates[current.id] = token;
    actionFailed = false;
    notifyListeners();
    try {
      final result = await orders.advance(current, token);
      if (token.isCancelled) return;
      _revision++;
      _merge(result, announce: false);
    } catch (error) {
      if (token.isCancelled || denyAccess(error)) return;
      actionFailed = true;
      refresh();
    } finally {
      if (identical(_updates[current.id], token)) {
        _updates.remove(current.id);
        notifyListeners();
      }
    }
  }
}
