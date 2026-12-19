import 'package:resto_core/resto_core.dart';

enum Lane { fresh, preparing, ready }

extension KitchenTicket on CustomerOrder {
  Lane? get lane => switch (status) {
    OrderStatus.paid => Lane.fresh,
    OrderStatus.accepted || OrderStatus.preparing => Lane.preparing,
    OrderStatus.ready => Lane.ready,
    _ => null,
  };
  OrderStatus? get next => switch (status) {
    OrderStatus.paid => OrderStatus.accepted,
    OrderStatus.accepted => OrderStatus.preparing,
    OrderStatus.preparing => OrderStatus.ready,
    OrderStatus.ready => OrderStatus.served,
    _ => null,
  };
}

CustomerOrder checkedOrder(Object? raw, int venue) {
  final order = CustomerOrder.fromJson(raw);
  if (order.table.restaurantId != venue) {
    throw const AppError('scope', status: 403);
  }
  return order;
}
