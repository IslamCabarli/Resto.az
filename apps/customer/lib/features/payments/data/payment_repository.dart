import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/app_error.dart';
import '../../../core/storage/app_storage.dart';
import '../../orders/domain/order.dart';
import '../../restaurants/domain/restaurant.dart';
import '../domain/payment_session.dart';

final paymentRepositoryProvider = Provider(
  (ref) => PaymentRepository(
    ref.watch(apiClientProvider),
    ref.watch(storageProvider),
  ),
);

class PaymentRepository {
  PaymentRepository(this._api, this._storage);
  final ApiClient _api;
  final AppStorage _storage;
  final _busy = <String>{};

  String _slot(int owner, int order) => 'resto.sandbox.$owner.$order';

  Future<void> forget(int owner, int order) async {
    try {
      await _storage.delete(_slot(owner, order));
    } catch (_) {
      // Cleanup failure must not replace a confirmed server status with an error.
    }
  }

  Future<void> simulate(
    int owner,
    CustomerOrder order,
    Wallet wallet,
    CancelToken cancel,
  ) async {
    if (!kDebugMode || owner <= 0 || order.status != OrderStatus.created) {
      throw const AppError('unavailable');
    }
    final slot = _slot(owner, order.id);
    if (!_busy.add(slot)) throw const AppError('busy');
    try {
      // Save before POST. Never rotate on an ambiguous transport or decode failure.
      final stored = await _storage.read(slot);
      final key = stored ?? const Uuid().v4();
      if (!isPaymentUuid(key)) throw const AppError('storage');
      if (stored == null) await _storage.write(slot, key);
      if (cancel.isCancelled) throw const AppError('cancelled');
      final data = await _api.request(
        'orders/${order.id}/pay',
        method: 'POST',
        idempotencyKey: key,
        data: {'method': wallet.code},
        cancelToken: cancel,
      );
      final session = SandboxSession.parse(data, wallet, order.totalMinor);
      if (cancel.isCancelled) throw const AppError('cancelled');
      try {
        final ack = jsonObject(
          await _api.request(
            'dev/payments/${session.id}/complete',
            method: 'POST',
            cancelToken: cancel,
          ),
        );
        if (jsonObject(ack['data'])['accepted'] != true) {
          throw const AppError('invalid_response');
        }
      } on AppError catch (error) {
        // This session is definitively ineligible. A fresh attempt still needs a created order.
        if (error.status == 409) await forget(owner, order.id);
        rethrow;
      }
    } finally {
      _busy.remove(slot);
    }
  }
}
