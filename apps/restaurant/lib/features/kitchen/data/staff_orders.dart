import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:resto_core/resto_core.dart';

import '../domain/ticket.dart';

final staffOrdersProvider = Provider(
  (ref) => StaffOrders(ref.watch(apiClientProvider)),
);

class StaffOrders {
  const StaffOrders(this.api);
  final ApiClient api;

  Future<List<CustomerOrder>> list(int venue, CancelToken token) async {
    final rows = jsonObject(
      await api.request('staff/orders', cancelToken: token),
    )['data'];
    if (rows is! List) throw const AppError('invalid_response');
    final seen = <int>{};
    final result = <CustomerOrder>[];
    for (final row in rows) {
      final order = checkedOrder(row, venue);
      if (!seen.add(order.id)) throw const AppError('invalid_response');
      if (order.status != OrderStatus.created) result.add(order);
    }
    return result;
  }

  Future<CustomerOrder> advance(
    CustomerOrder current,
    CancelToken token,
  ) async {
    final target = current.next;
    if (target == null) throw const AppError('invalid_transition');
    final data = jsonObject(
      await api.request(
        'staff/orders/${current.id}/status',
        method: 'PATCH',
        data: {'status': target.name},
        cancelToken: token,
      ),
    );
    final result = checkedOrder(data['data'], current.table.restaurantId);
    if (result.id != current.id || result.status != target) {
      throw const AppError('invalid_response');
    }
    return result;
  }
}
