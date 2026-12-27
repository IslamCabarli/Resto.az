import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:resto_core/resto_core.dart';

import '../../menu/domain/cart.dart';

final orderRepositoryProvider = Provider(
  (ref) => OrderRepository(ref.watch(apiClientProvider)),
);

class OrderRepository {
  const OrderRepository(this._api);
  final ApiClient _api;

  Future<List<Coupon>> coupons(CancelToken cancel) async {
    final rows = jsonObject(
      await _api.request('me/coupons', cancelToken: cancel),
    )['data'];
    if (rows is! List) throw const AppError('invalid_response');
    final all = rows.map(Coupon.fromJson).toList();
    if (all.map((c) => c.id).toSet().length != all.length) {
      throw const AppError('invalid_response');
    }
    return List.unmodifiable(all);
  }

  Future<CustomerOrder> create(
    Cart cart,
    int? couponId, {
    String? attemptKey,
  }) async {
    final table = cart.table;
    if (table == null ||
        cart.lines.isEmpty ||
        table.restaurantId != cart.restaurantId) {
      throw const AppError('invalid_cart');
    }
    // A retry must carry the original intent key and unchanged request body.
    final body = jsonObject(
      await _api.request(
        'orders',
        method: 'POST',
        expectedStatus: 201,
        idempotencyKey: attemptKey,
        data: {
          'table_id': table.id,
          'items': [
            for (final line in cart.lines.values)
              {
                'menu_item_id': line.item.id,
                'quantity': line.quantity,
                if (line.note.trim().isNotEmpty) 'note': line.note.trim(),
              },
          ],
          'coupon_id': ?couponId,
        },
      ),
    );
    final order = CustomerOrder.fromJson(body['data']);
    if (order.table.restaurantId != table.restaurantId ||
        order.table.id != table.id ||
        order.items.length != cart.lines.length ||
        order.items.map((line) => line.itemId).toSet().length !=
            cart.lines.length ||
        order.items.any(
          (line) => cart.lines[line.itemId]?.quantity != line.quantity,
        ) ||
        (couponId == null) != (order.couponMinor == 0)) {
      throw const AppError('invalid_response');
    }
    return order;
  }

  Future<OrderPage> history(int page, CancelToken cancel) async {
    if (page < 1) throw const AppError('invalid_page');
    final body = jsonObject(
      await _api.request(
        'orders',
        queryParameters: {'page': page},
        cancelToken: cancel,
      ),
    );
    final meta = PageMeta.fromJson(body['meta']);
    final rows = body['data'];
    if (meta.page != page ||
        rows is! List ||
        rows.length > meta.perPage ||
        rows.length > meta.total) {
      throw const AppError('invalid_response');
    }
    final orders = OrderPage(rows.map(CustomerOrder.fromJson), meta);
    if (orders.items.map((e) => e.id).toSet().length != rows.length) {
      throw const AppError('invalid_response');
    }
    return orders;
  }

  Future<Review> review(CustomerOrder order, int rating, String text) async {
    if (order.status != OrderStatus.served || rating < 1 || rating > 5) {
      throw const AppError('validation_failed', status: 422);
    }
    final comment = text.trim();
    final body = jsonObject(
      await _api.request(
        'restaurants/${order.table.restaurantId}/reviews',
        method: 'POST',
        data: {
          'order_id': order.id,
          'rating': rating,
          if (comment.isNotEmpty) 'text': comment,
        },
      ),
    );
    final review = Review.fromJson(body['data']);
    if (review.rating != rating) throw const AppError('invalid_response');
    return review;
  }

  Future<CustomerOrder> cancelUnpaid(int id, CancelToken cancel) async {
    if (id <= 0) throw const AppError('not_found', status: 404);
    final body = jsonObject(
      await _api.request(
        'orders/$id/cancel',
        method: 'POST',
        cancelToken: cancel,
        expectedStatus: 200,
      ),
    );
    final order = CustomerOrder.fromJson(body['data']);
    if (order.id != id || order.status != OrderStatus.cancelled) {
      throw const AppError('invalid_response');
    }
    return order;
  }

  Future<CustomerOrder> detail(int id, CancelToken cancel) async {
    if (id <= 0) throw const AppError('not_found', status: 404);
    final body = jsonObject(
      await _api.request('orders/$id', cancelToken: cancel),
    );
    final order = CustomerOrder.fromJson(body['data']);
    if (order.id != id) throw const AppError('invalid_response');
    return order;
  }
}
