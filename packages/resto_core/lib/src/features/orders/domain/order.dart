import '../../../core/api/app_error.dart';
import '../../menu/domain/table.dart';
import '../../restaurants/domain/restaurant.dart';

Never _bad() => throw const AppError('invalid_response');
DateTime _timestamp(Object? value) {
  if (value is! String) _bad();
  final parsed = DateTime.tryParse(value);
  if (parsed == null || !parsed.isUtc) _bad();
  return parsed;
}

class OrderPage {
  OrderPage(Iterable<CustomerOrder> rows, this.meta)
    : items = List.unmodifiable(rows);
  final List<CustomerOrder> items;
  final PageMeta meta;
}

enum OrderStatus {
  created,
  paid,
  accepted,
  preparing,
  ready,
  served,
  cancelled,
  refunded;

  bool get terminal => this == served || this == cancelled || this == refunded;
}

class Coupon {
  const Coupon._(this.id, this.amountMinor, this.status, this.expiresAt);
  final int id, amountMinor;
  final String status;
  final DateTime? expiresAt;
  bool available(DateTime now) =>
      status == 'active' && (expiresAt == null || expiresAt!.isAfter(now));
  factory Coupon.fromJson(Object? value) {
    final j = jsonObject(value);
    final status = j['status'];
    if (status is! String ||
        !const {'active', 'used', 'expired'}.contains(status)) {
      _bad();
    }
    return Coupon._(
      jsonInt(j['id'], minimum: 1),
      jsonInt(j['amount_minor'], minimum: 1),
      status,
      j['expires_at'] == null ? null : _timestamp(j['expires_at']),
    );
  }
}

class OrderLine {
  const OrderLine._(
    this.itemId,
    this.name,
    this.quantity,
    this.unitMinor,
    this.note,
  );
  final int itemId, quantity, unitMinor;
  final String name;
  final String? note;
  factory OrderLine.fromJson(Object? value) {
    final j = jsonObject(value);
    return OrderLine._(
      jsonInt(j['menu_item_id'], minimum: 1),
      optionalText(j['name']) ?? _bad(),
      jsonInt(j['quantity'], minimum: 1),
      jsonInt(j['unit_price_minor']),
      optionalText(j['note']),
    );
  }
}

/// Immutable order from the API. Validate its accounting without substituting
/// client-side catalog prices for the returned totals.
class CustomerOrder {
  const CustomerOrder._(
    this.id,
    this.table,
    this.items,
    this.status,
    this.createdAt,
    this.subtotalMinor,
    this.discountMinor,
    this.couponMinor,
    this.totalMinor,
  );
  final int id, subtotalMinor, discountMinor, couponMinor, totalMinor;
  final MenuTable table;
  final List<OrderLine> items;
  final OrderStatus status;
  final DateTime createdAt;
  factory CustomerOrder.fromJson(Object? value) {
    final j = jsonObject(value);
    final table = jsonObject(j['table']);
    final number = table['number'];
    final lines = j['items'];
    if (number is! int || lines is! List || lines.isEmpty) _bad();
    final status =
        OrderStatus.values.where((v) => v.name == j['status']).firstOrNull ??
        _bad();
    final subtotal = jsonInt(j['subtotal_minor']);
    final discount = jsonInt(j['discount_minor']);
    final coupon = jsonInt(j['coupon_minor']);
    final total = jsonInt(j['total_minor']);
    if (discount > subtotal ||
        coupon > subtotal - discount ||
        total != subtotal - discount - coupon) {
      _bad();
    }
    final items = lines.map(OrderLine.fromJson).toList();
    var remaining = subtotal - discount;
    for (final item in items) {
      if (item.unitMinor > remaining ~/ item.quantity) _bad();
      remaining -= item.quantity * item.unitMinor;
    }
    if (remaining != 0) _bad();
    return CustomerOrder._(
      jsonInt(j['id'], minimum: 1),
      (
        restaurantId: jsonInt(j['restaurant_id'], minimum: 1),
        id: jsonInt(table['id'], minimum: 1),
        number: number,
      ),
      List.unmodifiable(items),
      status,
      _timestamp(j['created_at']),
      subtotal,
      discount,
      coupon,
      total,
    );
  }
}
